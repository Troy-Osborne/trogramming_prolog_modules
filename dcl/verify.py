"""Independent acceptance for generated code and SWI traces."""
import json
import sys
from collections import Counter
from fractions import Fraction
from pathlib import Path
from oracle import expected


def unpack(v):
    if isinstance(v, list) and len(v) == 2 and all(type(n) is int for n in v):
        return Fraction(*v)
    if isinstance(v, dict):
        return {k: unpack(x) for k, x in v.items()}
    if isinstance(v, list):
        return list(map(unpack, v))
    return v


def equal(a, b):
    if type(a) is dict and type(b) is dict:
        return a.keys() == b.keys() and all(equal(a[k], b[k]) for k in a)
    if type(a) is list and type(b) is list:
        return len(a) == len(b) and all(equal(x, y) for x, y in zip(a, b))
    return (type(a) in (int, Fraction) and type(b) in (int, Fraction) and a == b
            or type(a) is type(b) and a == b)


def check(actual, wanted, where):
    if not equal(actual, wanted):
        raise AssertionError((where, actual, wanted))


def verify(cases, native, steps, init):
    counts = Counter()
    observations = 0
    check(len(cases), 508, "frozen fixture coverage")
    for case, trace in zip(cases, native, strict=True):
        key = case["key"]
        s = old = unpack(case["state"])
        if key == "motif":
            check(init[key], s, key)
        for j, (u, answer) in enumerate(zip(case["inputs"], trace, strict=True)):
            frame = unpack(u)
            s, y = expected(key, s, frame)
            old, z = steps[key](frame, old)
            check([old, z], [s, y], (key, j, "python", case))
            check(unpack(answer), [s, y], (key, j, "native", case))
            observations += sum(map(len, y.values())) if key == "motif" else len(y)
            counts[case["property"]] += 1
    for x in [None, True, 0.0, 5, "absent", "expired", "unknown"]:
        try:
            steps["threshold"]({"x": x}, {})
        except ValueError:
            continue
        raise AssertionError(x)
    # Mutation test: use an intentionally wrong inclusive cut at the boundary.
    def mutant(x, s):
        return s, {"on": x["x"] >= 0}
    try:
        check(list(mutant({"x": 0}, {})), list(expected("threshold", {}, {"x": 0})), "inclusive cut")
    except AssertionError:
        pass
    else:
        raise AssertionError("mutation survived")
    check(sum(counts.values()), 823, "step coverage")
    check(observations, 963, "observation coverage")
    return dict(cases=len(cases), steps=sum(counts.values()), observations=observations,
                by_property=counts, rejected=["inclusive cut", "7 invalid inputs"])


if __name__ == "__main__":
    root = Path(sys.argv[1])
    sys.path.insert(0, str(root))
    from generated import steps, init
    print(json.dumps(verify(*(json.loads((root / k).read_text()) for k in ("cases", "native")),
                            steps, init)))
