# dl_layers_functional: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 0 parameter model, errors | subset | band constants; `$param` containers blocked |
| 1 linear, conv, pool, norm layers | subset | parameter counts and output sizes; forward passes blocked (tensor type, generics not wired) |
| 2 recurrent, attention, embeddings, dropout | subset | deterministic dropout keep bit; the rest blocked (float gate) |
| 3 activations, losses, init, regularizers | subset | float64 exp, log, sigmoid, tanh, relu, leaky relu, softplus, softmax, mse, mae, bce, cross entropy (scalar and slice forms); init, regularizers, float32 and tensor forms blocked |
