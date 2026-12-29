# DCL-001 review library

The entry point is [dcl.pl](dcl.pl). All implementation and evidence live in this directory. See [inspection](INSPECTION.md), [semantic rationale](SEMANTICS.md) and [research gates](ROADMAP.md). This is a bounded synchronous research profile. No NSR, graph, probe or numbers dependency.

## Replay

From this directory with native SWI-Prolog (including PLUnit, time and HTTP JSON) and Python 3.10+ on PATH, run `./accept.sh` on Debian or `accept.cmd` in Windows Command Prompt. Python is invoked as python3 and python respectively. A checkout with .git also uses Git for revision reporting. In the original disposable workspace only, run `source /workspace/scratch/env` before the Debian command for its private installation. The launcher prints the path of a unique temporary JSON receipt even on a test failure. It stops on the first failed phase. Keep the receipt before clearing temporary storage.

For native use, launch `swipl -q -f none` in this directory.

```prolog
?- [dcl, examples].
?- example(timer,D), initial(D,S),
   component_advance(D,tick,[charge-true,reset-false,veto-false],S,N,O,[]).
% N = [left-2], O = [on-true]
?- motif(M), network_initial(M,S),
   network_step(M,[charge-true,reset-false,mod-0,enable-true],S,N,O,[]).
```

The library accepts data terms. Never consult an untrusted .pl file to obtain data. The Prolog modules, Python generator, verifier, compiler and runtime are trusted code. Component terms cannot supply callbacks or loading directives. Generated Python should be built locally from admitted definitions. The compiler's intermediate JSON is an internal format, not an admission boundary for imported plans.

## Data contract

```prolog
component(id(Family,PositiveVersion),io(Inputs,Outputs),Slots,Params,
          sync(tick),Source,[])
port(Name,Domain,Unit,scalar,tick,one)
slot(Name,Domain,Initial,Stratum)
param(Name,Domain,Fixed)
```

* All input arguments must be ground, acyclic and bounded. Names are atoms of 1–48 characters excluding true, false and null. Names are unique per namespace. Domains are bool (true or false), i(L,H) (integers) and q(L,H) (rationals, including integers), inclusive. Stratum is none, activity, behavioural, learning or structural. All state is local to the supplied instance. Structural labels confer no topology mutation capability.
* Frames are complete lists of Name-Value pairs in arbitrary order with no repeated keys. Absent, unknown and expired signals use atoms `absent`, `unknown`, `expired` and each produces a distinct signal error. An omitted required key is a frame error. All such inputs reject the tick. No implicit zero or last-value substitution. The sole context is tick. Effects are reserved as typed records with an empty alphabet. Any nonempty effect declaration, other time model or context is refused.
* `admit(D)` checks static structure, names, phase dependencies, kinds and constant domains. `initial(D,S)` returns validated initial state. `identity(D,VersionTerm)` binds ID, schemas, parameters, time, lowered plan and effects. Catalogue admission via `catalogue(Definitions)` fails for conflicting bindings of an ID. Include prior versions when checking an edit. There is no persistent global registry. Version changes are conservative even for alternative encodings. Source witnesses, bindings to implementations, evidence receipts and external applicability claims are separate. Equality of plan terms is a syntactic check only.
* `lower(D,mapping(Source,plan(Binds,Updates,Reads)))` retains the exact source. Target names and binding/node IDs map one-to-one. Rules map to nested choices in descending priority order with the fallback last. `verify_mapping/2` regenerates the mapping and requires term identity. This detects tampering, including wrong outputs. Independent finite tests address compiler mistakes. `advance(direct,D,tick,I,S,N,O,[])` evaluates original rules or graph edges after common admission. `advance(kernel,...)` executes the plan, as does component_advance/7. Direct and lowered execution share numeric primitives. Trees already use the kernel expression structure.

| Source | Declarations |
|---|---|
| tree(B,U,O) | B is a list of bind(Key,Domain,Expr). U and O are target-expression pairs. |
| rules(B,U,O) | Same bindings. Every target has Key-cases([when(IntegerPriority,Boolean,Expr),...],Fallback). Highest true wins. Ties reject even if disjoint. |
| graph(N,U,O) | Ordered node(Key,Domain,Operator,Operands) declarations. Operands are literals or in, par, old and earlier ref leaves. Endpoints are target-leaf pairs. next is also allowed in readouts. |

Exactly one update per slot and one expression per output, including explicit holds. Bindings and graph nodes are eager and ordered. Updates see the frozen store. Readouts can see both stores. Invalid results reject the entire tick. Forward references and cycles fail. Slot and output bounds are runtime checks. Structural totality does not prove numeric totality.

