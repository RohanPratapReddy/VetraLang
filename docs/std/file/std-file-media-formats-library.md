# IMAGE, AUDIO & VIDEO MEDIA CONTAINER FILES LIBRARY ($std:$file:media)

- **NOTE**: This specification defines the complete **Raster Image, Audio & Video Media Container File Handling Standard Library** (`$std:$file:media`, `$default` scope), covering `.png`, `.jpg`/`.jpeg`, `.webp`, `.avif`, `.gif`, `.bmp`, `.tiff` images (pixel buffers, animated frames, EXIF/XMP/IPTC/ICC metadata & privacy-safe GPS stripping), `.wav`, `.flac`, `.mp3` (ID3v2) audio streams, and `.mp4`/`.mkv` ISO-BMFF/Matroska container demuxing/remuxing without buffering multi-gigabyte video files into RAM, serving directly as the export codec backend for [`$std::graphics`](../graphics-flow/std-graphics-library.md) (`FrameBufferHdr` renders and animation clips) and pairing with [`$std::transforms`](../math/std-transforms-library.md) (`DCT`, `MDCT`, `DWT` codec primitives) and [`$std::signals`](../math/std-signals-library.md) (`IIR`/`FIR` audio filters, resampling & Welch spectrum analysis).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats Covered | Python `Pillow` / `wave` / `soundfile` / `imageio` / `mutagen` Parity |
| :--- | :--- | :--- |
| **`$std:$file:media::image`** | `.png`, `.jpg`, `.webp`, `.avif`, `.gif`, `.bmp`, `.tiff` | `Pillow` (`PIL.Image`, `ImageDraw`, `ImageFilter`, `ImageEnhance`, `ImageOps`, `ImageChops`, `ImageSequence`, `Resampling`, animated frames) |
| **`$std:$file:media::meta`** | EXIF, XMP, IPTC, ICC color profiles, ID3v2/Vorbis/MP4 tags | `PIL.ExifTags` + `mutagen` tag editor + `ExifPrivacyScrubber` |
| **`$std:$file:media::audio`** | `.wav` (RIFF PCM/IEEE float), `.flac`, `.mp3`, `.ogg` | Python stdlib `wave` (`WaveReader`/`Wave_read`, `WaveWriter`/`Wave_write`) + `soundfile` PCM frame streaming |
| **`$std:$file:media::video`** | `.mp4` (ISO-BMFF), `.mkv` chunked streaming demux/remux | `imageio` / `PyAV` packet demux/remux without buffering full files into RAM |

---

# 2. `Pillow`, `wave`, `soundfile`, `mutagen` & CONTAINER DEMUXING (`$std:$file:media`)

