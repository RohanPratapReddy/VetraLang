# packs: work items

Spec: docs/conventions/struct,classes-and-functions.md section 30.7. Interfaces: ../INTERFACES.md (`pk_expand(src)` returns 0 when the unit has no pack function, the length of the expanded text in `pk_final`, or the negated message number mapped by `cv_pack_message` in ../driver/convert.vtra).

- Done: templates (`$var *name`, `$callable *name`, `$var **name`), brace group call arguments, instance naming `<function>__<shape>`, lockstep `for` (and `$for`) with length check, `pack[n]`, `pack.pop($idx:n)`, splat calls with keyword resolution against the callee parameter names, callable elements as function names (direct calls) or callable variables (indirect calls), nested template calls (innermost first, rounds until no call is left), splat of a group inside the group of an inner template call.
- Open: lambdas and closures as callable elements, typed value packs (`$var: T *name`), packs in methods and classes, packs exported to importers, keyword groups passed to a callable variable, `len` and slicing of a pack, line numbers of diagnostics inside instances (the expanded text has its own lines).
- Capacities: 16 templates, 16 parameters per template, 32 elements per pack, 128 instances, 4096 expressions per call, 1 MiB of instance text, 16 rounds.
