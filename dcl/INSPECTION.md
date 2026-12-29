# DCL-001 preflight

Fresh clones, clean main branches before development. GitHub open issue/PR search for the owner returned no matches in these three repositories. The only unmerged remote branch in each clone was research/compositional-information-geometry-20261222, a proposal in docs/research. Revisions below are inspected inputs, not test results.

| Repository | main | proposal |
|---|---|---|
| trogramming_prolog_modules | 5ee690a7fcf3d74b9d3f443bcd9e3f20655448e0 | e1aac9fee0f57f93f1ffbfa758633ba05bdba724 |
| swipl_graphs_networks | 41fa3e43ce7d2066f97a00fcd4c3eaa662535527 | 482c81c47da37d28397270866f516d87f88549fc |
| swi-evidence-probes | 3d6866d485d14465159e47a1962aa05e98928c7e | b3497b8d3326d04a22dd6a2982905ca6d148916c |

The numbers module offers unbounded whole-number generation. DCL needs bounded exact values with explicit domains. The graph API models vertices and attributed edges but does not specify tick scheduling, port compatibility or feedback buffers. The probe API separates measured from missing observations and its precise extension supports ratios. Preserve these distinctions without loading the consumer modules or opening spent fixtures.

All three proposals concern composition across interfaces. Their respective scopes cover encoding and reconstruction, incidence and gluing, and bounded probes. Preserve source boundaries for future investigations. No geometry reconstruction, probe exposure, dependency changes or NSR work here.

Debian 13 preflight found Python 3.12.14 and no installed swipl executable or SWI-Prolog package.
