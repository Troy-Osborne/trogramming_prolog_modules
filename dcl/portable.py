"""Trusted runtime for code generated from admitted DCL plans."""
from fractions import Fraction as Q


def exact(v):
    if type(v) not in (int, Q) or max(abs(v.numerator), v.denominator) > 2147483647:
        raise ValueError("growth or non-exact number")
    return v


def checked(t, v):
    if type(v) is str and v in ("absent", "expired", "unknown"):
        raise ValueError(v)
    if t == "bool":
        if type(v) is not bool:
            raise ValueError("boolean required")
    else:
        kind, low, high = t
        if not low <= exact(v) <= high or (kind == "i" and type(v) is not int):
            raise ValueError("domain")
    return v


def frame(schema, values):
    if type(values) is not dict or values.keys() != schema.keys():
        raise ValueError("frame")
    for key, domain in schema.items():
        checked(domain, values[key])
    return values


def clip(x, low, high):
    if low > high:
        raise ValueError("reversed bounds")
    return min(high, max(low, x))


def network(steps, links, x, stores):
    if stores.keys() != links.keys():
        raise ValueError("instances")
    used, outputs, states = set(), {}, {}
    for k, (name, wires) in links.items():
        state, buf = stores[k]
        args = {}
        if buf.keys() != {n for n, src in wires.items() if src[0] == "delay"}:
            raise ValueError("delay cells")
        for n, (op, a, *tail) in wires.items():
            if op == "external":
                used.add(a)
                args[n] = x[a]
            elif op == "now":
                args[n] = outputs[a][tail[0]]
            elif op == "previous":
                args[n] = stores[a][0][tail[0]]
            elif op == "delay":
                args[n] = buf[n]
            else:
                raise ValueError("wire")
        states[k], outputs[k] = steps[name](args, state)
    if x.keys() != used:
        raise ValueError("external ports")
    new = {}
    for k, (_, wires) in links.items():
        buf = {n: outputs[src[1]][src[2]] for n, src in wires.items() if src[0] == "delay"}
        new[k] = [states[k], buf]
    return new, outputs