```vetra
$enum: PixelFormat    : uint8 { Gray8 = 0, Rgb8 = 1, Rgba8 = 2, RgbaF16 = 3, Cmyk8 = 4, PaletteP = 5 }
$enum: ImageFormat    : uint8 { Png = 0, Jpeg = 1, WebP = 2, Avif = 3, Gif = 4, Bmp = 5, Tiff = 6 }
$enum: ResamplingKind : uint8 { Nearest = 0, Box = 1, Bilinear = 2, Hamming = 3, Bicubic = 4, Lanczos = 5 }
$enum: TransposeKind  : uint8 { FlipLeftRight = 0, FlipTopBottom = 1, Rotate90 = 2, Rotate180 = 3, Rotate270 = 4, Transpose = 5 }
$enum: ImageFilterKind: uint8 { Blur = 0, Contour = 1, Detail = 2, EdgeEnhance = 3, Emboss = 4, FindEdges = 5, Sharpen = 6, Smooth = 7, GaussianBlur = 8, UnsharpMask = 9 }

$struct: ImageHeaderProbe {
    $field: ImageFormat format;
    $field: uint32 width_px;
    $field: uint32 height_px;
    $field: uint32 frame_count;
    $field: bool has_alpha;
    $field: bool has_exif_gps;
}

$struct: MediaTagSet {                         # mutagen unified ID3v2 / VorbisComment / MP4 metadata tags
    $field: Option[String] title;
    $field: Option[String] artist;
    $field: Option[String] album;
    $field: Option[String] track_number;
    $field: Map[String, String] raw_frames;
}

$cls: ($name <- "ImageBuffer") {               # Pillow PIL.Image parity + guarded decode
    $attr: width: uint32;
    $attr: height: uint32;
    $attr: fmt: PixelFormat;
    $attr: is_animated: bool;
    $attr: n_frames: uint32;

    $static $method: "new"(PixelFormat mode, (uint32, uint32) size, Arr[uint8:4] fill_color) -> ImageBuffer;
    $static $method: "probe_header_only"(str path) -> Result[ImageHeaderProbe, FileFormatError];  # O(1) header check blocks 100MP decompression bombs
    $static $method: "decode_file"(str path, PixelFormat target_fmt, uint64 max_pixels) -> Result[ImageBuffer, FileFormatError];
    $static $method: "frombytes"(PixelFormat mode, (uint32, uint32) size, const &[uint8] data) -> Result[ImageBuffer, FileFormatError];
    $method: "tobytes"() -> &[uint8];
    $method: "convert"(PixelFormat target_mode) -> ImageBuffer;
    $method: "resize"((uint32, uint32) size, ResamplingKind resample) -> ImageBuffer;
    $method: "crop"((uint32, uint32, uint32, uint32) box_xy) -> Result[ImageBuffer, OutOfRange];
    $method: "rotate"(float64 angle_deg, bool expand) -> ImageBuffer;
    $method: "transpose"(TransposeKind method) -> ImageBuffer;
    $method: "thumbnail"((uint32, uint32) max_size, ResamplingKind resample) -> void;
    $method: "filter"(ImageFilterKind kind, float32 radius) -> ImageBuffer;
    $method: "paste"(const &ImageBuffer src, (int32, int32) xy, Option[&ImageBuffer] mask) -> void;
    $method: "split"() -> Vec[ImageBuffer];
    $static $method: "merge"(PixelFormat mode, const &[ImageBuffer] bands) -> Result[ImageBuffer, FileFormatError];
    $method: "getexif"() -> Map[String, String];
    $method: "seek_frame"(uint32 frame_idx) -> Result[void, OutOfRange];
    $method: "encode_file"(str out_path, ImageFormat fmt, uint8 quality_1_to_100, bool strip_exif_pii) -> Result[void, SystemError];
}

$cls: ($name <- "ImageDraw") {                 # Pillow PIL.ImageDraw vector overlay
    $static $method: "draw_on"(mut &ImageBuffer img) -> ImageDraw;
    $method: "line"((int32, int32) p0, (int32, int32) p1, Arr[uint8:4] rgba, uint16 width_px) -> void;
    $method: "rectangle"((int32, int32, int32, int32) bbox, Option[Arr[uint8:4]] fill, Option[Arr[uint8:4]] outline) -> void;
    $method: "ellipse"((int32, int32, int32, int32) bbox, Option[Arr[uint8:4]] fill, Option[Arr[uint8:4]] outline) -> void;
    $method: "text"((int32, int32) xy, str text, Arr[uint8:4] rgba, float32 font_px) -> void;
}

$struct: WaveParams {
    $field: uint16 nchannels; $field: uint16 sampwidth;
    $field: uint32 framerate; $field: uint64 nframes;
    $field: String comptype;  $field: String compname;
}

$cls: ($name <- "WaveFileCodec") {             # Python stdlib wave.Wave_read & wave.Wave_write parity
    $static $method: "open_read"(str path) -> Result[WaveFileCodec, FileFormatError];
    $static $method: "open_write"(str path, WaveParams params) -> Result[WaveFileCodec, SystemError];
    $method: "getparams"() -> WaveParams;
    $method: "readframes"(usize nframes) -> Result[Vec[uint8], IoFailure];
    $method: "writeframes"(const &[uint8] data) -> Result[void, IoFailure];
    $method: "close"() -> void;
}

$cls: ($name <- "AudioStreamReader") {
    $attr: sample_rate_hz: uint32;
    $attr: channels: uint16;
    $static $method: "open"(str path) -> Result[AudioStreamReader, FileFormatError];
    $method: "read_tags"() -> MediaTagSet;
    $method: "read_pcm_f32"(mut &[float32] interleaved_out) -> Result[usize, IoFailure];
}

$cls: ($name <- "MediaContainerReader") {
    $static $method: "open_mp4_or_mkv"(str path) -> Result[MediaContainerReader, FileFormatError];
    $method: "video_track_count"() -> uint32;
    $method: "audio_track_count"() -> uint32;
    $method: "next_encoded_packet"() -> Result[Option[MediaPacket], FileFormatError];
}
```

