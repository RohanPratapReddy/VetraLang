# model_format: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 64 byte header, security model | subset | header write and read with CRC32C, magic table, alignment checks; payload SHA-256 prefix and signing blocked (crypto composition not built) |
| 2 per-format storage (safetensors, GGUF, ONNX, checkpoints and the rest) | subset | float tensor payload packing and `mdl_save` and `mdl_load` with payload crc (tensor.vtra); format specific headers (JSON, protobuf) not built |
| 3 `$std::model` API, serialize state machine | blocked | async, classes, directives; `mdl_save` stub |
| 4 errors | subset | five of the band 8870 .. 8889 members |
