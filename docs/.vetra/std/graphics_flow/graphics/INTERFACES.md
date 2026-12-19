# graphics module: interfaces and conventions

Facade `../graphics.vtra`, parts `errors`, `core`, `fmath`, `vecmath`, `color`, `curves`, `raster`, `ray`, `anim`, `isosurface`, `mesh`, `dynamics`, `render`, `post` in this folder. Import `$import: $sg::graphics;` (compile with `--root sg=<vetra>/std/graphics_flow`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `gfx_*`.

Functions (core): gfx_line_pixels gfx_spread_three gfx_morton_three gfx_box_overlap gfx_box_area gfx_target_check 

Stubs (answer `ERR_GFX_NOT_IMPLEMENTED`): gfx_vec_normalize quat_slerp mat_inverse color_srgb_to_linear color_to_oklab bezier_eval nurbs_eval raster_triangle raster_sdf marching_squares marching_cubes csg_union bvh_build bvh_intersect whitted_trace pathtrace_render bsdf_eval denoise hwcaps_probe dlss_upscale fsr_upscale frame_generate spring_step skeleton_skin ik_fabrik noise_perlin particles_step xpbd_cloth mesh_load mesh_simplify render_fsm 

Float parts (level six): fmath (series functions), vecmath, color, curves, raster, ray (BVH, BSDF), anim; vectors are slices of 3, quaternions x y z w, matrices row major 16; scratch module buffers are not reentrant.
