# dl_domains_vision_text_audio: status of the document

Rigorous tests still to write: known answer tables against the reference libraries, edge and overflow cases, determinism across runs.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 vision ops | subset | boxes, nms, output sizes, resize nearest and bilinear, roi_align, gray, hsv, normalize (floats.vtra); no models, no other interpolation modes |
| 2 text | subset | id table lookup; tokenizer training and TextVectorization blocked (strings and maps) |
| 2 audio | subset | Hann, DFT power spectrogram, mel filterbank, linear resample; no fast transform, no sinc resample, no MFCC |
| 2 DlTrainer | blocked | closures and state machine directive |
