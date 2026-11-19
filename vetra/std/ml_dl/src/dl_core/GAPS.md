# dl_core: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 0 foundations | subset | shape, stride, dtype model, float ops and casts (floatops) |
| 1 package manifest | blocked | `$pkg` directive |
| 2 nine parametric containers | subset | exclusivity check only; containers blocked (directives) |
| 3 nn.Module, Variable, GradientTape, Model | blocked | classes, closures, floats; `dlc_backward` stub |
| 3 training state machine and step pipeline | blocked | state machine and pipeline directives |

Float part built (floatops.vtra, level six): float32 and float64 tensor ops, broadcast, reductions, f16 bf16 fp8 casts, series trig. Still blocked: autograd (`dlc_backward`, needs the Variable and tape classes), containers and state machines. Rigorous tests to add: casts against a reference table over all codes, special values (inf, nan, subnormals), broadcast of rank over three.

Autograd part (autograd.vtra, level six): forward mode dual number ops, central difference gradcheck, eval mode flag (doc sections 2.1, 3.2, 3.3). Still blocked: reverse mode tape, `torch.func` transforms, `$fw` `$eval` directives. Rigorous tests to add: dual ops against finite differences over a sweep.
