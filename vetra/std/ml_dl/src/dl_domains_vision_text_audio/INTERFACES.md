# dl_domains_vision_text_audio module: interfaces and conventions

Facade `../dl_domains_vision_text_audio.vtra`, part `core`. Import `$import: $sm::dl_domains_vision_text_audio;` (compile with `--root sm=<vetra>/std/ml_dl/src`). Status is an `int64` (0 success, else the band number 6240..6269). Reals are fixed point with 16 fraction bits (Q16) where the doc offers an integer form; floating point forms are stubs answering the not-implemented status.

vis_box_area, vis_iou_q16, vis_out_size, vis_nms_keep, vis_vocab_lookup, vis_resize (stub).
