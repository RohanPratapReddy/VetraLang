# quantization_compression: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 namespaces, dtypes, bit packing | subset | int8 and int4 codes, nibble packing, fp8 e4m3 e5m2, fp4, nf4 code books (floats.vtra) |
| 2 core primitives | subset | symmetric row scale in integers; asymmetric, per channel, min max and moving average observers in floats; no histogram or entropy calibration |
| 3 torchao, PT2E | blocked | graph capture |
| 4 bnb, awq, gptq, exl2, gguf, hqq, autoround | blocked | floats, linear algebra |
| 5 peft, optimum, enterprise toolkits | blocked | external toolchains |
