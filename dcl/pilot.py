"""Search shortest-first, then independently enumerate every bounded word."""
from itertools import product
import json
from pathlib import Path
import sys
from time import process_time_ns
from generate import frames
from oracle import expected


def search(spec, step):
    p = spec["pilot"]
    if (p["property"], p["baseline"], p["component"]) != ("first_different_on", "exhaustive", "timer"):
        raise ValueError("pilot")
    words = frames(spec["domains"], p["alphabet"])
    lengths = p["lengths"]
    if lengths != [1, 2] or len(words) > 8 or len(p["states"]) != 2:
        raise ValueError("pilot bound")
    initial = []
    state = {"left": 0}
    for target in p["states"]:
        state, output = step(dict(charge=True, reset=False, veto=False), state)
        if state["left"] != target:
            raise AssertionError("unreachable pilot seed")
        initial.append(output["on"])
    if initial[0] != initial[1]:
        raise ValueError("already distinguished")
    rows = []
    for baseline in (False, True):
        start = process_time_ns()
        evaluations = count = 0
        hits = []
        for length in lengths:
            for word in product(words, repeat=length):
                count += 1
                traces = []
                for n in p["states"]:
                    s = {"left": n}
                    trace = []
                    for x in word:
                        s, out = expected("timer", s, x) if baseline else step(x, s)
                        evaluations += 1
                        trace.append(out["on"])
                    traces.append(trace)
                if traces[0] != traces[1]:
                    hits.append([word, traces])
                    if not baseline:
                        break
            if hits and not baseline:
                break
        rows.append(dict(method="exhaustive" if baseline else "shortest_first", words=count,
                         evaluations=evaluations, observations=evaluations, hits=hits,
                         unsplit=count-len(hits), cpu_ns=process_time_ns()-start))
    if not rows[0]["hits"] or rows[0]["hits"] != rows[1]["hits"][:1]:
        raise AssertionError(rows)
    return dict(states=p["states"], initial=initial, setup_evaluations=2, results=rows)


if __name__ == "__main__":
    sys.path.insert(0, sys.argv[1])
    from generated import steps
    print(json.dumps(search(json.loads(Path("experiments.json").read_text()), steps["timer"])))
