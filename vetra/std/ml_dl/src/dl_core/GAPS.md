# dl_core: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 0 foundations | subset | shape, stride, dtype model |
| 1 package manifest | blocked | `$pkg` directive |
| 2 nine parametric containers | subset | exclusivity check only; containers blocked (directives) |
| 3 nn.Module, Variable, GradientTape, Model | blocked | classes, closures, floats; `dlc_backward` stub |
| 3 training state machine and step pipeline | blocked | state machine and pipeline directives |
