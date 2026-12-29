"""Generate ordinary Python functions from SWI bridge:export JSON only."""
import json
import sys
from fractions import Fraction as Q

LIMIT = 512 * 1024


def number(v):
    return Q(*v) if isinstance(v, list) else v


def schema(rows):
    return {k: t if t == "bool" else (t[0], number(t[1]), number(t[2]))
            for _, k, t, *_ in rows}


def initial(rows):
    return {k: number(v) for _, k, _, v, *_ in rows}


def expr(tree):
    if type(tree) in (int, bool):
        return repr(tree)
    op, *args = tree
    names = {"in": "i", "par": "p", "old": "s", "ref": "b", "next": "n"}
    if op in names:
        return f"{names[op]}[{args[0]!r}]"
    if op == "q":
        return repr(Q(number(args[0])))
    a, *rest = map(expr, args)
    if op == "to_q":
        return f"Fraction({a})"
    if op == "negate":
        return f"(not {a})"
    c = rest[0]
    if op == "choose":
        return f"({c} if {a} else {rest[1]})"
    if op == "clip":
        return f"clip({a},{c},{rest[1]})"
    if op == "divide":
        return f"exact(Fraction({a},{c}))"
    symbol = {"add": "+", "sub": "-", "mul": "*", "gt": ">", "eq": "==",
              "and": "&", "or": "|"}[op]
    pair = f"({a} {symbol} {c})"
    return f"exact({pair})" if op in ("add", "sub", "mul") else pair


def assignments(rows):
    return "{" + ",".join(f"{k!r}:{expr(v)}" for _, k, v in rows) + "}"


def generate(data):
    lines = ["from fractions import Fraction",
             "from portable import frame, checked, clip, exact, network",
             "steps, init = {}, {}"]
    for index, (key, record) in enumerate(data["defs"].items()):
        _, _, (_, inputs, outputs), state, params, (_, _, plan) = record
        _, binds, updates, reads = plan
        lines.extend([f"def step_{index}(i,s):", f"    frame({schema(inputs)!r},i)",
                      f"    frame({schema(state)!r},s)", f"    p,b = {initial(params)!r},{{}}"])
        for row in binds:
            _, k, _, v = row
            lines.append(f"    b[{k!r}] = checked({schema([row])[k]!r},{expr(v)})")
        lines.extend([f"    n = frame({schema(state)!r},{assignments(updates)})",
                      f"    return n,frame({schema(outputs)!r},{assignments(reads)})",
                      f"steps[{key!r}] = step_{index}", f"init[{key!r}] = {initial(state)!r}"])
    links = {k: (name, {n: src for _, n, src in wires}) for k, name, wires in data["net"]}
    lines.extend([f"links = {links!r}", "init['motif'] = {}"])
    for k, (name, wires) in links.items():
        buf = {n: number(src[3]) for n, src in wires.items() if src[0] == "delay"}
        lines.append(f"init['motif'][{k!r}] = [init[{name!r}].copy(), {buf!r}]")
    lines.append("steps['motif'] = lambda i,s: network(steps, links, i, s)")
    source = "\n".join(lines) + "\n"
    if len(source.encode()) > LIMIT:
        raise ValueError("generated file limit")
    return source


if __name__ == "__main__":
    raw = sys.stdin.buffer.read(LIMIT + 1)
    if len(raw) > LIMIT:
        raise ValueError("plan limit")
    print(generate(json.loads(raw)))
