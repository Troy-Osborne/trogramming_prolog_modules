"""DCL-002 uses the DCL-001 bounded launcher and runs all previous gates first."""
import json
from pathlib import Path
import tempfile
import time
import accept as base


def discovery(temp):
    protocol = Path("discovery.json")
    if protocol.stat().st_size > base.FILE:
        raise ValueError("protocol limit")
    raw = protocol.read_bytes()
    base.report["protocol"] = json.loads(raw)
    tables = base.run("native_reachability",
                      base.SWI + ["-s", "discovery.pl", "-g", "tables", "-t", "halt"], raw)
    (temp / "tables").write_bytes(tables)
    pairs = base.run("distinguishing_words", base.PY + ["discover.py", str(temp/"tables")])
    (temp / "search").write_bytes(pairs)
    base.run("independent_product", base.PY + ["discovery_check.py", str(temp)], parse=True)
    # Preserve every pair, including equivalent states and baseline misses.
    base.report["search"] = json.loads(pairs)


if __name__ == "__main__":
    base.limit()
    receipt = base.report
    receipt.update(study="DCL-002", passed=False)
    try:
        with tempfile.TemporaryDirectory() as temp:
            base.acceptance(Path(temp))
            discovery(Path(temp))
        if len(json.dumps(receipt, indent=1).encode()) > base.FILE - 1024:
            raise ValueError("receipt size")
        receipt["passed"] = True
    except BaseException as exc:
        receipt["failure"] = repr(exc)[:2048]
        receipt.pop("search", None)
        raise
    finally:
        receipt["wall_ns"] = time.monotonic_ns()-base.START
        with tempfile.NamedTemporaryFile("w", prefix="dcl002-", suffix=".json",
                                         newline="\n", delete=False) as out:
            json.dump(receipt, out, indent=1)
            print("PASS" if receipt["passed"] else "FAIL", out.name)
