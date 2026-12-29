"""Independent expected traces. No DCL plan, generated functions or runtime imports."""
from fractions import Fraction as F


def expected(key, s, u):
    if key == "mean":
        return {}, {"mean": F(u["x"] + u["y"], 2)}
    if key.startswith("timer"):
        rate = {"timer_slow": 1, "timer": 2, "timer_tree": 2, "timer_graph": 2, "timer_fast": 3}[key]
        n = s["left"]
        if u["reset"]:
            n = 0
        elif not u["veto"]:
            n = min(3, n + rate) if u["charge"] else max(0, n - 1)
        return {"left": n}, {"on": bool(n) and not u["veto"]}
    if key.startswith("threshold"):
        return {}, {"on": u["x"] >= (0 if key == "threshold_low" else 1)}
    if key == "veto":
        return {}, {"on": u["x"] and not u["clear"]}
    if key == "toggle":
        b = u["pulse"] != s["bit"]
    elif key == "latch":
        b = not u["clear"] and (u["set"] or s["bit"])
    elif key.startswith("hysteresis"):
        b = u["x"] >= ((-2 if key.endswith("low") else -1) if s["bit"] else 2)
    elif key.startswith("triangle"):
        center = 1 if key.endswith("low") else 2
        return {}, {"gain": max(0, 1 - abs(center - u["frequency"]))}
    elif key.startswith("learner"):
        w = s["w"]
        rate = 2 if key.endswith("fast") else 1
        delta = rate * (2 * u["reward"] - 1) * u["enable"]
        n = sorted([0, 3, w + delta])[1]
        return {"w": n}, {"before": w, "after": n, "full": n == 3}
    elif key.startswith("resonator"):
        d, k = F(1, 4 if key.endswith("low") else 2), F(1, 2) + u["mod"]
        matrix = ((d, -k, u["drive"]), (k, d, 0))
        def dot(row):
            return sorted([-2, 2, sum(a*b for a, b in zip(row, (s["x"], s["y"], 1)))])[1]
        x, y = map(dot, matrix)
        fire = not u["reset"] and 4*x > 5
        if fire or u["reset"]:
            x = y = 0
        return {"x": x, "y": y}, {"spike": fire, "x": x}
    elif key == "motif":
        t, a = expected("timer", s["t"][0], dict(charge=u["charge"], reset=u["reset"], **s["t"][1]))
        r, b = expected("resonator", s["r"][0], dict(drive=a["on"], mod=u["mod"], reset=u["reset"]))
        l, c = expected("learner", s["l"][0], dict(enable=u["enable"], reward=b["spike"]))
        return dict(t=[t, {"veto": c["full"]}], r=[r, {}], l=[l, {}]), dict(t=a, r=b, l=c)
    else:
        raise ValueError(key)
    return {"bit": b}, {"on": b}
