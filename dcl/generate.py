"""Finite, deterministic generation. No transition code or acceptance predicates."""
from itertools import product
from math import prod


def frames(domains, fields):
    axes = [k if isinstance(k, list) else domains[k] for k in fields.values()]
    if prod(map(len, axes)) > 128:
        raise ValueError("frame count")
    return [dict(zip(fields, row)) for row in product(*axes)]


def cases(spec):
    budget = 512
    for keys, state, inputs, length, prop in spec["grid"]:
        starts = frames(spec["domains"], state)
        alphabet = frames(spec["domains"], inputs)
        if not 1 <= length <= 32:
            raise ValueError("length")
        budget -= len(keys) * len(starts) * len(alphabet)**length
        if budget < 0:
            raise ValueError("case count")
        for key, start in product(keys, starts):
            for word in product(alphabet, repeat=length):
                yield dict(key=key, state=start, inputs=list(word), property=prop)
    for keys, state, names, rows, prop in spec["sequences"]:
        budget -= len(keys)
        if budget < 0 or not 1 <= len(rows) <= 32:
            raise ValueError("sequence")
        for key in keys:
            yield dict(key=key, state=state, property=prop,
                       inputs=[dict(zip(names, row, strict=True)) for row in rows])


if __name__ == "__main__":
    import json
    import sys
    print(json.dumps(list(cases(json.load(sys.stdin)))))
