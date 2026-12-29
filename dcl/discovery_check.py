"""Independent finite reference, reverse product distances and replay checks."""
from itertools import product, combinations
from collections import Counter
from pathlib import Path
from time import process_time_ns
import json
import sys

from portable import network

INPUTS = dict(timer="charge reset veto", latch="set clear", relay="charge reset veto clear",
              loop="charge reset clear", ordered="charge reset clear")
VIEWS = {k: [[0]] if k in ("timer", "latch") else [[1], [0, 1]] for k in INPUTS}
INITIAL = dict(timer=(0,), latch=(False,), relay=(0, False, False),
               loop=(0, False, False, False), ordered=(0, False, False))


def require(condition, *message):
    if not condition:
        raise AssertionError(message)


def reference(name, s, x):
    if name == "latch":
        bit = (s[0] or x["set"]) and not x["clear"]
        return (bit,), [bit]
    veto = x["veto"] if "veto" in x else s[-1]
    # Tables indexed by old timer count, with explicit reset and veto priority.
    n = 0 if x["reset"] else s[0] if veto else (
        (2, 3, 3, 3) if x["charge"] else (0, 0, 1, 2))[s[0]]
    signal = n != 0 and not veto
    if name == "timer":
        return (n,), [signal]
    event = signal if name == "ordered" else s[2]
    bit = not x["clear"] and (s[1] or event)
    values = (n, bit)
    if name != "ordered":
        values += (signal,)
    if name != "relay":
        values += (bit,)
    return values, [signal, bit]


def alphabet(k):
    names = INPUTS[k].split()
    return [dict(zip(names, v)) for v in product((False, True), repeat=len(names))]


def closure(k):
    # Reference fixed point independent of native state numbering and exploration.
    states = {INITIAL[k]}
    actions = alphabet(k)
    expected = {}
    while states - expected.keys():
        for state in states - expected.keys():
            expected[state] = [reference(k, state, a) for a in actions]
            states.update(t for t, _ in expected[state])
        require(len(states) <= 32, "reference state bound")
    return expected


def stores(k, s):
    cells = {}
    if k != "latch":
        buf = {"veto": s[-1]} if k in ("ordered", "loop") else {}
        cells["t"] = [{"left": s[0]}, buf]
    if k != "timer":
        buf = {"set": s[2]} if k in ("relay", "loop") else {}
        cells["l"] = [{"bit": s[0] if k == "latch" else s[1]}, buf]
    return cells


def same(a, b):
    # JSON distinguishes true from 1 where Python's ordinary equality would not.
    return json.dumps(a, sort_keys=True) == json.dumps(b, sort_keys=True)


def checked_edges(t, expected, steps):
    name = t["model"]
    states = list(map(tuple, t["states"]))
    require(same(states[0], INITIAL[name]) and len(states) == len(set(states))
            and set(states) == expected.keys(), "reachability", name)
    links = {key: ("latch" if key == "l" else t["version"],
                   {port: src for _, port, src in wires}) for _, key, wires in t["links"]}
    count = 0
    for s, row in zip(states, t["edges"], strict=True):
        for x, (idx, ports), (target, outputs) in zip(alphabet(name), row, expected[s], strict=True):
            require(type(idx) is int and 0 <= idx < len(states) and
                    same([states[idx], ports], [target, outputs]), "native edge", name, s, x)
            new, obs = network(steps, links, x, stores(name, s))
            require(same(new, stores(name, target)) and
                    same([obs[n]["on"] for n in links], outputs), "portable edge", name, s, x)
            count += 1
    return count


def distances(expected, states, view):
    # Construct the complete product before computing the least fixed point.
    product_graph = {}
    for i, j in combinations(range(len(states)), 2):
        successors = []
        for (a, y), (b, z) in zip(expected[states[i]], expected[states[j]], strict=True):
            if [y[h] for h in view] != [z[h] for h in view]:
                successors.append("split")
            else:
                successors.append(tuple(sorted((states.index(a), states.index(b)))))
        product_graph[i, j] = successors
    distance = {"split": 0}
    while True:
        nxt = {p: 1 + min(distance[q] for q in edges if q in distance)
               for p, edges in product_graph.items()
               if p not in distance and any(q in distance for q in edges)}
        if not nxt:
            break
        distance.update(nxt)
    return product_graph, distance


def witness(graph, p, word, distance):
    require((word is None) == (p not in distance), "false distinction or missed split", p)
    if word is not None:
        require(len(word) == distance[p], "nonminimal", p)
        for action in word:
            require(type(action) is int and 0 <= action < len(graph[p]), "invalid action")
            p = graph[p][action]
        require(p == "split", "bad trace")


def baseline(graph, p, budget):
    # Charge both observations per tick, including recomputed prefixes.
    remaining = budget // 2
    for length in range(1, 33):
        for word in product(range(len(graph[p])), repeat=length):
            at = p
            for a in word:
                if remaining == 0:
                    return None, budget
                remaining -= 1
                if at[0] != at[1]:  # Merged runs cannot split again.
                    at = graph[at][a]
                if at == "split":
                    return list(word), budget-remaining*2
    raise AssertionError("baseline horizon")