Expressions use true, false, integer literals, q(Rational), in(K), old(K), par(K), ref(K) and readout-only next(K). Use SWI exact literals such as 1r2. and/2, or/2 and negate/1 are strict Boolean operators. eq/2 requires the same kind, gt/2 the same numeric kind. add, sub and mul are binary with identical numeric kinds. to_q/1 explicitly widens an integer. divide/2 requires two rationals and a nonzero divisor. choose(Guard,A,B) is lazy with like-typed branches, both statically checked. A graph choice has already evaluated its predecessor nodes. clip(X,L,H) saturates within ordered like-typed limits. Use clip(add(old(K),Delta),L,H) for bounded accumulation. No rounding or wraparound. Reduced |numerator| and denominator must each be at most 2147483647 after every operation, including intermediates before saturation. The same magnitude limit covers integers. Rationals have positive denominators. Invalid arithmetic, out-of-range outputs and growth reject the step. See tests.pl for negative cases.

## Composition

A network is an ordered list of Key-instance(Definition,Wires). Each input has exactly one Name-Source. The four sources are external(Key), previous(Instance,Slot), now(Instance,Port) and delay(Instance,Port,Seed). Same-name external fanout requires identical domains and units. State edges carry unitless values (unit). A now source must precede its sink. The other two internal sources read the old state snapshot or a one-tick buffer. Network state is an ordered list of Key-cell(Slots,DelayPairs) with delay pairs in wire order. Only the complete new network state and per-instance outputs are returned. An instantaneous cycle has no schedule in this model.

Wire compatibility uses exact port domains and units. Shape, clock and multiplicity are fixed. Aggregation requires separate ports and an explicit operator. Unit conversion requires a declared component with the appropriate input and output units and formula. No physical dimensional inference inside arithmetic. See bridge.pl's mean declaration for aggregation and numeric conversion. The motif in examples.pl drives the resonator from the timer, rewards the learner from the spike, then feeds full back to veto one tick later.

## Reference conventions

| Definition | One-tick behavior |
|---|---|
| threshold, veto | Strictly above cut. Boolean input masked by clear, respectively. |
| latch, toggle | Clear beats set. A pulse complements the previous bit. Both read the successor. |
| hysteresis | Above hi sets, below lo clears, equality and interior hold. |
| timer | Reset clears even under veto. Otherwise veto holds and silences. Charge adds rate up to 3. Idle subtracts one down to zero. Output tests positive successor with veto suppression. |
| triangle | Static max(0,1−abs(frequency−center)). No oscillator or dynamical RF claim. |
| resonator | k = 1/2 + mod, with mod in [−1/4,1/4]. Compute a = d x − k y + drive and b = k x + d y from old x,y. Clip each to [−2,2]. Reset suppresses spike. Otherwise a > 5/4 spikes. Reset or spike clears both coordinates, else commit a,b. Read successor x. |
| learner | Enabled reward adds step, enabled nonreward subtracts it. Clamp to [0,3]. Disabled holds. Return old and new weight and successor full flag. |

The resonator has complex conjugate linear eigenvalues d ± ik with magnitude below one for the declared d and k. This describes the unforced unclipped update. Long exact traces can exceed the rational budget. Historical compatibility is untested.

## Transpilation and experiments

```sh
swipl -q -f none -s bridge.pl -g export -t halt | python3 -B transpile.py > generated.py
```

Use generated.init[name] and generated.steps[name](input_dict, state_dict) returning (new_dict, outputs). Use fractions.Fraction for nonintegral rationals. The motif uses the same entry point. No generated file is needed in Git. bridge:emit/2 converts any admitted local definition to the spec record. Register named examples as spec/2 for the sample export. The sample network export is tied to motif/1. The kernel itself accepts arbitrary bounded networks. Interchange uses JSON arrays for term arguments headed by the functor, and [numerator,denominator] in numeric positions.

experiments.json specifies finite domains, named variants with fixed parameter values in bridge.pl, state grids, word lengths, intervention sequences, motif, comparisons and pilot. generate.py enumerates without access to transitions. bridge:replay runs both native modes on local cases and the scheduled kernel on the motif. verify.py compares each portable and native step to oracle.py and checks frozen coverage. Expand those counts intentionally when changing the fixture. The pilot runs last. The JSON receipt records phases, exit codes, counts and measurements. Timing varies across replays.

Resource profile per definition, plan, network or frame is 2048 term occurrences, depth 64 including list spines, 64-character atoms and lists of at most 32 declarations per category. At most 32 instances and 32 wires per instance subject to the total term limit. Generation caps at 512 cases, 128 alternatives per frame axis product and 32 ticks per word. The launcher uses one active worker, 45 s per phase, 240 s overall deadline for child work and 512 KiB per intermediate file. Debian enforces RLIMIT_AS of 256 MiB per process and RLIMIT_FSIZE. Windows uses a process-memory Job Object and checks output sizes on return. Failure to install the process limit aborts acceptance. The launcher targets 128 MiB RSS. These limits apply to acceptance, not arbitrary external callers.
