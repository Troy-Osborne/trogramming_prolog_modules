# Compositional information geometry (working title)

Status: research proposal, 2026-12-22; no new experimental results or clinical claims.

The owner reports that both historical encodings were generated automatically by an existing Prolog algorithm applicable to higher polytopes. The algorithm is retained by the owner but not yet supplied for this work. Recover and verify it rather than reinventing it. Historical sources: [Hexadecachoron-Correction](https://github.com/Troy-Osborne/Hexadecachoron-Correction) and [TriangularPrismEncoding](https://github.com/Troy-Osborne/TriangularPrismEncoding). The former documents vertex bits and XOR face incidence; generality and stitching behavior remain unverified.

Research question: can informational properties be predicted, composed, discovered and transferred through heterogeneous geometric structures independently of substrate? Explore the forward map geometry -> encoding -> characterization and inverse map observations or desired capabilities -> candidate geometry. Stitch different polytopes along explicit interfaces; investigate emergent constraints, degeneracies, redundancy, propagation, hidden dimensions, local versus global consistency, functional equivalence and directional distances. Compare exact XOR with learned probabilistic and other typed constraints. Biological observations are not engineered codewords; violations can be genuine biology, measurement error or model failure.

Test optimistic hypothesis (composition enables predictive reuse) against skeptical hypothesis (interface effects defeat local predictions); evaluate intermediate models using held-out compositions and matched baselines. Preserve negative results. Use bounded native SWI-Prolog experiments with reproducible evidence, no mandatory cloud compute. No patient data or clinical deployment in this proposal.

## Repository responsibility

Recover and wrap the owner's existing Prolog geometry-to-encoding generator before implementing replacements. Define reusable encoding, decoding, weighted directional distance, probabilistic constraints and partial reconstruction interfaces. Keep biomedical dependencies out.

## Coordination

Canonical coordination: [Shared research proposal](https://github.com/Troy-Osborne/Shared/blob/research/compositional-information-geometry-20261222/docs/research/compositional-information-geometry.md).