---

# 3. FORMAL STATE MACHINE: STREAMING MEDIA CONTAINER DEMUXER (`media_container_demux_fsm`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

```vetra
$struct: $state_med_magic_probed   { $id: 0; $name: "MED_MAGIC_HEADER_PROBED"; }
$struct: $state_med_moov_indexed   { $id: 1; $name: "MED_ATOM_MOOV_INDEXED"; $track_cnt: uint32; }
$struct: $state_med_bomb_aborted   { $id: 2; $name: "MED_DECODE_BOMB_REJECTED"; }
$struct: $state_med_pkt_streaming  { $id: 3; $name: "MED_PACKET_STREAM_ACTIVE"; $pts_us: uint64; }
$struct: $state_med_eos_closed     { $id: 4; $name: "MED_EOS_STREAM_CLOSED"; }

$stmac: ($name <- "media_container_demux_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_med_magic_probed;

    $transition: ($from <- &$state_med_magic_probed, $to <- &$state_med_bomb_aborted, $guard <- (pixel_count_exceeds_limit == true)) {
        $current_state <- &$state_med_bomb_aborted;
    }
    $transition: ($from <- &$state_med_magic_probed, $to <- &$state_med_moov_indexed, $guard <- (container_index_ok == true)) {
        $current_state <- &$state_med_moov_indexed;
    }
    $transition: ($from <- &$state_med_moov_indexed, $to <- &$state_med_pkt_streaming, $guard <- (demux_started == true)) {
        $current_state <- &$state_med_pkt_streaming;
    }
    $transition: ($from <- &$state_med_pkt_streaming, $to <- &$state_med_eos_closed, $guard <- (end_of_stream == true)) {
        $current_state <- &$state_med_eos_closed;
    }
}
```

---

# 4. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $enum:   { PixelFormat, ImageFormat, ResamplingKind, TransposeKind, ImageFilterKind },
    $struct: { ImageHeaderProbe, MediaTagSet, WaveParams, $state_med_magic_probed, $state_med_moov_indexed, $state_med_bomb_aborted, $state_med_pkt_streaming, $state_med_eos_closed },
    $obj:    { ImageBuffer, ImageDraw, WaveFileCodec, AudioStreamReader, MediaContainerReader, ExifPrivacyScrubber },
    $stmac:  { media_container_demux_fsm }
}
```

---

# 5. EXIF / ICC COLOR PROFILE SCRUBBER, SIMD YUV-TO-RGB PIPELINE & WORKED EXAMPLE

```vetra
$struct: $state_med_exif_privacy_scrubbed {
    $id: 5;
    $name: "MED_EXIF_GPS_METADATA_SCRUBBED";
    $icc_preserved: bool;
}

$cls: ($name <- "ExifPrivacyScrubber") {
    $static $method: "strip_gps_and_serial_metadata"(str img_path, str out_path, bool keep_icc_color_profile) -> Result[void, SystemError];
}

$@Hod: "vmem_tier"($tier1_vram)
$fn: "decode_image_guarded_pipeline"(str img_path) -> Result[ImageBuffer, FileFormatError] {
    $var: MediaDecodeLimits limits <- MediaDecodeLimits {
        max_width_px: 16384u32,
        max_height_px: 16384u32,
        max_Allocation_bytes: 536870912u,
        max_animation_frames: 1000u32
    };
    $pl: (serial, SIME) {
        $stage: "header_dimension_and_bomb_fuse_check" {
            # Verify width * height * bpp <= max_Allocation_bytes before pixel buffer allocation
        }
        $stage: "simd_entropy_decode_and_colorspace_convert" {
            # Decode scanlines and convert YCbCr -> linear RGB / RGBA8 via AVX-512
        }
    }
    $ret ImageFile::decode_guarded(img_path, limits);
}

