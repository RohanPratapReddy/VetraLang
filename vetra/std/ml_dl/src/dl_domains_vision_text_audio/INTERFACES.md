# dl_domains_vision_text_audio module: interfaces and conventions

Facade `../dl_domains_vision_text_audio.vtra`, parts `core` and `floats`. Import `$import: $sm::dl_domains_vision_text_audio;` (compile with `--root sm=<vetra>/std/ml_dl/src`). Status is an `int64` (0 success, else the band number 6240..6269). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

vis_box_area, vis_iou_q16, vis_out_size, vis_nms_keep, vis_vocab_lookup, vis_resize replaced by real functions (level six, float64).

Float part `floats` (language level 6): resize nearest and bilinear, roi_align, color (gray, hsv, normalize, adjust), Hann window, DFT power spectrogram, mel filterbank, linear resample (imports dl_core and dl_layers_functional).
