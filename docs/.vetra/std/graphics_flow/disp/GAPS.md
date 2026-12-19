# disp: status of the document sections

Compiled at language level six (float64); callers build with `--lang 6`. Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 windowing, monitors | subset | `session.vtra`: windows are in process surfaces (create, close, title, cursor shape, resize with event, show, raise, focus events); monitors, connector status, modes and EDID size are read from /sys/class/drm. No X11, Wayland or DRM master: nothing appears on a real screen |
| 3 swapchains, formats, present modes | subset | `software.vtra`: images (RGBA, BGRA), swapchains (image counts per mode, acquire, present into a window surface, resize), HDR10 metadata checks; Rgb10A2 and Rgba16Float chains exist as storage but cannot be drawn into |
| 4 2D canvas, typography | subset | affine matrices, polygon fill, strokes, cubic flattening (canvas.vtra); clip stack, nearest neighbour image blit with alpha, and TrueType text (first face, cmap, glyf outlines with composites, anti aliased, advance widths) in software.vtra. No kerning or shaping, no CFF fonts, no gradients, no bilinear sampling |
| 5 input events | subset | queue of 1024 events, post, poll; `disp_event_wait` answers ERR_DISP_NO_DISPLAY on an empty queue since no other producer can exist. Real device input is not read |
| 6 compositor, damage | subset | rectangle algebra, flex layout, hit testing, and `disp_compositor_commit`: stacks the visible windows over a black screen image inside a damage rectangle. Clipboard (one entry, in the session), IME pre-edit and commit, drag and drop between windows are in the session only, not shared with other programs. Tree layout engine not built |
| 7 GPU command layer | subset | a CPU device: images, clear, fill and blit commands, fences, readback. No GPU backend (Vulkan, Metal, D3D) |
| 8 errors | done | band E9510..E9539 constants |
| 9 $stmac lifecycle | subset | disp_frame_next only |
| 10 VRR direct scanout pipeline | subset | `disp_vrr_pacer_run`: present instants with the fastest refresh as floor and repeat counts for low framerate compensation; no scanout |
