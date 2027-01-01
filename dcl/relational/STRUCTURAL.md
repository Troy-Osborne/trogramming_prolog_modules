# ARC-005 • structural fixture

Base 0b582c994f04251c734df29073d01b5e7b23adb0. Implementation
573b696083422eaa72139103e7a6b6adda7dcc4f. NSR review/arc-005 owns search,
neural checks, policy and trial evidence. No new compiler primitive.

The existing relations.pl classifies operational roles and preserves original
expressions. Its network links name source ports, not abstract adjacencies.
The kernel checks types, complete targets, single ownership and timing.
Instantaneous edges must point forward, while delayed edges require state.
A cyclic graph of entities does not mean a cyclic computation. For one
snapshot, ordinary combinational bindings over pairs suffice. No network
clock, recurrence, message passing or delay is implied.

The fixture accepts ground shape(Pairs, Map, AnchorIndex, Compare, K).
Pairs contains six distinct undirected pairs of different terminals 0..5,
smaller endpoint first. List position identifies a binding. AnchorIndex
selects one binding. Map and Compare range over and, or, xor. Count the
other five comparisons returning true and read whether the count reaches K
in 1..5. Order the pairs lexically for the NSR packet. One example is

```prolog
shape([[0,2],[0,3],[1,4],[1,5],[2,5],[3,4]],xor,0,xor,3)
```

Each edge becomes a propagation binding. Exclusive OR is Boolean inequality,
written negate(eq(...)). The readout uses choose, add and gt. All expressions
pass through relation_lower, canonical lower and verify_mapping. probe/3
requires agreement of direct and kernel execution. The existing transpiler
already handles this vocabulary through the SWI export. No transpiler run or
generated-code acceptance is claimed. A declaration lives in an isolated test
catalogue. The shared fixture ID is unsuitable for mixing definitions in one
catalogue. Retain the full shape and mapping. No untrusted goal dispatch.

Run from the repository root on Linux or native Windows with SWI 9.2.9.

```sh
swipl -q -f none -s dcl/tests.pl -g run_tests -t halt
swipl -q -f none -s dcl/relational/structural_tests.pl -g run_tests -t halt
```

Native Windows acceptance remains pending. No production extension requested.
