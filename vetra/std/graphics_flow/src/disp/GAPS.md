# disp: status of the document sections

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 windowing, monitors | blocked | needs OS windowing, DRM; stubs |
| 3 swapchains, formats, present modes | subset | format size, present checks, frame interval, image count, frame lifecycle; no GPU |
| 4 2D canvas, typography | blocked | needs floats, fonts; stubs |
| 5 input events | blocked | needs async queue; stubs |
| 6 compositor, damage | subset | rectangle intersect, union, damage check; layout engine, hit testing over trees blocked |
| 7 GPU command layer | blocked | needs GPU backends |
| 8 errors | done | band E9510..E9539 constants |
| 9 $stmac lifecycle | subset | disp_frame_next only |
| 10 VRR direct scanout pipeline | blocked | stub |
