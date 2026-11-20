# disp: status of the document sections

Compiled at language level six (float64); callers build with `--lang 6`. Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 windowing, monitors | blocked | needs OS windowing, DRM; stubs |
| 3 swapchains, formats, present modes | subset | format size, present checks, frame interval, image count, frame lifecycle; no GPU |
| 4 2D canvas, typography | subset | affine matrices, polygon fill (nonzero and even odd), line stroke coverage, cubic flattening (canvas.vtra); text and images need fonts and codecs (stubs) |
| 5 input events | blocked | needs async queue; stubs |
| 6 compositor, damage | subset | rectangle intersect, union, damage check, one axis flex layout, hit testing over rectangles; tree layout engine blocked |
| 7 GPU command layer | blocked | needs GPU backends |
| 8 errors | done | band E9510..E9539 constants |
| 9 $stmac lifecycle | subset | disp_frame_next only |
| 10 VRR direct scanout pipeline | blocked | stub |
