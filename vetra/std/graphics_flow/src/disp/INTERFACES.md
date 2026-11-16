# disp module: interfaces and conventions

Facade `../disp.vtra`, parts `errors`, `core`, `stubs` in this folder. Import `$import: $sg::disp;` (compile with `--root sg=<vetra>/std/graphics_flow/src`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `disp_*`.

Functions (core): disp_bytes_per_pixel disp_format_check disp_present_check disp_mode_may_tear disp_frame_interval_ns disp_image_count disp_rect_valid disp_rect_contains disp_rect_intersect disp_rect_union disp_damage_check disp_frame_next 

Stubs (answer `ERR_DISP_NOT_IMPLEMENTED`): disp_window_create window_close window_set_title window_set_cursor monitor_list monitor_modes clipboard_get clipboard_set ime_enable dnd_begin swapchain_create swapchain_acquire swapchain_present swapchain_resize hdr_metadata_set canvas_begin canvas_fill_path canvas_stroke_path canvas_draw_text canvas_draw_image canvas_end event_poll event_wait compositor_commit layout_solve hit_test gpu_submit gpu_readback vrr_pacer_run 

canvas part (level six): affine matrices of 6 entries, polygon fill, line stroke, cubic flatten, flex layout, hit test; coverage buffers are uint8 row major.
