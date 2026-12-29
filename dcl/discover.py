"""Shortest distinguishing words from deterministic Mealy tables."""
from collections import deque
from itertools import combinations, product
import json
from pathlib import Path
import sys
from time import process_time_ns


def advance(rows, pair, action, view):
    (p, y), (q, z) = (rows[i][action] for i in pair)
    if any(y[k] != z[k] for k in view):
        return None
    return tuple(sorted((p, q)))


def shortest(rows, pair, view, limit):
    queue = deque([(pair, ())])
    visited = {pair}
    cost = 0
    while queue:
        current, prefix = queue.popleft()
        if len(prefix) >= limit:
            raise ValueError("incomplete word horizon")
        for symbol in range(len(rows[0])):
            cost += 2
            successor = advance(rows, current, symbol, view)
            if successor is None:
                return prefix + (symbol,), cost
            if successor[0] != successor[1] and successor not in visited:
                visited.add(successor)
                queue.append((successor, prefix + (symbol,)))
    return None, cost


def fixed(rows, pair, view, budget, limit):
    # Independent trials reset to the supplied pair. No prefix reuse.
    cost = 0
    for length in range(1, limit+1):
        for word in product(range(len(rows[0])), repeat=length):
            current = pair
            for n, symbol in enumerate(word, 1):
                if cost+2 > budget:
                    return None, cost
                cost += 2
                current = advance(rows, current, symbol, view)
                if current is None:
                    return word[:n], cost
    return None, cost


def study(table, view, budget, limit):
    rows = table["edges"]
    pairs = list(combinations(range(len(rows)), 2))
    start = process_time_ns()
    answers = [shortest(rows, p, view, limit) for p in pairs]
    middle = process_time_ns()
    baseline = [fixed(rows, p, view, budget, limit) for p in pairs]
    finish = process_time_ns()
    details = [[*p, w, c, f, d] for p, (w, c), (f, d) in zip(pairs, answers, baseline)]
    return dict(model=table["model"], view=view, pairs=details,
                search_cpu_ns=middle-start, fixed_cpu_ns=finish-middle)


def run(spec, tables):
    budget = spec["observation_budget_per_pair"]
    limit = spec["word_limit"]
    if (budget, limit, spec["fixed_order"]) != (128, 32, "shortlex"):
        raise ValueError("unexpected protocol")
    result = []
    for model in spec["models"]:
        versions = [t for t in tables if t["model"] == model["name"]]
        primary = versions[0]
        for t in versions[1:]:
            if t["states"] != primary["states"] or t["edges"] != primary["edges"]:
                raise ValueError("representation differs", t["version"])
        if not 1 <= len(primary["states"]) <= 32:
            raise ValueError("state bound")
        for view in model["views"]:
            result.append(study(primary, view, budget, limit))
    return result


if __name__ == "__main__":
    data = json.loads(Path(sys.argv[1]).read_bytes())
    print(json.dumps(run(json.loads(Path("discovery.json").read_bytes()), data)))
