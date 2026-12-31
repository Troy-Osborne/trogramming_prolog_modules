"""Compare generated steps to the supplied literal development vectors."""
import json
from pathlib import Path
import sys

from portable import network

ROOT = Path(__file__).resolve().parent


def run(data, plans, steps, initial):
    def links(key):
        return {name: (name, {port: source for _, _, port, source in wires})
                for _, name, wires in plans["topologies"][key]}

    def state(case, values):
        local = dict(zip(case["state"], values, strict=True))
        if case["law"] in plans["topologies"]:
            pending = {"set": local.pop("pending_set")} if "pending_set" in local else {}
            return {"relay": [{}, {}], "latch": [local, pending]}
        return local

    def tick(case, inputs, old):
        frame = dict(zip(case["inputs"], inputs))
        key = case["law"]
        if key in plans["topologies"]:
            stored, outputs = network(steps, links(key), frame, old)
            return stored, {name: v["on"] for name, v in outputs.items()}
        return steps[key](frame, old)

    count = 0
    for case in data["sequences"]:
        old = state(case, case["initial"])
        for inputs, target, outputs in case["steps"]:
            old, observed = tick(case, inputs, old)
            wanted = dict(zip(case["outputs"], outputs, strict=True))
            if json.dumps([old, observed], sort_keys=True) != json.dumps(
                    [state(case, target), wanted], sort_keys=True):
                raise AssertionError(case["id"], old, observed)
            count += 1
    for neg in data["negative_cases"]:
        case = next(c for c in data["sequences"] if c["law"] == neg["law"])
        old = state(case, neg["initial"])
        frozen = json.dumps(old)
        try:
            tick(case, neg["frame"], old)
        except ValueError:
            if json.dumps(old) != frozen:
                raise AssertionError("mutated state")
        else:
            raise AssertionError(neg["id"])
    toggle = steps["enabled_toggle"]
    if toggle({"enable": True, "pulse": True}, initial["enabled_toggle"]) != (
            {"bit": True}, {"on": True}):
        raise AssertionError("toggle")
    wires = links("feedback")
    current = {"gated_relay": [{}, {"veto": False}], "latch": [{"bit": False}, {}]}
    observed = []
    for _ in range(2):
        current, outputs = network(steps, wires, {"pulse": True, "clear": False}, current)
        observed.append([outputs[k]["on"] for k in wires])
    if observed != [[True, True], [False, True]]:
        raise AssertionError("reciprocal feedback", observed)
    return dict(steps=count, atomic_refusals=len(data["negative_cases"]),
                controls=["enabled_toggle", "delayed_feedback"])


if __name__ == "__main__":
    directory = Path(sys.argv[1])
    sys.path.insert(0, str(directory))
    from generated import steps, init
    print(json.dumps(run(json.loads((ROOT/"fixtures/traces.json").read_bytes()),
                         json.loads((directory/"plans.json").read_bytes()), steps, init)))