def access_words(expected, initial):
    access = {initial: []}
    layer = [initial]
    while layer:
        more = []
        for s in layer:
            for symbol, (target, _) in enumerate(expected[s]):
                if target not in access:
                    access[target] = access[s] + [symbol]
                    require(len(access[target]) <= 32, "access horizon")
                    more.append(target)
        layer = more
    require(access.keys() == expected.keys(), "inaccessible state")
    return access


def check_charge(graph, pair, word, cost):
    # Expand complete layers of unique off-diagonal pairs in action order.
    layer, seen = [pair], {pair}
    used = 0
    while layer:
        more = []
        for current in layer:
            for target in graph[current]:
                used += 2
                if target == "split":
                    require(word and cost == used, "search accounting", pair)
                    return
                if target[0] != target[1] and target not in seen:
                    more.append(target)
                    seen.add(target)
        layer = more
    require(word is None and cost == used, "equivalence accounting", pair)


def summarize(row, states, expected):
    view = row["view"]
    graph, distance = distances(expected, states, view)
    require([tuple(p[:2]) for p in row["pairs"]] == list(graph), "pair coverage")
    hist = Counter()
    search_hits = fixed_hits = spent = fixed_cost = full = 0
    for i, j, word, cost, fixed, used in row["pairs"]:
        pair = i, j
        witness(graph, pair, word, distance)
        check_charge(graph, pair, word, cost)
        require((fixed, used) == baseline(graph, pair, 128), "fixed-order mismatch", pair)
        hist[str(len(word)) if word else "equivalent"] += 1
        search_hits += int(bool(word) and cost <= 128)
        fixed_hits += int(bool(fixed))
        spent += min(cost, 128)
        full += cost
        fixed_cost += used
    classes = []
    for i in range(len(states)):
        for group in classes:
            if (group[0], i) not in distance:
                group.append(i)
                break
        else:
            classes.append([i])
    require(all((a, b) not in distance for g in classes for a, b in combinations(g, 2)),
            "inconsistent partition")
    return dict(model=row["model"], view=view, classes=classes, histogram=hist,
                pairs=len(graph), product_edges=sum(map(len, graph.values())),
                search_hits=search_hits, fixed_hits=fixed_hits,
                search_observations=spent, fixed_observations=fixed_cost,
                full_observations=full, false_distinctions=0)


def retained_examples(states, expected, results):
    # Preserve the actual traces, including the common observation prefixes.
    rows = []
    for name, left, right, length in [("timer", 0, 2, 3), ("loop", 3, 8, 1),
                                      ("loop", 2, 7, 0), ("loop", 4, 7, 5)]:
        view = VIEWS[name][0]
        study = next(r for r in results if r["model"] == name and r["view"] == view)
        word = next(w for i, j, w, *_ in study["pairs"] if (i, j) == (left, right))
        require(len(word or []) == length, "witness regression")
        if word is None:
            # A concrete idle example alongside the all-words equivalence check.
            word = [0]
        traces = []
        for idx in (left, right):
            s = states[name][idx]
            trace = []
            for symbol in word:
                s, y = expected[name][s][symbol]
                trace.append(y)
            traces.append(trace)
        rows.append(dict(model=name, pair=[left, right], view=view, word=word,
                         equivalent=length == 0, full_output_traces=traces))
    return rows


def verify(tables, results, steps):
    start = process_time_ns()
    expected = {k: closure(k) for k in INPUTS}
    versions = [(k, v) for k in INPUTS for v in
                (["latch"] if k == "latch" else ["timer", "timer_tree", "timer_graph"])]
    require([(t["model"], t["version"]) for t in tables] == versions, "versions")
    require([(r["model"], r["view"]) for r in results] ==
            [(k, v) for k in INPUTS for v in VIEWS[k]], "view coverage")
    count = sum(checked_edges(t, expected[t["model"]], steps) for t in tables)
    middle = process_time_ns()
    states = {t["model"]: list(map(tuple, t["states"])) for t in tables}
    rows = [summarize(r, states[r["model"]], expected[r["model"]]) for r in results]
    # Reject three deliberate errors with the same witness checker.
    for word, dist in [([0], {}), (None, {(0, 1): 1}), ([0, 0], {(0, 1): 1})]:
        try:
            witness({(0, 1): ["split"]}, (0, 1), word, dist)
        except AssertionError:
            continue
        raise AssertionError("mutation survived")
    access = {}
    for k in INPUTS:
        paths = access_words(expected[k], INITIAL[k])
        access[k] = [paths[s] for s in states[k]]
    examples = retained_examples(states, expected, results)
    return dict(states=states, access=access, examples=examples,
                transitions_per_runtime=count, results=rows,
                edge_check_cpu_ns=middle-start, product_check_cpu_ns=process_time_ns()-middle,
                rejected=["false distinction", "missed split", "nonminimal word"])


if __name__ == "__main__":
    root = Path(sys.argv[1])
    sys.path.insert(0, str(root))
    protocol = json.loads(Path("discovery.json").read_bytes())
    require([(m["name"], m["inputs"]) for m in protocol["models"]] ==
            [(k, v.split()) for k, v in INPUTS.items()], "input order")
    from generated import steps
    print(json.dumps(verify(json.loads((root/"tables").read_bytes()),
                            json.loads((root/"search").read_bytes()), steps)))
