# graphics: status of the document sections

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 math, colorimetry | subset | Q16 fixed point lerp and mul, luma weights; float vectors, quaternions, color spaces blocked (floats) |
| 3 curves, NURBS | subset | cubic Bezier of one coordinate in Q16; NURBS blocked |
| 4 rasterization | subset | Bresenham pixel count, target size check; rasterizers blocked |
| 5 isosurface | blocked | stub |
| 6 BVH, ray tracing | subset | Morton code, integer boxes; build and traversal blocked |
| 7 path tracing, BSDF | blocked | floats; stubs |
| 8 hwcaps, upscalers, frame generation | blocked | needs GPU drivers; stubs |
| 8B animation | subset | seven easings in Q16; springs, skinning, IK, noise blocked |
| 9 mesh, framebuffer, render FSM | blocked | stubs |
| 11 errors | done | band E11040..E11059 constants |
