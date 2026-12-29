# Proposed semantic contract

A definition denotes a relation R(c,i,s,s′,o,e) over context, input frame, old and successor store, output frame and typed effect records. The first profile requires one successful tuple for each admitted (c,i,s). Rejection is outside the relation. No partial store, output or effect escapes rejection. Structural completeness can be checked at admission. Totality under numeric limits needs a separate proof or exhaustive domain check. A successful trace establishes neither.

Keep component(Id, Interface, StateSchema, Parameters, TimeModel, Behaviour, Effects) as the source envelope. Use component_advance(Definition, Context, Inputs, PreviousState, SuccessorState, Outputs, Effects) as a forward query with ground acyclic input data. Keep source parsing, translation and admission separate from the step. No goal-valued field, dynamic predicate resolution or host effect dispatch. The first clock is a single synchronous tick and the effect alphabet is empty.

## Identity and provenance

Use a family name and a version bound to the complete denotation-bearing declaration (including initialization, domains, fixed parameters, timing and effect contract). Reject reuse of a version for a changed declaration in a catalogue. Conservative version splits are acceptable. Retain original sources, node IDs and translation witnesses separately. A witness describes a mapping to a particular kernel, without asserting general equivalence. A semantics-preserving alternate source requires evidence under a named scope before sharing a mathematical identity.

Record implementation and compiler revision, execution profile and limits, evidence receipts, and applicability assumptions separately. New evidence cannot edit a transition or its version. Narrower evidence coverage changes justified uses. A change in an actual input domain changes the declaration.

## One tick

1. Validate named scalar single-driver ports by domain, unit, shape, multiplicity and clock. Observed zero is data. Absence, unknown and expiry carry distinct reasons. Reject unavailable required values. Require explicit conversion and aggregation components.
2. Freeze the old store. Strata (activity, behavioural, learning, structural) annotate ownership and imply no sequencing. Fixed parameters never appear among update targets.
3. Evaluate acyclic shared bindings. Require exactly one total assignment per state slot. Within an assignment use descending distinct guard priorities with a mandatory fallback. Select only the winning branch. Check even unreachable branches for type errors.
4. Form the whole candidate store before readout. Explicit old and successor reads determine observation timing. Check bounds before commit. Use exact integer and rational arithmetic with reduced numerator and denominator limits after every operation. Reject division by zero, implicit rounding, overflow and out-of-domain results. Saturation must be explicit.
5. Keep instance stores distinct. Read previous-state edges from the frozen snapshot and delayed outputs from initialized buffers. Instantaneous output edges must point forward in a declared order. Commit stores and buffers together. Reject algebraic loops even when a particular input might make one harmless.

## Extension boundary

A time model needs its own context, admissibility, progress and result contracts. Event queues need tie handling and expiry. Stochastic kernels need probability laws and sampling provenance. Nondeterminism needs sets of successors and a scheduler contract. Continuous models need flow and error contracts. Mixed models need synchronization and boundary semantics. Reject all of these in the first profile. Future effect records require typed payloads and a separate trusted host policy. Definitions cannot change their compiler, verifier or admission rules.
