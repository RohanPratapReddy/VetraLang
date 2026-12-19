# graphics: status of the document sections

Compiled at language level six (float64); callers build with `--lang 6` (tests/stdlib/graphics_flow/build_unit.sh). Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc, random inputs for the BVH and the rasterizers.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 math, colorimetry | subset | Q16 fixed point; float64 vectors, quaternions (slerp), 4x4 matrices (inverse, look at, perspective), sRGB, Oklab, HSV, tone maps (fmath series: sin, cos, atan, acos, exp, log, pow, cbrt) |
| 3 curves, NURBS | subset | cubic Bezier eval and flatten, NURBS eval by de Boor (degree up to five, up to three dimensions) |
| 4 rasterization | subset | triangle, Bresenham line, SDF circle and box, CSG distance combinators |
| 5 isosurface | subset | marching squares; marching cubes (`isosurface`, generated face rule table, closed and oriented); dual contouring, SDF fields not built |
| 6 BVH, ray tracing | subset | median split BVH over triangles, nearest hit traversal, ray sphere, box and triangle; Morton code and integer boxes; SAH build and refit stubs |
| 7 path tracing, BSDF | subset | Cook Torrance GGX plus Lambert (gfx_bsdf_eval); `render`: Whitted tracer, path tracer with next event estimation and MIS, edge avoiding a trous denoiser |
| 8 hwcaps, upscalers, frame generation | subset | `post`: adapter identification from sysfs, Lanczos upscaling, CAS sharpening, block matching frame interpolation. Not built: DLSS, FSR (EASU/RCAS), optical flow engines, capability flags (need vendor libraries), learned frame generation |
| 8B animation | subset | Q16 easings and 15 float easings, spring step, FABRIK, gradient noise, linear blend skinning; particles and XPBD cloth (`dynamics`) |
| 9 mesh, framebuffer, render FSM | subset | `mesh`: OBJ, STL, PLY load, quadric edge collapse; `render`: frame state machine step. Not built: subdivision, Delaunay, tangent generation, glTF, framebuffer and tone mapping classes |
| 11 errors | done | band E11040..E11059 constants |

## What the new parts are and are not (isosurface, mesh, dynamics, render, post)

Tests: `tests/vdk/vlib_run/gfx_isosurface_test.vtra`, `gfx_mesh_test.vtra`, `gfx_dynamics_test.vtra`, `gfx_render_test.vtra`, `gfx_post_test.vtra`.

- Marching cubes: the table is generated for this module by a face rule, not the Lorensen and Cline table; the surface is closed and consistently oriented, ambiguous cases are resolved by the face rule (inside corners kept apart), not by the asymptotic decider; at most 5 triangles per cube. Output triangles are not welded.
- Meshes: decimal numbers are within a few units of the last digit, not correctly rounded; STL vertices are welded by exact equality; PLY: x y z vertex properties and face lists only. Simplification scans all triangles per collapse (quadratic), limit 200000 triangles; no attribute (normal, uv) handling.
- Particles and cloth: semi implicit Euler; XPBD distance constraints, floor plane and one sphere collider; no self collision, no cloth against meshes, no bending model other than extra distance constraints.
- Whitted: one point light, no area lights, no texture, flat normals, hard shadows. Path tracer: triangles only, flat normals, transparency not traced, no media, no textures, no environment map, no ReSTIR, no spectral rendering; generator is xorshift32 (not a low discrepancy sequence). Single threaded.
- Denoiser: a trous with colour, albedo and normal guides; no temporal accumulation, no variance guidance.
- Frame state machine: one `gfx_render_fsm_step` function over the document's table of transitions, not the `$stmac` construct.
- Not built from section 8: DLSS, FSR 1 and 2 (EASU, RCAS, temporal upscaling), optical flow engine access, Reflex and Anti-Lag, VRR pacing, GPU capability flags; `gfx_hwcaps_probe` reads vendor and device ids and driver presence from /sys on Linux only. The CAS formula is written from the published algorithm and is not compared bit for bit with the vendor shader.
- Checked against closed forms where they exist (pixel values of the Whitted scenes, volume of the marching cubes sphere, agreement of two path tracing estimators, drag law, rest lengths), not against another renderer.
