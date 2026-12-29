# DCL-001 Debian comparison and acceptance

[Measured receipt](receipt.json) for clean implementation commit af149ee075db9f8659a10b9fbd7d5eb70d6ed3b7, based on 5ee690a7fcf3d74b9d3f443bcd9e3f20655448e0. The subsequent report commit adds evidence only. See [README](README.md) for replay and [roadmap](ROADMAP.md) for future gates.

## Scope and environment

Debian 13 x86-64, Python 3.12.14, SWI-Prolog 9.2.9. No discrepancy with the 9.2.9 reference version. APT's no-recommends simulation selected five new packages and zero upgrades. With no root privileges, downloaded and unpacked these signed-repository Debian packages under /workspace/scratch/local only and built SWI's library index there. The runtime uses a local PATH, SWI_HOME_DIR and LD_LIBRARY_PATH. No system installation, VPS access, consumer edits, publication, CI or network dependency for acceptance.

| Package | Debian version |
|---|---|
| swi-prolog-nox, swi-prolog-core, swi-prolog-core-packages | 9.2.9+dfsg-1+b1 |
| libossp-uuid16 | 1.6.4-1 |
| libtcmalloc-minimal4t64 | 2.16-1 |

**Native Windows and live VPS checks remain unexecuted.** Matching the runtime version cannot validate the Windows launcher, Job Object, paths, native libraries or the VPS environment. Keep target acceptance and historical NSR compatibility separate. No target acceptance claim.

## Correctness evidence

45 expanded PLUnit cases passed. The frozen experiment generated 508 cases, 823 logical ticks and 963 scalar output observations, counting each expected output once across implementations. For 817 local ticks the native direct and kernel results agreed exactly. The other six ticks used the three-instance scheduled kernel. Generated Python and native results matched independent mathematical expectations for every successor, output and motif buffer. No float tolerance. Parameter variants cover timer rates, threshold cut, hysteresis low edge, triangle center, resonator damping and learner step. The two implementations share declarations and parts of the compilation path. The Python oracle reads neither.

* Timer enumeration covers 4 stores × 8 Boolean frames at each of three rates. The default rate also has full enumeration for the graph and tree views. Latch PLUnit covers 2 stores × 4 frames. The generated latch grid also covers every two-frame word. Determinism, closure and full one-step agreement on these finite domains extend by induction to arbitrary words there. This is a finite check with an induction argument, not a mechanically verified compiler proof.
* Bounded traces exercise opposite updates, clear/reset precedence, clipping, frozen and enabled learning, simultaneous old and new readout, hysteresis equality, impulse rotation, spike/reset and delayed feedback. The resonator starts at (0,0), goes to (1,0) on unit drive and (1/2,1/2) on idle with default coefficients. A second drive instead spikes and clears. It is neither a validated physical model nor evidence of historical compatibility. No totality claim for arbitrarily long rational traces.
* Retained refusals include a changed lowering witness, inclusive-cut mutation, duplicate state target, tied priorities, missing fallback, invalid unreachable branch, value and unit mismatches, non-data goal, clock/effect mismatch, algebraic cycle, growth and division by zero. A deliberate 10 ms timeout interrupts a one-second sleeper. No unexpected acceptance timeout occurred.
* During development, the source helper name op/3 conflicted with a reserved SWI predicate. The private install initially lacked an autoload index. The timeout test first expected a bare exception and observed time_limit_exceeded(3600.0) instead. It now recognizes both forms. The first alternate-source declarations reused version labels, so the final export checks the entire catalogue and uses separate versions. No failed run is counted as a pass.

## Representation results

CPU milliseconds for a single ordered run, rounded here. Full measurements are in the receipt. Each threshold cell covers 250 evaluations, each timer cell 128. The public pass validates and lowers even for direct evaluation to keep admission identical. The body pass uses pre-admitted forms and bypasses frame checks, with expected-value comparisons included. Its internal predicate is for measurement only.

| Source | Public direct | Public kernel | Body direct | Body kernel |
|---|---:|---:|---:|---:|
| Threshold tree | 13.155 | 13.830 | 0.906 | 1.015 |
| Threshold rules | 13.001 | 13.594 | 0.873 | 0.901 |
| Threshold graph | 13.445 | 14.324 | 0.819 | 0.903 |
| Timer rules | 13.822 | 14.979 | 0.652 | 0.826 |
| Timer tree | 14.795 | 13.759 | 1.179 | 1.169 |
| Timer graph | 21.504 | 22.280 | 2.159 | 2.096 |

Admission and frame handling dominate these tiny bodies. The gap includes more than translation and cannot isolate compiler cost. The rule timer can skip charge arithmetic on reset or veto. Graph nodes eagerly expose intermediate domains, the reusable count and possible intervention sites at extra cost. Tree bindings make algebra and explicit successor reads compact. The threshold graph has only one operator. The timer graph has seven. The sample has fixed order, no repeated timing distributions and different encodings of the same behavior. It establishes no universal ranking or brevity advantage. Caching validated plans could help, subject to tamper-proof provenance and separate input validation. Deciding how to express conditional graph execution without changing error behavior remains open.

## Hidden-state experiment

Two consecutive charges from empty reach counts 2 and 3, both observed on. Shortest-first search over eight Boolean frames visited nine words in fixture order. All eight one-step interventions failed. Two idle frames (no charge, veto or reset) yielded [true,false] versus [true,true]. An independent exhaustive baseline found exactly this witness among all 72 words of length one or two. The other 71 produced no split. The alphabet and order in experiments.json reproduce the negative set.

| Method | Words | Step evaluations / observations | Inner CPU ns | Distinct witnesses |
|---|---:|---:|---:|---:|
| Generated Python shortest-first | 9 | 20 | 61883 | 1 |
| Independent exhaustive verification | 72 | 272 | 214492 | 1 |

Two setup evaluations are additional. Search stops at first success, enumeration verifies uniqueness. Both recompute prefixes. The methods use different evaluators and favorable ordering for search. These counts do not estimate a general speedup.

## Resource record

One worker. Total recorded launcher wall interval 949221893 ns, summed child user plus system CPU 0.922004 s, maximum individual child peak RSS 24404 KiB. Linux wait4 provides child CPU and peak RSS, including process startup. The launcher interval ends before receipt serialization. The CPU sum excludes the parent. Peak RSS is not simultaneous aggregate RSS. The process address-space ceiling was 268435456 bytes. Largest measured phase output was the generated cases file (see receipt for exact bytes). Per-phase values below include import and I/O costs.

| Phase | CPU seconds | Peak KiB |
|---|---:|---:|
| PLUnit | 0.120779 | 12536 |
| Native direct and kernel | 0.324482 | 24404 |
| Portable execution plus oracle and mutation checks | 0.045221 | 11776 |
| Representation comparison | 0.265724 | 12436 |
| Pilot including exhaustive check | 0.035180 | 11264 |

This receipt measures one clean replay. Short development tests and bundle replay are separate. No long campaign was launched.

## Decision

Prioritize **state discovery** in DCL-002. Exhaustively partition all reachable pairs of timer and latch states by observable histories, then test small two-instance delayed motifs. Freeze a probe alphabet and observation budget. Compare shortest distinguishing words with complete product-state enumeration and a fixed probe order. Report unsplit pairs, shortest lengths, false distinctions, evaluations and verification costs. Run the same probes across matched representations to detect translation-sensitive conclusions. This extends the one independently verified discovery while keeping the state space auditable. Defer adaptive structure until topology changes can be distinguished from hidden state and delayed history. Broader representation comparisons need larger shared subexpressions and independently checked source mappings.
