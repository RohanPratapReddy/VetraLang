# graphics: status of the document sections

Compiled at language level six (float64); callers build with `--lang 6` (tests/stdlib/graphics_flow/build_unit.sh). Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc, random inputs for the BVH and the rasterizers.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 math, colorimetry | subset | Q16 fixed point; float64 vectors, quaternions (slerp), 4x4 matrices (inverse, look at, perspective), sRGB, Oklab, HSV, tone maps (fmath series: sin, cos, atan, acos, exp, log, pow, cbrt) |
| 3 curves, NURBS | subset | cubic Bezier eval and flatten, NURBS eval by de Boor (degree up to five, up to three dimensions) |
| 4 rasterization | subset | triangle, Bresenham line, SDF circle and box, CSG distance combinators |
| 5 isosurface | subset | marching squares; marching cubes stub |
| 6 BVH, ray tracing | subset | median split BVH over triangles, nearest hit traversal, ray sphere, box and triangle; Morton code and integer boxes; SAH build and refit stubs |
| 7 path tracing, BSDF | subset | Cook Torrance GGX plus Lambert (gfx_bsdf_eval); Whitted tracer, path tracing loop and denoiser stubs |
| 8 hwcaps, upscalers, frame generation | blocked | needs GPU drivers; stubs |
| 8B animation | subset | Q16 easings and 15 float easings, spring step, FABRIK, gradient noise, linear blend skinning; cloth, particles stubs |
| 9 mesh, framebuffer, render FSM | blocked | stubs |
| 11 errors | done | band E11040..E11059 constants |