$fn: "entry_media_formats_worked_example"() -> i32 {
    $var: (uint32 w, uint32 h, ImageFormat fmt) <- ImageFile::probe_dimensions("assets/banner.webp").unwrap();
    $var: AudioBuffer wav <- AudioFile::read_audio("assets/chime.wav").unwrap();
    $ret 0;
}
```

---

# 6. SUPPLEMENTAL REFERENCE: ERROR TAXONOMY, OWNERSHIP, SECURITY EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::$file::media`)

## 1. Error Taxonomy (`MediaError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `MediaError` -> `@error_band("E8800..E8819")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E8800..E8819")
$enum: MediaError : u16 {
    InvalidMagic        = 8800,   # Unrecognized image/audio/container header signature
    DecodeBombBlocked   = 8801,   # width * height * bpp > max_Allocation_bytes or frames > max_animation_frames
    CorruptStream       = 8802,   # Truncated PNG IDAT, bad JPEG Huffman marker, or corrupt MP4 moov atom
    UnsupportedCodec    = 8803,   # Unsupported pixel format, bit depth, or audio/video codec
    OutOfBoundsRegion   = 8804    # Crop/blit rectangle outside image dimensions
}
```

## 2. Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Memory Tier | Thread-Safety | Complexity | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `ImageBuffer` | Owns pixel plane in `$vmem.$tier2_dram` or `$tier1_vram` | `&self` read; `&mut self` draw/filter | Decode O(W·H); resize Lanczos O(W·H·k²) | Enforces `MediaDecodeLimits` before allocating pixel buffer |
| `WaveFileCodec` / `AudioStreamReader` | Owns PCM ring buffer & OS file handle | `&mut self` | O(samples) | Streaming PCM avoids loading multi-GB WAVs |
| `MediaContainerReader` | Owns demuxer state + moov/cues index | `&mut self` | Seek O(log keyframes); demux O(packets) | Supports MP4/MKV/WebM/OGG |

## 3. Security & Edge-Case Rules

| Case | Required Behavior |
| :--- | :--- |
| Image decompression bomb (e.g. 65535×65535 1-bit PNG) | `decode_guarded` checks `width * height * bpp <= max_Allocation_bytes` from header **before** allocating pixel buffer |
| Animated GIF/WebP/APNG with 100k frames | Capped at `max_animation_frames` (default 1000) |
| EXIF orientation tag & GPS privacy | `ExifPrivacyScrubber` strips GPS/serial/camera IFDs while optionally preserving ICC color profile |
| Zero-width or zero-height image | Rejected with `InvalidMagic` / `CorruptStream` |

## 4. Cross-Language Equivalence Map

| Concept | Vetra (`$std::$file::media`) | C (`libpng` / `libjpeg` / `FFmpeg`) | C++ (`OpenCV` / `stb_image`) | Python (`Pillow` / `wave` / `PyAV`) | Rust (`image` / `hound` / `symphonia`) | Java (`ImageIO` / `JavaCV`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Image I/O & draw | `ImageBuffer`, `ImageDraw` | `libpng`, `libjpeg-turbo` | `cv::Mat`, `stbi_load` | `PIL.Image`, `PIL.ImageDraw` | `image::DynamicImage` | `BufferedImage`, `ImageIO` |
| WAV / PCM audio | `WaveFileCodec` | `libsndfile` | `dr_wav` | `wave` | `hound::WavReader` | `AudioSystem` |
| Container demux | `MediaContainerReader` | `libavformat` | `FFmpeg` | `av.open` | `symphonia` | `FFmpegFrameGrabber` |

## 5. Test & Benchmark Guidance

```vetra
$test: "image_bomb_limit_rejected_before_alloc" {
    $var: MediaDecodeLimits tiny <- MediaDecodeLimits {
        max_width_px: 100u32, max_height_px: 100u32,
        max_Allocation_bytes: 40000u, max_animation_frames: 10u32
    };
    assert_true(ImageFile::decode_guarded("testdata/huge_4k.png", tiny).is_err());
}

$bench: "simd_rgba_resize_1080p_to_720p" {
    $var: ImageBuffer img <- ImageBuffer::new(1920u32, 1080u32, PixelFormat::Rgba8);
    $var: ImageBuffer _ <- img.resize(1280u32, 720u32, ResamplingKind::Lanczos);
}
```
