# media_formats module: interfaces and conventions

Facade `../media_formats.vtra`, parts `errors`, `core`, `stubs` in this folder. Import `$import: $sf::media_formats;` (compile with `--root sf=<vetra>/std/file/src`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `mf_*`.

Functions (core): mf_starts mf_detect mf_dimensions mf_bomb_check mf_pcm_frame_bytes mf_pcm_duration_ms mf_wav_format 

Stubs (answer `ERR_MF_NOT_IMPLEMENTED`): mf_png_decode png_encode jpeg_decode jpeg_encode gif_decode webp_decode bmp_decode tiff_decode image_resize image_convert icc_profile_read exif_read wav_read wav_write flac_decode ogg_demux mp3_decode mp4_demux box_walk id3_read video_decode tag_write 
