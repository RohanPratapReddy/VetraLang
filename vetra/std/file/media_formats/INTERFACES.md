# media_formats module: interfaces and conventions

Facade `../media_formats.vtra`, parts `errors`, `core`, `models`, `stubs` in this folder. Import `$import: $sf::media_formats;` (compile with `--root sf=<vetra>/std/file`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `mf_*`.

Functions (core): mf_starts mf_detect mf_dimensions mf_bomb_check mf_pcm_frame_bytes mf_pcm_duration_ms mf_wav_format 

Models (part `models`, `$lang: 9`; generics, closures, float64 and enums in use): wav read and write, box walk, id3, ogg page, exif header, resize, luma conversion. Names of the document that took real signatures are no longer stubs.

Stubs (answer the not-implemented code, need OS, network, hardware or an engine): mf_png_decode mf_png_encode mf_jpeg_decode mf_jpeg_encode mf_gif_decode mf_webp_decode mf_bmp_decode mf_tiff_decode mf_icc_profile_read mf_flac_decode mf_video_decode mf_tag_write 

Value container (part `media_formats_container`): mf_image_to_container mf_image_from_container mf_pixels_to_container mf_pixels_from_container mf_pcm_to_container mf_pcm_from_container
