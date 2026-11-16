# quantization_compression: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 namespaces, dtypes, bit packing | subset | int8 and int4 codes, nibble packing; fp8, nf4, fp4 code books blocked (float gate) |
| 2 core primitives | subset | symmetric per row scale, quantize, dequantize in integers; asymmetric, per channel, calibration observers blocked (floats), `qnt_nf4_quantize` stub |
| 3 torchao, PT2E | blocked | graph capture |
| 4 bnb, awq, gptq, exl2, gguf, hqq, autoround | blocked | floats, linear algebra |
| 5 peft, optimum, enterprise toolkits | blocked | external toolchains |
