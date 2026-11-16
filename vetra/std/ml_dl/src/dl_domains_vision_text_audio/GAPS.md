# dl_domains_vision_text_audio: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 vision ops | subset | box area, IoU, greedy NMS, conv and pool output size in integers; roi_align, interpolation, color transforms, models blocked (float gate), `vis_resize` stub |
| 2 text | subset | id table lookup; tokenizer training and TextVectorization blocked (strings and maps) |
| 2 audio | blocked | STFT, mel, resample need floats |
| 2 DlTrainer | blocked | closures and state machine directive |
