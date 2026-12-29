"""Sequential bounded acceptance. Each measured phase has a fresh process."""
import json
import os
from pathlib import Path
import platform
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parent
os.chdir(ROOT)
START = time.monotonic_ns()
MEMORY = 256 * 1024**2
FILE = 512 * 1024
PY = [sys.executable, "-B"]
SWI = ["swipl", "-q", "-f", "none", "--stack-limit=64m"]
report = dict(platform=platform.platform(), python=platform.python_version(),
              process_bytes=MEMORY, worker_count=1, file_bytes=FILE, phases=[])


def limit():
    if os.name != "nt":
        import resource
        resource.setrlimit(resource.RLIMIT_AS, (MEMORY, MEMORY))
        resource.setrlimit(resource.RLIMIT_FSIZE, (FILE, FILE))
        resource.setrlimit(resource.RLIMIT_CORE, (0, 0))
        return
    # Assign this launcher before spawning children. JOB_OBJECT_LIMIT_PROCESS_MEMORY.
    import ctypes as c
    from ctypes import wintypes as w
    class Basic(c.Structure):
        _fields_ = [("user", c.c_int64), ("job", c.c_int64), ("flags", w.DWORD),
                    ("lo", c.c_size_t), ("hi", c.c_size_t), ("count", w.DWORD),
                    ("affinity", c.c_size_t), ("priority", w.DWORD), ("schedule", w.DWORD)]
    class Extended(c.Structure):
        _fields_ = [("basic", Basic), ("io", c.c_uint64 * 6), ("process", c.c_size_t),
                    ("job", c.c_size_t), ("peak", c.c_size_t), ("peak_job", c.c_size_t)]
    api = c.WinDLL("kernel32", use_last_error=True)
    api.CreateJobObjectW.restype = w.HANDLE
    h = w.HANDLE(api.CreateJobObjectW(None, None))
    info = Extended()
    info.basic.flags = 0x100
    info.process = MEMORY
    if not (h and api.SetInformationJobObject(h, 9, c.byref(info), c.sizeof(info))
            and api.AssignProcessToJobObject(h, w.HANDLE(-1))):
        raise c.WinError(c.get_last_error())


def run(name, command, data=b"", parse=False):
    if len(data) > FILE:
        raise ValueError("input size")
    row = dict(phase=name)
    report["phases"].append(row)
    start = time.monotonic_ns()
    with tempfile.TemporaryFile() as src, tempfile.TemporaryFile() as dest, tempfile.TemporaryFile() as err:
        src.write(data)
        src.seek(0)
        with subprocess.Popen(command, stdin=src, stdout=dest, stderr=err) as child:
            try:
                deadline = min(START + 240_000_000_000, start + 45_000_000_000)
                if os.name == "nt":
                    child.wait(timeout=max(0, (deadline-time.monotonic_ns())/1e9))
                else:
                    while True:
                        pid, status, usage = os.wait4(child.pid, os.WNOHANG)
                        if pid:
                            child.returncode = os.waitstatus_to_exitcode(status)
                            row.update(user_s=usage.ru_utime, system_s=usage.ru_stime,
                                       peak_rss_kib=usage.ru_maxrss)
                            break
                        if time.monotonic_ns() >= deadline:
                            raise TimeoutError(name)
                        time.sleep(0.002)
            except (TimeoutError, subprocess.TimeoutExpired):
                child.kill()
                row["timeout"] = True
                raise
        row.update(wall_ns=time.monotonic_ns()-start, status=child.returncode, bytes=dest.tell())
        dest.seek(0)
        err.seek(0)
        raw, log = dest.read(FILE+1), err.read(FILE+1)
        if child.returncode or b"ERROR:" in log or max(len(raw), len(log)) > FILE:
            row["diagnostic"] = log[-2048:].decode(errors="replace")
            raise RuntimeError(name, row)
        if parse:
            row["result"] = json.loads(raw)
        return raw


def acceptance(temp):
    report["swipl"] = run("version", ["swipl", "--version"]).decode().strip()
    if (ROOT.parent / ".git").exists():
        report["revision"] = run("revision", ["git", "rev-parse", "HEAD"]).decode().strip()
        report["status"] = run("worktree", ["git", "status", "--porcelain", "--", "."]).decode()
    run("plunit", SWI + ["-s", "tests.pl", "-g", "run_tests", "-t", "halt"])
    plans = run("export", SWI + ["-s", "bridge.pl", "-g", "export", "-t", "halt"])
    source = run("transpile", PY + ["transpile.py"], plans)
    (temp / "generated.py").write_bytes(source)
    fixture = Path("experiments.json")
    if fixture.stat().st_size > FILE:
        raise ValueError("fixture")
    raw = fixture.read_bytes()
    cases = run("generate", PY + ["generate.py"], raw)
    (temp / "cases").write_bytes(cases)
    traces = run("direct_and_kernel", SWI + ["-s", "bridge.pl", "-g", "replay", "-t", "halt"], cases)
    (temp / "native").write_bytes(traces)
    run("portable_and_oracle", PY + ["verify.py", str(temp)], parse=True)
    run("comparison", SWI + ["-s", "compare.pl", "-g", "compare_forms", "-t", "halt"], raw, True)
    run("pilot", PY + ["pilot.py", str(temp)], parse=True)


if __name__ == "__main__":
    limit()
    report["passed"] = False
    try:
        with tempfile.TemporaryDirectory() as tmp:
            acceptance(Path(tmp))
        report["passed"] = True
    except BaseException as exc:
        report["failure"] = repr(exc)[:2048]
        raise
    finally:
        report["wall_ns"] = time.monotonic_ns()-START
        with tempfile.NamedTemporaryFile("w", prefix="dcl-", suffix=".json", delete=False) as out:
            json.dump(report, out, indent=2)
            print("PASS" if report["passed"] else "FAIL", out.name)
