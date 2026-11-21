# IMAGE, AUDIO & VIDEO MEDIA CONTAINER FILES LIBRARY ($std:$file:media)

- **NOTE**: This specification defines the complete **Raster Image, Audio & Video Media Container File Handling Standard Library** (`$std:$file:media`, `$default` scope), covering `.png` (+APNG), `.jpg`/`.jpeg`, `.webp`, `.avif`/`.heic` containers, `.jxl`, `.gif`, `.bmp`, `.ico`, `.qoi`, `.pnm`, `.tiff` images (pixel buffers, colour management, transforms, drawing, metadata), `.wav`/`.aiff`/`.flac`/`.mp3`/`.ogg`/`.opus`/`.m4a` audio (PCM streaming, tags, resampling), and `.mp4`/`.mov` (ISO-BMFF), `.mkv`/`.webm` (EBML), `.ts` (MPEG-TS) video **containers** (chunked streaming demux/remux). It provides parity with Python `Pillow`, `wave`, `soundfile`, `imageio`, `mutagen`, `PyAV` (container layer), Rust `image`/`hound`/`symphonia`/`lofty`/`mp4`, Java `ImageIO`/`javax.sound.sampled`, C `libpng`/`libjpeg-turbo`/`libwebp`/`libavif`/`libsndfile`/`libavformat`, and C++ `OpenCV imgcodecs`/`stb_image`.
- **NOTE (execution model)**: Vetra is Hyper-Async. Pure in-memory pixel/sample transforms (`resize`, `convert`, `filter`, `mix`, `resample`) and header probing of an already-loaded buffer are `COMPUTE` (never block, no gate); frames that are large enough (> 4 MiB of pixels, > 1 s of audio) additionally offer `*_async` forms that fan out over `$routine` workers or SIMD/GPU lanes (`$tier1_vram`) and return `$handle[T]`. **Every operation that touches a file, socket or any stream** (`decode_file`, `encode_file`, `open_*`, `read_*`, `next_packet`, `seek`) is `ASYNC`: it returns `$handle[Result[T, MediaError]]` and completes via `$intr`/`$intr_cycle`; there are **no SYNC-GATEs** in this library. Each API group states its class in the tables below.
- **NOTE (memory tiers)**: decoded pixel planes default to `$tier2_dram`; GPU-resident planes (`ImageBuffer.place(Tier1Vram)`) use `$tier1_vram`; very large mosaics or audio spooled to disk use `$tier5_storage` mapped through the async file path; compressed caches may live on `$tier4_zram`; `$tier0_cache` holds small convolution kernels and Huffman/LZW tables. Every allocation is checked against `MediaDecodeLimits` **before** it is made.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

## Table of contents

1. Architecture & sub-namespace layout
2. `Pillow`, `wave`, `soundfile`, `mutagen` & container demuxing API
3. Streaming media demux state machine
4. Export declarations
5. Format reference tables (PNG, JPEG, WebP, GIF, BMP, TIFF, AVIF/HEIF, JPEG XL, WAV, FLAC, MP3, Ogg, MP4, Matroska, MPEG-TS, EXIF, ICC, tags)
6. Image operations catalogue (Pillow `ImageOps`/`ImageChops`/`ImageEnhance`/`ImageFilter`/`ImageStat`/`ImageCms`/`ImageSequence`)
7. Audio operations (PCM conversion, resampling, mixing, dither)
8. EXIF/ICC scrubber, guarded decode pipeline & worked examples
9. Error taxonomy, ownership, security edge cases, cross-language map, tests & benchmarks

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats Covered | Python `Pillow` / `wave` / `soundfile` / `imageio` / `mutagen` Parity |
| :--- | :--- | :--- |
| **`$std:$file:media::image`** | `.png`/APNG, `.jpg`, `.webp`, `.avif`, `.gif`, `.bmp`, `.ico`, `.qoi`, `.pnm` (PBM/PGM/PPM/PAM), `.tiff` (incl. BigTIFF), `.jxl` | `Pillow` (`PIL.Image`, `ImageDraw`, `ImageFilter`, `ImageEnhance`, `ImageOps`, `ImageChops`, `ImageSequence`, `ImageStat`, `ImageCms`, `ImageColor`, `Resampling`, animated frames) |
| **`$std:$file:media::meta`** | EXIF, XMP, IPTC-IIM, ICC colour profiles, ID3v1/v2, Vorbis comments, MP4 `ilst`, APEv2, FLAC picture blocks | `PIL.ExifTags` + `mutagen` tag editor + `ExifPrivacyScrubber` |
| **`$std:$file:media::audio`** | `.wav` (RIFF/RF64, PCM/IEEE float/A-law/µ-law/extensible), `.aiff`, `.flac`, `.mp3`, `.ogg` (Vorbis/Opus), `.m4a` | Python stdlib `wave` (`WaveReader`/`Wave_read`, `WaveWriter`/`Wave_write`) + `soundfile` PCM frame streaming + `sox`-style resample/mix |
| **`$std:$file:media::video`** | `.mp4`/`.mov` (ISO-BMFF, fragmented MP4), `.mkv`/`.webm` (EBML), `.ts` (MPEG-TS) chunked streaming demux/remux | `imageio` / `PyAV` packet demux/remux without buffering full files into RAM (codec bit-streams are passed through; decoding is a `CodecEngine` plug-in, see 2.7) |

Related documents: image drawing/vector output in [`../graphics-flow/std-graphics-library.md`](../graphics-flow/std-graphics-library.md); file system and async file handles in [`../core/std-fs-library.md`](../core/std-fs-library.md); generic byte codecs (base64, zlib) in [`../core/std-encoding-library.md`](../core/std-encoding-library.md) and [`../core/std-compress-library.md`](../core/std-compress-library.md); other file-format libraries in this folder (archive bundles, PDF/DOCX, binary stores).

---

# 2. `Pillow`, `wave`, `soundfile`, `mutagen` & CONTAINER DEMUXING (`$std:$file:media`)

## 2.1 Core enums and structs

```vetra
$enum: PixelFormat    : u8 { Gray8 = 0, Rgb8 = 1, Rgba8 = 2, RgbaF16 = 3, Cmyk8 = 4, PaletteP = 5,
                             Gray16 = 6, Rgb16 = 7, Rgba16 = 8, RgbaF32 = 9, GrayAlpha8 = 10, Bit1 = 11, Lab8 = 12, Ycbcr8 = 13 }
$enum: ImageFormat    : u8 { Png = 0, Jpeg = 1, WebP = 2, Avif = 3, Gif = 4, Bmp = 5, Tiff = 6, Jxl = 7, Ico = 8, Qoi = 9, Pnm = 10, Heif = 11, Apng = 12 }
$enum: ResamplingKind : u8 { Nearest = 0, Box = 1, Bilinear = 2, Hamming = 3, Bicubic = 4, Lanczos = 5 }
$enum: TransposeKind  : u8 { FlipLeftRight = 0, FlipTopBottom = 1, Rotate90 = 2, Rotate180 = 3, Rotate270 = 4, Transpose = 5, Transverse = 6 }
$enum: ImageFilterKind: u8 { Blur = 0, Contour = 1, Detail = 2, EdgeEnhance = 3, EdgeEnhanceMore = 4, Emboss = 5, FindEdges = 6, Sharpen = 7, Smooth = 8, SmoothMore = 9, GaussianBlur = 10, UnsharpMask = 11, BoxBlur = 12, MedianFilter = 13, MinFilter = 14, MaxFilter = 15, ModeFilter = 16, RankFilter = 17 }
$enum: BlendMode      : u8 { Normal = 0, Multiply = 1, Screen = 2, Overlay = 3, Darken = 4, Lighten = 5, Add = 6, Subtract = 7, Difference = 8, SoftLight = 9, HardLight = 10 }
$enum: DitherKind     : u8 { None = 0, FloydSteinberg = 1, Ordered = 2 }
$enum: QuantizeMethod : u8 { MedianCut = 0, MaxCoverage = 1, FastOctree = 2, LibImageQuant = 3 }
$enum: ColorIntent    : u8 { Perceptual = 0, RelativeColorimetric = 1, Saturation = 2, AbsoluteColorimetric = 3 }

$struct: MediaDecodeLimits {
    u32 max_width_px            <- 16384u32;
    u32 max_height_px           <- 16384u32;
    u64 max_allocation_bytes    <- 536870912u64;     # 512 MiB for decoded pixels
    u32 max_animation_frames    <- 1000u32;
    u64 max_metadata_bytes      <- 16777216u64;      # EXIF+XMP+ICC+text chunks combined (16 MiB)
    u64 max_decompressed_text   <- 1048576u64;       # iTXt/zTXt inflate cap (1 MiB)
    u32 max_icc_bytes           <- 4194304u32;
    u32 max_tracks              <- 64u32;
    u64 max_box_depth           <- 16u64;            # ISO-BMFF / EBML nesting
    u64 max_packet_bytes        <- 67108864u64;      # 64 MiB per demuxed packet
}

$struct: ImageHeaderProbe {
    $field: ImageFormat format;
    $field: u32 width_px;
    $field: u32 height_px;
    $field: u32 frame_count;
    $field: bool has_alpha;
    $field: bool has_exif_gps;
    $field: u8 bit_depth;
    $field: Option[u32] icc_profile_bytes;
    $field: u8 exif_orientation;       # 1..8; 1 when absent
}

$struct: MediaTagSet {                         # mutagen unified ID3v2 / VorbisComment / MP4 metadata tags
    $field: Option[string] title;
    $field: Option[string] artist;
    $field: Option[string] album;
    $field: Option[string] album_artist;
    $field: Option[string] track_number;
    $field: Option[string] disc_number;
    $field: Option[string] date;
    $field: Option[string] genre;
    $field: Option[string] comment;
    $field: $list[PictureBlock] pictures;      # ID3 APIC / FLAC PICTURE / MP4 covr
    $field: $dict[string, string] raw_frames;
}
$struct: PictureBlock { u8 picture_type; string mime; string description; $buf[u8] data; }   # picture_type 3 = front cover (ID3/FLAC list)

$struct: MediaPacket {
    u32 track_id;
    u64 pts_us;
    u64 dts_us;
    u64 duration_us;
    bool keyframe;
    $buf[u8] data;                 # codec bit-stream (H.264 Annex-B or AVCC per track, never decoded here)
}

$struct: TrackInfo {
    u32 track_id;
    TrackKind kind;                # Video | Audio | Subtitle | Data
    string codec;                  # "avc1", "hvc1", "av01", "vp09", "mp4a", "opus", "flac", "tx3g", ...
    Option[(u32, u32)] dimensions;
    Option[u32] sample_rate_hz;
    Option[u16] channels;
    u64 duration_us;
    string language;               # ISO 639-2/T
}
$enum: TrackKind : u8 { Video = 0, Audio = 1, Subtitle = 2, Data = 3 }
```

## 2.2 `ImageBuffer` (Pillow `PIL.Image` parity + guarded decode)

```vetra
$class: "ImageBuffer" {                         # Pillow PIL.Image parity + guarded decode
    $attr: u32 width;
    $attr: u32 height;
    $attr: PixelFormat fmt;
    $attr: bool is_animated;
    $attr: u32 n_frames;

    # --- construction / decode (probe = ASYNC file read of the first <= 64 KiB; decode = ASYNC) ---
    $static $fn:"new"(PixelFormat mode, (u32, u32) size, $arr[u8, 4] fill_color) -> Result[ImageBuffer, MediaError];            # COMPUTE; ERR_MEDIA_DECODE_BOMB_BLOCKED if size exceeds MediaDecodeLimits
    $static $fn:"probe_header_only"(&str path) -> $handle[Result[ImageHeaderProbe, MediaError]];                                # ASYNC: O(1) header check blocks 100MP decompression bombs
    $static $fn:"probe_bytes"(&$buf[u8] head) -> Result[ImageHeaderProbe, MediaError];                                          # COMPUTE: same on an in-memory prefix
    $static $fn:"decode_file"(&str path, PixelFormat target_fmt, u64 max_pixels) -> $handle[Result[ImageBuffer, MediaError]];   # ASYNC
    $static $fn:"decode_file_with"(&str path, DecodeOptions opts) -> $handle[Result[ImageBuffer, MediaError]];                  # ASYNC: limits, draft mode, orientation, target size hint
    $static $fn:"decode_bytes"(&$buf[u8] data, DecodeOptions opts) -> Result[ImageBuffer, MediaError];                          # COMPUTE for <= 4 MiB; larger inputs use decode_bytes_async
    $static $fn:"decode_bytes_async"(&$buf[u8] data, DecodeOptions opts) -> $handle[Result[ImageBuffer, MediaError]];           # ASYNC: parallel tile/strip decode
    $static $fn:"frombytes"(PixelFormat mode, (u32, u32) size, &$buf[u8] data) -> Result[ImageBuffer, MediaError];              # COMPUTE; ERR_MEDIA_CORRUPT_STREAM on length mismatch
    $static $fn:"frombuffer"(PixelFormat mode, (u32, u32) size, $buf[u8] data, u32 stride) -> Result[ImageBuffer, MediaError];  # zero-copy adoption (takes ownership)
    $static $fn:"open_stream"(&str path, DecodeOptions opts) -> $handle[Result[ImageScanlineReader, MediaError]];               # ASYNC: scanline/strip streaming for huge images

    # --- pixel/array access (COMPUTE) ---
    $fn:"tobytes"() -> &$buf[u8];
    $fn:"getpixel"((u32, u32) xy) -> Result[$arr[u8, 4], MediaError];                                                    # ERR_MEDIA_OUT_OF_BOUNDS_REGION
    $fn:"putpixel"((u32, u32) xy, $arr[u8, 4] rgba) -> Result[$void, MediaError];
    $fn:"getbbox"(bool alpha_only <- false) -> Option[(u32, u32, u32, u32)];
    $fn:"getcolors"(u32 maxcolors <- 256u32) -> Option[$list[(u32, $arr[u8, 4])]];
    $fn:"histogram"() -> $list[u32];                                                                                       # 256 bins per band
    $fn:"place"(TierHint tier) -> $handle[Result[$void, MediaError]];                                                # ASYNC tier migration ($tier2_dram <-> $tier1_vram), logical addresses unchanged

    # --- transforms (COMPUTE; each also has an _async form above 4 MiB of pixels) ---
    $fn:"convert"(PixelFormat target_mode) -> Result[ImageBuffer, MediaError];
    $fn:"convert_profile"(&IccProfile src, &IccProfile dst, ColorIntent intent <- ColorIntent::RelativeColorimetric, bool black_point_comp <- true) -> Result[ImageBuffer, MediaError];   # ImageCms.profileToProfile
    $fn:"resize"((u32, u32) size, ResamplingKind resample) -> Result[ImageBuffer, MediaError];                           # separable; Lanczos a=3, support scaled by reduction factor
    $fn:"reduce"(u32 factor) -> ImageBuffer;                                                                             # box reduce (fast path for JPEG DCT-scaling)
    $fn:"crop"((u32, u32, u32, u32) box_xy) -> Result[ImageBuffer, MediaError];
    $fn:"rotate"(f64 angle_deg, bool expand, ResamplingKind resample <- ResamplingKind::Nearest) -> ImageBuffer;
    $fn:"transpose"(TransposeKind method) -> ImageBuffer;
    $fn:"thumbnail"((u32, u32) max_size, ResamplingKind resample) -> void;                                           # in-place, aspect preserved
    $fn:"filter"(ImageFilterKind kind, f32 radius) -> ImageBuffer;
    $fn:"point"(&$arr[u8, 256] lut) -> ImageBuffer;                                                                      # per-band lookup table
    $fn:"quantize"(u32 colors, QuantizeMethod m, DitherKind d) -> ImageBuffer;                                           # -> PaletteP
    $fn:"paste"(&ImageBuffer src, (i32, i32) xy, Option[&ImageBuffer] mask) -> void;
    $fn:"alpha_composite"(&ImageBuffer src, (i32, i32) dest) -> void;                                                # premultiplied-correct Porter-Duff "over"
    $fn:"blend"(&ImageBuffer other, f32 alpha) -> Result[ImageBuffer, MediaError];
    $fn:"split"() -> $list[ImageBuffer];
    $static $fn:"merge"(PixelFormat mode, &$list[ImageBuffer] bands) -> Result[ImageBuffer, MediaError];
    $fn:"apply_exif_orientation"() -> ImageBuffer;                                                                         # ImageOps.exif_transpose

    # --- metadata and frames ---
    $fn:"getexif"() -> $dict[string, string];
    $fn:"exif"() -> Option[ExifData];
    $fn:"xmp"() -> Option[string];
    $fn:"icc_profile"() -> Option[IccProfile];
    $fn:"seek_frame"(u32 frame_idx) -> Result[$void, MediaError];                                                    # COMPUTE if decoded frames are cached, else ASYNC via seek_frame_async
    $fn:"seek_frame_async"(u32 frame_idx) -> $handle[Result[$void, MediaError]];
    $fn:"frame_duration_ms"() -> u32;

    # --- encode (ASYNC) ---
    $fn:"encode_file"(&str out_path, ImageFormat fmt, u8 quality_1_to_100, bool strip_exif_pii) -> $handle[Result[$void, MediaError]];   # ASYNC; atomic rename on completion
    $fn:"encode_file_with"(&str out_path, EncodeOptions opts) -> $handle[Result[$void, MediaError]];
    $fn:"encode_bytes"(EncodeOptions opts) -> Result[$buf[u8], MediaError];                                              # COMPUTE for <= 4 MiB output; _async above
}

$struct: DecodeOptions {
    MediaDecodeLimits limits;
    Option[PixelFormat] target_fmt;
    bool apply_orientation   <- false;
    Option[(u32, u32)] draft_size;           # JPEG DCT scaling 1/2,1/4,1/8; WebP/AVIF/JXL scaled decode
    Option[u32] frame;                       # animated: decode only this frame
    bool keep_icc            <- true;
    bool convert_to_srgb     <- false;
}
$struct: EncodeOptions {
    ImageFormat fmt;
    u8 quality               <- 85u8;         # lossy formats 1..100
    bool lossless            <- false;        # WebP/AVIF/JXL
    u8 compress_level        <- 6u8;          # PNG zlib 0..9 / TIFF deflate
    bool progressive         <- false;        # JPEG
    u8 jpeg_chroma_subsampling <- 2u8;        # 0 = 4:4:4, 1 = 4:2:2, 2 = 4:2:0
    bool optimize            <- false;        # JPEG Huffman table optimisation / PNG filter search
    bool interlace           <- false;        # PNG Adam7 / GIF
    bool strip_exif_pii      <- true;
    bool keep_icc            <- true;
    Option[IccProfile] embed_profile;
    Option[u32] avif_speed;                   # 0..10 (aom/rav1e style)
    Option[f32] jxl_distance;                 # 0.0 = lossless, 1.0 = visually lossless
}
$class: "ImageScanlineReader" {
    $fn:"next_rows"(u32 n) -> $handle[Result[Option[ImageBuffer], MediaError]];                                    # ASYNC: n rows (or strip) at a time; memory bounded by n*stride
    $fn:"height"() -> u32;
}
$enum: TierHint : u8 { Dram = 2, Vram = 1, Storage = 5 }
```

Execution classes: `new`, `frombytes`, `frombuffer`, accessors, all transforms, `quantize`, `getbbox`, `histogram` = `COMPUTE`; `probe_header_only`, `decode_file*`, `open_stream`, `next_rows`, `encode_file*`, `place`, `seek_frame_async` = `ASYNC`. Thread-safety: read-only operations methods may run concurrently; mutating operations is exclusive. Complexity: decode `O(W·H)`; Lanczos resize `O(W·H·k)` (separable, `k = 2·a·scale`), Gaussian blur `O(W·H·r)` separable (or `O(W·H)` via recursive/box-blur ×3 approximation above `r = 20`), `median` filter `O(W·H·log r)` with the Huang histogram method.

## 2.3 `ImageDraw` (Pillow `PIL.ImageDraw`)

```vetra
$class: "ImageDraw" {                           # Pillow PIL.ImageDraw vector overlay (COMPUTE)
    $static $fn:"draw_on"(&mut ImageBuffer img) -> ImageDraw;
    $fn:"point"(&$list[(i32, i32)] xy, $arr[u8, 4] rgba) -> void;
    $fn:"line"((i32, i32) p0, (i32, i32) p1, $arr[u8, 4] rgba, u16 width_px) -> void;                       # Bresenham, wide lines via polygon
    $fn:"rectangle"((i32, i32, i32, i32) bbox, Option[$arr[u8, 4]] fill, Option[$arr[u8, 4]] outline) -> void;
    $fn:"rounded_rectangle"((i32, i32, i32, i32) bbox, u32 radius, Option[$arr[u8, 4]] fill, Option[$arr[u8, 4]] outline) -> void;
    $fn:"ellipse"((i32, i32, i32, i32) bbox, Option[$arr[u8, 4]] fill, Option[$arr[u8, 4]] outline) -> void;
    $fn:"arc"((i32, i32, i32, i32) bbox, f32 start_deg, f32 end_deg, $arr[u8, 4] rgba, u16 width_px) -> void;
    $fn:"pieslice"((i32, i32, i32, i32) bbox, f32 start_deg, f32 end_deg, Option[$arr[u8, 4]] fill, Option[$arr[u8, 4]] outline) -> void;
    $fn:"polygon"(&$list[(i32, i32)] xy, Option[$arr[u8, 4]] fill, Option[$arr[u8, 4]] outline) -> void;      # even-odd scanline fill
    $fn:"regular_polygon"((i32, i32, i32) circle_xy_r, u8 n_sides, f32 rotation_deg, Option[$arr[u8, 4]] fill) -> void;
    $fn:"text"((i32, i32) xy, &str text, $arr[u8, 4] rgba, f32 font_px) -> void;                             # built-in bitmap font; TrueType via ImageFont
    $fn:"textbbox"((i32, i32) xy, &str text, f32 font_px) -> (i32, i32, i32, i32);
    $fn:"flood_fill"((i32, i32) xy, $arr[u8, 4] value, u8 thresh <- 0u8) -> void;
    $fn:"bitmap"((i32, i32) xy, &ImageBuffer bitmap, $arr[u8, 4] fill) -> void;
}
$class: "ImageFont" {                           # Pillow PIL.ImageFont (ASYNC load, COMPUTE shape/measure)
    $static $fn:"truetype"(&str path, f32 size_px) -> $handle[Result[ImageFont, MediaError]];                           # ASYNC: TTF/OTF parse (glyf/CFF outlines, cmap, hmtx, kern/GPOS)
    $fn:"getlength"(&str text) -> f32;
    $fn:"getmask"(&str text) -> ImageBuffer;                                                                     # 8-bit anti-aliased coverage mask
}
```

## 2.4 Audio: `wave` / `soundfile` parity

```vetra
$struct: WaveParams {
    $field: u16 nchannels; $field: u16 sampwidth;
    $field: u32 framerate; $field: u64 nframes;
    $field: string comptype;  $field: string compname;
}
$enum: WaveFormatTag : u16 { Pcm = 0x0001, MsAdpcm = 0x0002, IeeeFloat = 0x0003, Alaw = 0x0006, Mulaw = 0x0007, ImaAdpcm = 0x0011, Extensible = 0xFFFE }
$enum: SampleType : u8 { U8 = 0, S16 = 1, S24 = 2, S32 = 3, F32 = 4, F64 = 5 }

$class: "WaveFileCodec" {             # Python stdlib wave.Wave_read & wave.Wave_write parity (+ RF64, extensible, BWF)
    $static $fn:"open_read"(&str path) -> $handle[Result[WaveFileCodec, MediaError]];                                  # ASYNC
    $static $fn:"open_write"(&str path, WaveParams params) -> $handle[Result[WaveFileCodec, MediaError]];              # ASYNC: writes provisional header, patches sizes on close (RF64 if > 4 GiB - 8 B)
    $fn:"getparams"() -> WaveParams;
    $fn:"getnframes"() -> u64;
    $fn:"readframes"(usize nframes) -> $handle[Result[$list[u8], MediaError]];                              # ASYNC (read-ahead ring of 1 MiB)
    $fn:"setpos"(u64 frame) -> $handle[Result[$void, MediaError]];                                          # ASYNC seek
    $fn:"writeframes"(&$buf[u8] data) -> $handle[Result[$void, MediaError]];
    $fn:"close"() -> $handle[Result[$void, MediaError]];                                                      # ASYNC: patches RIFF/data sizes, flushes, fsync policy from open_write
}

$class: "AudioStreamReader" {
    $attr: u32 sample_rate_hz;
    $attr: u16 channels;
    $attr: u64 total_frames;
    $static $fn:"open"(&str path) -> $handle[Result[AudioStreamReader, MediaError]];                                   # ASYNC; sniffs magic: RIFF/WAVE, FORM/AIFF, fLaC, ID3/MP3 sync, OggS, ftyp
    $fn:"read_tags"() -> MediaTagSet;                                                                             # COMPUTE (tags parsed at open)
    $fn:"read_pcm_f32"(&mut $list[f32] interleaved_out) -> $handle[Result[usize, MediaError]];              # ASYNC: decodes into f32 in [-1.0, 1.0]
    $fn:"seek_frame"(u64 frame) -> $handle[Result[$void, MediaError]];                                      # FLAC SEEKTABLE / Ogg bisection / MP3 Xing TOC or scan
}
$class: "AudioStreamWriter" {
    $static $fn:"create"(&str path, AudioFormat fmt, MediaTagSet tags) -> $handle[Result[AudioStreamWriter, MediaError]];
    $fn:"write_pcm_f32"(&$list[f32] interleaved) -> $handle[Result[$void, MediaError]];                     # encodes (FLAC/WAV/AIFF native; MP3/Opus/Vorbis via CodecEngine)
    $fn:"finish"() -> $handle[Result[$void, MediaError]];
}
$struct: AudioFormat { string container; string codec; u32 sample_rate_hz; u16 channels; Option[u8] bits_per_sample; Option[u32] bitrate_bps; Option[u8] flac_compression_level; }
$class: "AudioTagEditor" {                      # mutagen File() parity
    $static $fn:"open"(&str path) -> $handle[Result[AudioTagEditor, MediaError]];
    $fn:"tags"() -> &MediaTagSet;
    $fn:"set_tag"(&str key, &str value) -> void;
    $fn:"add_picture"(PictureBlock p) -> void;
    $fn:"save"() -> $handle[Result[$void, MediaError]];                                                       # ASYNC: rewrites padding in place when it fits (ID3 padding / FLAC PADDING block / MP4 free atom), else rewrites the file via temp + atomic rename
}
```

## 2.5 Container demux / remux

```vetra
$class: "MediaContainerReader" {
    $static $fn:"open_mp4_or_mkv"(&str path) -> $handle[Result[MediaContainerReader, MediaError]];                     # ASYNC; legacy name, sniffs MP4/MOV/MKV/WebM/TS/Ogg
    $static $fn:"open"(&str path, MediaDecodeLimits limits) -> $handle[Result[MediaContainerReader, MediaError]];
    $static $fn:"open_stream"[S: AsyncRead](S io, MediaDecodeLimits limits) -> $handle[Result[MediaContainerReader, MediaError]];   # live / progressive sources (fragmented MP4, MKV live, TS)
    $fn:"tracks"() -> &$list[TrackInfo];
    $fn:"video_track_count"() -> u32;
    $fn:"audio_track_count"() -> u32;
    $fn:"duration_us"() -> Option[u64];
    $fn:"next_encoded_packet"() -> $handle[Result[Option[MediaPacket], MediaError]];                           # ASYNC; None at end of stream
    $fn:"seek_us"(u64 ts_us, SeekMode mode <- SeekMode::KeyframeBefore) -> $handle[Result[$void, MediaError]];  # uses stss/sidx/Cues/PAT index; O(log keyframes)
    $fn:"read_tags"() -> MediaTagSet;
    $fn:"chapters"() -> $list[Chapter];
}
$enum: SeekMode : u8 { KeyframeBefore = 0, KeyframeAfter = 1, Exact = 2 }
$struct: Chapter { u64 start_us; u64 end_us; string title; }

$class: "MediaContainerWriter" {                # remux (copy packets; no re-encode)
    $static $fn:"create"(&str path, ContainerKind kind, &$list[TrackInfo] tracks) -> $handle[Result[MediaContainerWriter, MediaError]];
    $fn:"write_packet"(&MediaPacket pkt) -> $handle[Result[$void, MediaError]];                             # ASYNC; interleaves by dts, bounded reorder window (default 2 s)
    $fn:"set_fragmented"(u64 fragment_duration_us) -> void;                                                  # fMP4 / CMAF
    $fn:"set_faststart"(bool moov_first) -> void;                                                            # relocate moov before mdat on finish (rewrites chunk offsets)
    $fn:"finish"() -> $handle[Result[$void, MediaError]];
}
$enum: ContainerKind : u8 { Mp4 = 0, Mov = 1, Fmp4 = 2, Mkv = 3, Webm = 4, MpegTs = 5, Ogg = 6 }
```

## 2.6 Colour management, EXIF/ICC types

```vetra
$class: "IccProfile" {
    $static $fn:"from_bytes"(&$buf[u8] data) -> Result[IccProfile, MediaError];                                         # validates header: size field, 'acsp' signature at offset 36, tag table in range
    $static $fn:"srgb"() -> IccProfile;
    $static $fn:"display_p3"() -> IccProfile;
    $static $fn:"adobe_rgb"() -> IccProfile;
    $fn:"description"() -> string;
    $fn:"color_space"() -> string;            # "RGB ", "GRAY", "CMYK", "Lab "
    $fn:"version"() -> (u8, u8);              # 2.4 / 4.3 / 4.4
    $fn:"to_bytes"() -> $buf[u8];
}
$struct: ExifData {
    Option[u16] orientation;                       # tag 0x0112
    Option[string] make; Option[string] model; Option[string] software;
    Option[string] date_time_original;             # tag 0x9003 "YYYY:MM:DD HH:MM:SS"
    Option[(f64, f64)] gps_lat_lon;                # from GPS IFD (tag 0x8825)
    $dict[u16, ExifValue] ifd0; $dict[u16, ExifValue] exif_ifd; $dict[u16, ExifValue] gps_ifd; $dict[u16, ExifValue] ifd1;
    Option[$buf[u8]] maker_note;                   # tag 0x927C, opaque
    Option[$buf[u8]] thumbnail_jpeg;
}
```

## 2.7 Codec plug-ins

Decoding/encoding of *video* and of lossy audio is not part of container parsing. `CodecEngine` is a plug-in trait; the standard library ships PCM/FLAC/ALAC-free pure-Vetra codecs (WAV/AIFF PCM, FLAC, PNG, QOI, BMP, GIF, PNM, baseline+progressive JPEG, lossy+lossless WebP) and exposes hooks for hardware/GPU engines:

```vetra
$trait: VideoDecoder {
    $fn:"codec"() -> string;
    $fn:"send_packet"(&MediaPacket p) -> $handle[Result[$void, MediaError]];                    # ASYNC: HW (NVDEC, VA-API, VideoToolbox, MediaFoundation) or SW
    $fn:"receive_frame"() -> $handle[Result[Option[VideoFrame], MediaError]];
}
$struct: VideoFrame { u32 width; u32 height; PixelFormat fmt; u64 pts_us; ImageBuffer planes; Tier tier; }   # tier $tier1_vram for HW decoders (zero-copy to GPU)
```

```vetra
# Supporting types referenced above
$enum: ExifValue { Ascii(string), Byte($list[u8]), Short($list[u16]), Long($list[u32]), Rational($list[(u32, u32)]), SRational($list[(i32, i32)]), Undefined($buf[u8]) }
$struct: StatResult { $list[u64] count; $list[f64] sum; $list[f64] mean; $list[f64] median; $list[f64] rms; $list[f64] var; $list[f64] stddev; $list[(u8, u8)] extrema; }
$struct: LoudnessReport { f32 peak_dbfs; f32 rms_dbfs; f32 integrated_lufs; f32 loudness_range_lu; f32 true_peak_dbtp; }
$enum: RemixMatrix { Itu775, Custom($list[$list[f32]]) }
$enum: TransformKind { Affine, Perspective, Quad, Mesh }
$enum: Tier : u8 { Tier1Vram = 1, Tier2Dram = 2, Tier3Cxl = 3, Tier4Zram = 4, Tier5Storage = 5 }

# Convenience facades (static entry points over ImageBuffer / WaveFileCodec)
$class: "ImageFile" {
    $static $fn:"probe_dimensions"(&str path) -> $handle[Result[(u32, u32, ImageFormat), MediaError]];            # ASYNC
    $static $fn:"decode_guarded"(&str path, MediaDecodeLimits limits) -> $handle[Result[ImageBuffer, MediaError]];  # ASYNC
}
$struct: AudioBuffer { u32 sample_rate_hz; u16 channels; $list[f32] samples; }
$class: "AudioFile" {
    $static $fn:"read_audio"(&str path) -> $handle[Result[AudioBuffer, MediaError]];                               # ASYNC: whole-file convenience (bounded by MediaDecodeLimits.max_allocation_bytes)
    $static $fn:"write_audio"(&str path, &AudioBuffer b, AudioFormat fmt) -> $handle[Result[$void, MediaError]];  # ASYNC
}
```

---

# 3. FORMAL STATE MACHINE: STREAMING MEDIA CONTAINER DEMUXER (`media_container_demux_fsm`)

- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct: $state_*`.

```vetra
$struct: $state_med_magic_probed   { $id: 0; $name: "MED_MAGIC_HEADER_PROBED"; }
$struct: $state_med_moov_indexed   { $id: 1; $name: "MED_ATOM_MOOV_INDEXED"; $track_cnt: u32; }
$struct: $state_med_bomb_aborted   { $id: 2; $name: "MED_DECODE_BOMB_REJECTED"; }
$struct: $state_med_pkt_streaming  { $id: 3; $name: "MED_PACKET_STREAM_ACTIVE"; $pts_us: u64; }
$struct: $state_med_eos_closed     { $id: 4; $name: "MED_EOS_STREAM_CLOSED"; }
$struct: $state_med_exif_privacy_scrubbed {
    $id: 5;
    $name: "MED_EXIF_GPS_METADATA_SCRUBBED";
    $icc_preserved: bool;
}
$struct: $state_med_corrupt_resync { $id: 6; $name: "MED_CORRUPT_RESYNC"; $skipped_bytes: u64; }   # MPEG-TS / MP3 / Ogg resynchronisation after garbage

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
    $transition: ($from <- &$state_med_pkt_streaming, $to <- &$state_med_corrupt_resync, $guard <- (sync_lost == true)) {
        $current_state <- &$state_med_corrupt_resync;
    }
    $transition: ($from <- &$state_med_corrupt_resync, $to <- &$state_med_pkt_streaming, $guard <- (sync_regained == true)) {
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
    $enum:   { PixelFormat, ImageFormat, ResamplingKind, TransposeKind, ImageFilterKind, BlendMode, DitherKind, QuantizeMethod, ColorIntent,
               WaveFormatTag, SampleType, TrackKind, SeekMode, ContainerKind, TierHint, MediaError },
    $struct: { MediaDecodeLimits, DecodeOptions, EncodeOptions, ImageHeaderProbe, MediaTagSet, PictureBlock, MediaPacket, TrackInfo, Chapter, ExifData,
               WaveParams, AudioFormat, VideoFrame,
               $state_med_magic_probed, $state_med_moov_indexed, $state_med_bomb_aborted, $state_med_pkt_streaming, $state_med_eos_closed,
               $state_med_exif_privacy_scrubbed, $state_med_corrupt_resync },
    $obj:    { ImageBuffer, ImageScanlineReader, ImageDraw, ImageFont, IccProfile, WaveFileCodec, AudioStreamReader, AudioStreamWriter, AudioTagEditor,
               MediaContainerReader, MediaContainerWriter, ExifPrivacyScrubber, ImageFile, AudioFile, AudioBuffer },
    $trait:  { VideoDecoder },
    $stmac:  { media_container_demux_fsm }
}
```

---

# 5. FORMAT REFERENCE TABLES (normative parser behaviour)

## 5.1 Image formats

| Format | Magic / signature | Structure parsed | Safety rules enforced |
| :--- | :--- | :--- | :--- |
| PNG | `89 50 4E 47 0D 0A 1A 0A` | chunks `len(4 BE) type(4) data crc32(4)`; critical `IHDR`, `PLTE`, `IDAT`, `IEND`; ancillary `tRNS`, `gAMA`, `cHRM`, `sRGB`, `iCCP`, `cICP`, `sBIT`, `bKGD`, `hIST`, `pHYs`, `sPLT`, `tIME`, `tEXt`, `zTXt`, `iTXt`, `eXIf`; APNG `acTL`, `fcTL`, `fdAT` | IHDR first, IEND last; CRC checked (bad CRC in ancillary chunk = skip with warning, in critical = `ERR_MEDIA_CORRUPT_STREAM`); `IDAT` inflate bounded by `height*(1+stride)`; text inflate capped by `max_decompressed_text`; filters 0-4 (None/Sub/Up/Average/Paeth), Adam7 interlace |
| JPEG | `FF D8 FF` | markers `SOI FFD8`, `APP0 JFIF`, `APP1 Exif/XMP`, `APP2 ICC`, `APP13 Photoshop/IPTC`, `DQT FFDB`, `SOF0 FFC0` baseline, `SOF1` extended, `SOF2 FFC2` progressive, `DHT FFC4`, `DRI FFDD`, `SOS FFDA`, `RSTn FFD0-D7`, `COM FFFE`, `EOI FFD9` | dimensions from SOF checked before allocation; arithmetic coding (`SOF9+`) optional (`ERR_MEDIA_UNSUPPORTED_CODEC` if disabled); progressive scan count capped (default 200) against scan-bomb; truncated data yields partial image only with `DecodeOptions.limits` + explicit `allow_truncated` |
| WebP | `RIFF` size `WEBP` | chunks `VP8 ` (lossy), `VP8L` (lossless), `VP8X` (extended: flags ICC/alpha/EXIF/XMP/anim), `ALPH`, `ANIM`, `ANMF`, `ICCP`, `EXIF`, `XMP ` | RIFF size vs file size; canvas size from VP8X (24-bit minus-one fields) vs frame sizes; frame count cap |
| GIF | `GIF87a` / `GIF89a` | logical screen, global/local colour table, extensions `21 F9` GCE (delay, disposal, transparency), `21 FF` application (`NETSCAPE2.0` loop count), `21 FE` comment, image descriptor `2C`, LZW (min code size 2..8) | LZW code table bound 4096; frame count / total pixel cap; zero-size frames rejected |
| BMP | `42 4D` (`BM`) | file header 14 B; DIB header `BITMAPCOREHEADER 12`, `BITMAPINFOHEADER 40`, `V4 108`, `V5 124`; 1/4/8/16/24/32 bpp, RLE4/RLE8, `BI_BITFIELDS`, top-down (negative height) | `height` signed abs; row stride `((bpp*w+31)/32)*4` overflow-checked in u64 |
| TIFF | `49 49 2A 00` / `4D 4D 00 2A`, BigTIFF `...2B 00` | IFD chain, tags (ImageWidth 256, ImageLength 257, BitsPerSample 258, Compression 259, Photometric 262, StripOffsets 273, SamplesPerPixel 277, RowsPerStrip 278, StripByteCounts 279, PlanarConfig 284, TileWidth 322, ExtraSamples 338), compressions None/LZW/Deflate/PackBits/JPEG/CCITT | IFD loop detection (visited offsets set); offsets within file; strip/tile counts vs height |
| AVIF / HEIF | ISO-BMFF `ftyp` major `avif`/`avis`/`heic`/`mif1` | boxes `meta`/`iinf`/`iloc`/`ispe`/`pixi`/`colr`/`av1C`/`auxC`/`irot`/`imir`/`clap`; image items, grids, alpha aux image, sequences (`avis`) | box depth <= `max_box_depth`; `iloc` extents in range; item reference cycles rejected; HEVC (HEIC) payload decoding only via plug-in decoder (patent/licence note) |
| JPEG XL | `FF 0A` codestream or `00 00 00 0C 4A 58 4C 20` box | size header, colour encoding, frames (VarDCT / Modular), ISO-BMFF boxes `jbrd` (JPEG reconstruction), `Exif`, `xml ` | size header checked; frame count cap |
| ICO / CUR | `00 00 01 00` | directory + BMP/PNG entries | entry offsets in range; <= 256 entries |
| QOI | `qoif` | 14-byte header, ops `QOI_OP_RGB 0xFE`, `RGBA 0xFF`, `INDEX 00xxxxxx`, `DIFF 01`, `LUMA 10`, `RUN 11`, end marker `00 00 00 00 00 00 00 01` | width*height <= 400_000_000 px reference cap; dims checked |
| PNM | `P1`..`P7` | PBM/PGM/PPM ASCII + binary, PAM (`TUPLTYPE`) | maxval 1..65535 |

## 5.2 Audio formats

| Format | Magic | Parsed structures | Rules |
| :--- | :--- | :--- | :--- |
| WAV | `RIFF....WAVE`, `RF64....WAVE` | chunks `fmt ` (tag 1 PCM, 3 float, 6 A-law, 7 µ-law, 0xFFFE `WAVE_FORMAT_EXTENSIBLE` + SubFormat GUID, channel mask), `data`, `fact`, `LIST/INFO`, `bext` (BWF), `ds64` (RF64 64-bit sizes), `cue `, `smpl` | chunk sizes padded to even; data size clamps to file size when header lies; `block_align == channels*bits/8` check |
| AIFF/AIFC | `FORM....AIFF` | `COMM` (80-bit extended sample rate), `SSND`, `MARK`, `INST`, `ID3 ` | big-endian samples |
| FLAC | `fLaC` | metadata blocks `STREAMINFO` (34 B: min/max block 16 bit, min/max frame 24 bit, sample rate 20 bit, channels-1 3 bit, bps-1 5 bit, total samples 36 bit, MD5 16 B), `SEEKTABLE`, `VORBIS_COMMENT`, `PICTURE`, `PADDING`, `CUESHEET`; frames with CRC-8 header and CRC-16 footer | MD5 of decoded PCM verified when requested; frame sync `11111111111110`; Rice-coded residual partitions |
| MP3 | `ID3` or frame sync (11 set bits) | MPEG-1/2/2.5 Layer III frames (bitrate/sample-rate tables, 1152 / 576 samples per frame), `Xing`/`Info`/`VBRI` headers, LAME tag (gapless delay/padding), ID3v1 128-byte tail, ID3v2.3/2.4 (synchsafe sizes, unsynchronisation, extended header, frames `TIT2 TPE1 TALB TRCK TYER/TDRC APIC COMM USLT`), APEv2 | resync scanning limited to 64 KiB; CRC-16 optional check |
| Ogg | `OggS` | pages (27-byte header + segment table, <= 255 segments, max 65307 B), granule positions, Vorbis (`\x01vorbis`) / Opus (`OpusHead`, `OpusTags`) / FLAC-in-Ogg / Theora headers | page CRC (poly 0x04C11DB7) verified; chained and multiplexed (grouped) streams |
| M4A/ALAC/AAC | `ftyp M4A `/`mp42` | `moov/trak/mdia/minf/stbl`, `esds`, `alac`, `ilst` tags (`©nam ©ART ©alb trkn disk covr ----`) | |

## 5.3 Video containers

| Container | Magic | Structure | Index used for seek | Notes |
| :--- | :--- | :--- | :--- | :--- |
| MP4 / MOV (ISO-BMFF) | `....ftyp` | boxes `ftyp`, `moov` (`mvhd`, `trak` -> `tkhd`, `mdia` -> `mdhd`, `hdlr`, `minf` -> `stbl` with `stsd`, `stts`, `ctts`, `stsc`, `stsz`/`stz2`, `stco`/`co64`, `stss`, `sdtp`, `elst`), `mdat`, `free`, `skip`; fragmented: `moof` (`mfhd`, `traf` -> `tfhd`, `tfdt`, `trun`), `mfra`/`tfra`, `sidx`, `styp` | `stss` + `stts`, `sidx`, `tfra` | 64-bit box size when size field = 1; size 0 = to EOF; box depth cap; `stsc/stsz/stco` consistency checked; `moov`-at-end files need a second ASYNC read (range read) |
| Matroska / WebM | `1A 45 DF A3` | EBML header (DocType `matroska`/`webm`), `Segment 18538067`, `SeekHead 114D9B74`, `Info 1549A966`, `Tracks 1654AE6B`, `Cluster 1F43B675` (`Timecode E7`, `SimpleBlock A3`, `BlockGroup A0`/`Block A1`), `Cues 1C53BB6B`, `Chapters 1043A770`, `Tags 1254C367` | `Cues` | unknown-size elements for live streams; lacing (Xiph/EBML/fixed) |
| MPEG-TS | sync byte `0x47` every 188 B (or 192 with 4-byte timestamp, 204 with RS) | PAT (PID 0), PMT, PES, PCR, 33-bit PTS/DTS at 90 kHz | PAT/PMT + PCR scan | resync after 3 consecutive missed sync bytes -> `$state_med_corrupt_resync` |
| Ogg (video) | `OggS` | Theora/VP8-in-Ogg/Dirac | granule bisection | |

## 5.4 EXIF essentials

| Tag | ID | Notes |
| :--- | :--- | :--- |
| Make / Model / Software | `0x010F` / `0x0110` / `0x0131` | ASCII |
| Orientation | `0x0112` | 1 = normal, 2 = flip H, 3 = rot 180, 4 = flip V, 5 = transpose, 6 = rot 90 CW, 7 = transverse, 8 = rot 270 CW |
| DateTimeOriginal | `0x9003` | `YYYY:MM:DD HH:MM:SS` |
| Exif IFD / GPS IFD pointers | `0x8769` / `0x8825` | sub-IFDs |
| MakerNote | `0x927C` | opaque, vendor specific; may embed absolute offsets: never rewritten |
| BodySerialNumber / LensSerialNumber / CameraOwnerName | `0xA431` / `0xA435` / `0xA430` | PII; stripped by `ExifPrivacyScrubber` |
| GPSLatitude/Longitude (+Ref) | GPS IFD `0x0002`/`0x0004` (+ `0x0001`/`0x0003`) | rational triples (deg, min, sec) |

---

# 6. IMAGE OPERATIONS CATALOGUE (Pillow module mapping)

| Pillow | Vetra | Class | Notes |
| :--- | :--- | :--- | :--- |
| `ImageOps.autocontrast`, `equalize`, `invert`, `posterize`, `solarize`, `grayscale`, `colorize`, `mirror`, `flip`, `fit`, `pad`, `contain`, `cover`, `scale`, `expand`, `exif_transpose` | `ImageOps::*` static functions | COMPUTE | `fit`/`cover` use `thumbnail` geometry |
| `ImageChops.add`, `subtract`, `multiply`, `screen`, `difference`, `darker`, `lighter`, `invert`, `offset`, `composite`, `blend` | `ImageChops::*` and `ImageBuffer.blend` with `BlendMode` | COMPUTE | 8-bit saturating arithmetic per band; 16-bit use `u32` accumulators |
| `ImageEnhance.Color`, `Contrast`, `Brightness`, `Sharpness` | `ImageEnhance::{color, contrast, brightness, sharpness}(img, factor)` | COMPUTE | factor 1.0 = identity; contrast uses mean-luma pivot |
| `ImageFilter.*` kernels | `ImageBuffer.filter` + `ImageFilter::kernel((u8,u8), &$list[f32], scale, offset)` | COMPUTE | 3x3 / 5x5 integer kernels; separable detection |
| `ImageStat.Stat` (`sum`, `mean`, `median`, `rms`, `var`, `stddev`, `extrema`, `count`) | `ImageStat::compute(&img, Option[&ImageBuffer] mask) -> StatResult` | COMPUTE | per-band; one pass Welford |
| `ImageCms` (`profileToProfile`, `buildTransform`, `applyTransform`, `getOpenProfile`) | `IccProfile` + `ImageBuffer.convert_profile` | COMPUTE | matrix/TRC profiles in-house; LUT (A2B/B2A) via the CMM tables; rendering intent honoured |
| `ImageColor.getrgb`, `getcolor` (CSS names, `#rgb`, `hsl()`) | `ImageColor::parse(&str) -> Result[$arr[u8, 4], MediaError]` | COMPUTE | CSS Color 4 names |
| `ImageSequence.Iterator` | `ImageBuffer.seek_frame` / `frames()` iterator | COMPUTE/ASYNC | |
| `ImageGrab`, `ImageShow`, `ImageWin`, `ImageTk`, `ImageQt` | N-A (windowing/screen capture belongs to `$std::graphics` and `$std::display`) | - | |
| `ImagePalette`, `ImagePath`, `ImageMath` | `ImageBuffer.quantize`/palette API; `$std::graphics::Path`; `$std::tensor` expressions | - | |
| `ImageMorph`, `ImageTransform` (affine, perspective, quad, mesh) | `ImageBuffer.transform(TransformKind, &$list[f64], ResamplingKind)` | COMPUTE | inverse mapping + resampling |

---

# 7. AUDIO OPERATIONS

```vetra
$class: "PcmOps" {
    $static $fn:"i16_to_f32"(&$list[i16] src, &mut $list[f32] dst) -> void;                    # x / 32768.0 (SIMD)
    $static $fn:"f32_to_i16"(&$list[f32] src, &mut $list[i16] dst, DitherAudio d <- DitherAudio::Tpdf) -> void;    # clip to [-32768, 32767]; TPDF dither (2 LSB peak-peak) optional
    $static $fn:"s24_to_f32"(&$buf[u8] packed, &mut $list[f32] dst) -> void;
    $static $fn:"interleave"(&$list[$list[f32]] planar, &mut $list[f32] out) -> void;
    $static $fn:"deinterleave"(&$list[f32] inter, u16 channels) -> $list[$list[f32]];
    $static $fn:"mix"(&$list[f32] a, &$list[f32] b, f32 gain_a, f32 gain_b) -> $list[f32];
    $static $fn:"remix"(&$list[f32] src, u16 from_ch, u16 to_ch, RemixMatrix m) -> $list[f32];   # ITU-R BS.775 stereo<->5.1 downmix coefficients (-3 dB centre/surround)
    $static $fn:"peak_rms_lufs"(&$list[f32] src, u32 rate_hz, u16 channels) -> LoudnessReport;   # ITU-R BS.1770-4 K-weighting, gated integrated loudness
}
$enum: DitherAudio : u8 { None = 0, Rectangular = 1, Tpdf = 2 }
$class: "Resampler" {
    $static $fn:"new"(u32 in_rate_hz, u32 out_rate_hz, u16 channels, ResampleQuality q <- ResampleQuality::High) -> Result[Resampler, MediaError];   # polyphase windowed-sinc (Kaiser beta 9.0 High / 5.0 Medium), rational ratio from gcd
    $fn:"process"(&$list[f32] in, &mut $list[f32] out) -> usize;                                                   # COMPUTE, streaming with internal history
    $fn:"flush"(&mut $list[f32] out) -> usize;
}
$enum: ResampleQuality : u8 { Low = 0, Medium = 1, High = 2, Best = 3 }
```

All `PcmOps`/`Resampler` functions are `COMPUTE` (pure, no allocation beyond the caller buffers, SIMD with AVX2/NEON). WAV/PCM conversion is bit-exact: `i16 -> f32 -> i16` without dither is the identity.

---

# 8. EXIF / ICC COLOR PROFILE SCRUBBER, GUARDED DECODE PIPELINE & WORKED EXAMPLES

```vetra
$class: "ExifPrivacyScrubber" {
    $static $fn:"strip_gps_and_serial_metadata"(&str img_path, &str out_path, bool keep_icc_color_profile) -> $handle[Result[$void, MediaError]];   # ASYNC; lossless: JPEG segments / PNG chunks / WebP chunks / TIFF IFD entries are removed without re-encoding pixels
    $static $fn:"strip_bytes"(&$buf[u8] image, ScrubPolicy p) -> Result[$buf[u8], MediaError];                                                      # COMPUTE
}
$struct: ScrubPolicy { bool keep_icc; bool keep_orientation; bool keep_exif_date; bool strip_xmp; bool strip_iptc; bool strip_maker_note; bool strip_thumbnail; bool strip_text_chunks; }

# vmem tier placement: $tier1_vram (decorator form removed; not defined by conventions, R2-D5-02)
$async $fn: "decode_image_guarded_pipeline"(&str img_path) -> Result[ImageBuffer, MediaError] {
    $var: MediaDecodeLimits limits <- MediaDecodeLimits {
        max_width_px: 16384u32,
        max_height_px: 16384u32,
        max_allocation_bytes: 536870912u64,
        max_animation_frames: 1000u32
    };
    $var: ImageHeaderProbe probe <- $await ImageBuffer::probe_header_only(img_path)?;
    # header_dimension_and_bomb_fuse_check: width * height * bytes_per_pixel <= max_allocation_bytes, before any pixel allocation
    if (probe.width_px > limits.max_width_px || probe.height_px > limits.max_height_px) { $ret Err(MediaError::ERR_MEDIA_DECODE_BOMB_BLOCKED); }
    if ((probe.width_px as u64) * (probe.height_px as u64) * 4u64 > limits.max_allocation_bytes) { $ret Err(MediaError::ERR_MEDIA_DECODE_BOMB_BLOCKED); }
    # simd_entropy_decode_and_colorspace_convert: decode scanlines and convert YCbCr -> linear RGB / RGBA8 via AVX-512
    $ret $await ImageFile::decode_guarded(img_path, limits);
}
```

> The earlier `$pl: (serial, SIME) { $stage: ... }` skeleton is replaced by the two explicit checks above: the pipeline form requires the `$pl: ($name <- ...; $threading <- SIME)` header of the conventions and each stage must be bound to a function; the bomb fuse is a plain pre-check.

## 8.1 Worked example — probe, decode, orient, thumbnail, scrub and re-encode asynchronously

```vetra
at $env:$path::$default <- "std.file.media" get { "ImageBuffer", "ImageFile", "EncodeOptions", "ImageFormat", "ResamplingKind", "DecodeOptions", "MediaDecodeLimits" }

$async $fn:"make_thumbnail"(&str src, &str dst) -> Result[(u32, u32), MediaError] {
    $var: ImageHeaderProbe p <- $await ImageBuffer::probe_header_only(src)?;
    $var: DecodeOptions opts <- DecodeOptions { limits: MediaDecodeLimits::default(), apply_orientation: true,
                                               draft_size: Some((512u32, 512u32)), convert_to_srgb: true };
    $var: ImageBuffer img <- $await ImageBuffer::decode_file_with(src, opts)?;
    img.thumbnail((256u32, 256u32), ResamplingKind::Lanczos);
    $await img.encode_file_with(dst, EncodeOptions { fmt: ImageFormat::WebP, quality: 80u8, strip_exif_pii: true })?;
    $ret Ok((img.width, img.height));
}
```

## 8.2 Worked example — audio: WAV -> resample 48 kHz -> FLAC with tags

```vetra
$async $fn:"wav_to_flac_48k"(&str in_wav, &str out_flac) -> Result[$void, MediaError] {
    $var: AudioStreamReader r <- $await AudioStreamReader::open(in_wav)?;
    $var: Resampler rs <- Resampler::new(r.sample_rate_hz, 48000u32, r.channels, ResampleQuality::High)?;
    $var: AudioStreamWriter w <- $await AudioStreamWriter::create(out_flac,
        AudioFormat { container: "flac", codec: "flac", sample_rate_hz: 48000u32, channels: r.channels,
                      bits_per_sample: Some(24u8), bitrate_bps: None, flac_compression_level: Some(5u8) },
        r.read_tags())?;
    $var: $list[f32] in_buf <- $list[f32]::with_capacity(65536usize);
    $var: $list[f32] out_buf <- $list[f32]::with_capacity(70000usize);
    $loop {
        in_buf.clear();
        $var: usize n <- $await r.read_pcm_f32(&mut in_buf)?;
        if (n == 0usize) { $break; }
        out_buf.clear();
        rs.process(&in_buf, &mut out_buf);
        $await w.write_pcm_f32(&out_buf)?;
    }
    out_buf.clear(); rs.flush(&mut out_buf);
    $await w.write_pcm_f32(&out_buf)?;
    $await w.finish()?;
    $ret Ok(());
}
```

## 8.3 Worked example — remux MKV to fragmented MP4 without re-encoding

```vetra
$async $fn:"mkv_to_fmp4"(&str src, &str dst) -> Result[$void, MediaError] {
    $var: MediaContainerReader rd <- $await MediaContainerReader::open(src, MediaDecodeLimits::default())?;
    $var: MediaContainerWriter wr <- $await MediaContainerWriter::create(dst, ContainerKind::Fmp4, rd.tracks())?;
    wr.set_fragmented(2_000_000u64);                      # 2 s fragments
    $loop {
        $var: Option[MediaPacket] pk <- $await rd.next_encoded_packet()?;
        $match pk {
            Some(p) => { $await wr.write_packet(&p)?; },
            None    => { $break; }
        }
    }
    $await wr.finish()?;
    $ret Ok(());
}
```

---

# 9. ERROR TAXONOMY, OWNERSHIP, SECURITY EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::$file::media`)

## 9.1 Error Taxonomy (`MediaError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `MediaError` -> `@error_band("E8800..E8819")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E8800..E8819")
$enum: MediaError : u16 {
    ERR_MEDIA_INVALID_MAGIC        = 8800,   # Unrecognized image/audio/container header signature
    ERR_MEDIA_DECODE_BOMB_BLOCKED  = 8801,   # width * height * bpp > max_allocation_bytes or frames > max_animation_frames
    ERR_MEDIA_CORRUPT_STREAM       = 8802,   # Structurally invalid data (bad JPEG Huffman marker, CRC/length mismatch, corrupt MP4 moov atom); a stream that merely ends early is ERR_MEDIA_TRUNCATED
    ERR_MEDIA_UNSUPPORTED_CODEC    = 8803,   # Unsupported pixel format, bit depth, or audio/video codec
    ERR_MEDIA_OUT_OF_BOUNDS_REGION = 8804,   # Crop/blit rectangle outside image dimensions
    ERR_MEDIA_CHECKSUM_MISMATCH    = 8805,   # PNG/Ogg/FLAC CRC or FLAC STREAMINFO MD5 mismatch
    ERR_MEDIA_METADATA_TOO_LARGE   = 8806,   # EXIF/XMP/ICC/text beyond MediaDecodeLimits (metadata bomb)
    ERR_MEDIA_BOX_DEPTH_EXCEEDED   = 8807,   # ISO-BMFF / EBML nesting beyond max_box_depth
    ERR_MEDIA_INVALID_ICC_PROFILE  = 8808,   # bad 'acsp' signature, tag table out of range, size mismatch
    ERR_MEDIA_TRUNCATED            = 8809,   # file ends inside a chunk/box/frame (partial decode not allowed); distinct from CORRUPT_STREAM, which is bad bytes rather than missing bytes
    ERR_MEDIA_INVALID_PARAMETER    = 8810,   # quality/size/channels out of range, zero dimension, bad rate ratio
    ERR_MEDIA_TRACK_NOT_FOUND      = 8811,
    ERR_MEDIA_SEEK_UNSUPPORTED     = 8812,   # no index (live stream) and mode requires one
    ERR_MEDIA_TAG_FORMAT           = 8813,   # malformed ID3/Vorbis/MP4 tag structure
    ERR_MEDIA_OVERFLOW             = 8814,   # stride/size arithmetic overflow caught in u64 checked math
    ERR_MEDIA_ENCODE_FAILED        = 8815,   # encoder error (e.g. palette > 256 colours without quantize)
    ERR_MEDIA_IO                   = 8816,   # wrapped IoError from the async file path (cause attached)
    ERR_MEDIA_PACKET_TOO_LARGE     = 8817,   # packet > max_packet_bytes
    ERR_MEDIA_SYNC_LOST            = 8818,   # TS/MP3/Ogg resync budget exhausted
    ERR_MEDIA_CANCELLED            = 8819    # async operation cancelled via handle; partial output removed
}
```

## 9.2 Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Memory Tier | Thread-Safety | Complexity | Exec class | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `ImageBuffer` | Owns pixel plane in `$tier2_dram` or `$tier1_vram` | read-only operations read; mutating operations draw/filter | Decode O(W·H); resize Lanczos O(W·H·k) separable | COMPUTE (transforms) / ASYNC (decode/encode/place) | Enforces `MediaDecodeLimits` before allocating pixel buffer |
| `ImageScanlineReader` | Owns row window + decoder state | mutating operations | O(rows) | ASYNC | memory bounded by window |
| `WaveFileCodec` / `AudioStreamReader` / `AudioStreamWriter` | Owns PCM ring buffer & async file handle | mutating operations | O(samples) | ASYNC | Streaming PCM avoids loading multi-GB WAVs |
| `MediaContainerReader` / `Writer` | Owns demuxer/muxer state + moov/cues index (`$tier2_dram`, typically < 8 MiB for a 2 h movie) | mutating operations | Seek O(log keyframes); demux O(packets) | ASYNC | Supports MP4/MKV/WebM/OGG/TS |
| `Resampler` / `PcmOps` | caller buffers; filter history | mutating operations / stateless | O(n·taps/ratio); 64-tap polyphase | COMPUTE | |
| `IccProfile` | Immutable byte buffer + parsed tag table | `Send + Sync` | O(tags) | COMPUTE | |

## 9.3 Security & Edge-Case Rules

| Case | Required Behavior |
| :--- | :--- |
| Image decompression bomb (e.g. 65535×65535 1-bit PNG) | `decode_guarded` checks `width * height * bpp <= max_allocation_bytes` from header **before** allocating pixel buffer; arithmetic in checked `u64` (`ERR_MEDIA_OVERFLOW`) |
| Animated GIF/WebP/APNG with 100k frames | Capped at `max_animation_frames` (default 1000) |
| PNG `iTXt`/`zTXt`/`iCCP` inflate bomb | inflate bounded by `max_decompressed_text` / `max_icc_bytes` -> `ERR_MEDIA_METADATA_TOO_LARGE` |
| EXIF orientation tag & GPS privacy | `ExifPrivacyScrubber` strips GPS/serial/camera IFDs while optionally preserving ICC color profile; orientation optionally kept so the image still displays upright |
| EXIF/TIFF IFD offset loops | visited-offset set; second visit -> `ERR_MEDIA_CORRUPT_STREAM` |
| MP4 `moov` with 4 GiB `stsz` count | table sizes validated against box length before allocation |
| Zero-width or zero-height image | Caller-supplied zero dimension (`frombytes`, `new`, resize target): `ERR_MEDIA_INVALID_PARAMETER`; zero dimension declared by a decoded file header: `ERR_MEDIA_CORRUPT_STREAM` (a recognised magic with an impossible header; never `ERR_MEDIA_INVALID_MAGIC`) |
| JPEG progressive scan bomb | scan count cap 200; coefficient buffer sized from SOF only |
| WAV with `data` size 0xFFFFFFFF (streamed) | treated as "until EOF" |
| WAV `fmt` tag extensible with unknown SubFormat | `ERR_MEDIA_UNSUPPORTED_CODEC` |
| Cancellation of an async encode | partial temp file is deleted; destination untouched (atomic rename only on success) |
| Concurrent decode of the same `ImageBuffer` frame | `seek_frame` is mutating operations; clone the buffer (O(1) copy-on-write plane) for parallel frames |

## 9.4 Cross-Language Equivalence Map

| Concept | Vetra (`$std::$file::media`) | C (`libpng` / `libjpeg` / `FFmpeg`) | C++ (`OpenCV` / `stb_image`) | Python (`Pillow` / `wave` / `PyAV`) | Rust (`image` / `hound` / `symphonia`) | Java (`ImageIO` / `JavaCV`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Image I/O & draw | `ImageBuffer`, `ImageDraw` | `libpng`, `libjpeg-turbo` | `cv::Mat`, `stbi_load` | `PIL.Image`, `PIL.ImageDraw` | `image::DynamicImage`, `imageproc` | `BufferedImage`, `ImageIO` |
| Colour management | `IccProfile`, `convert_profile` | `lcms2` | `cv::cvtColor` (no ICC) | `PIL.ImageCms` | `lcms2`, `moxcms` | `ICC_Profile`, `ColorConvertOp` |
| WAV / PCM audio | `WaveFileCodec` | `libsndfile` | `dr_wav` | `wave`, `soundfile` | `hound::WavReader` | `AudioSystem` |
| Tags | `AudioTagEditor` | `TagLib` | `TagLib` | `mutagen` | `lofty`, `id3` | `jaudiotagger` |
| Container demux | `MediaContainerReader` | `libavformat` | `FFmpeg` | `av.open` | `symphonia`, `mp4`, `matroska-demuxer` | `FFmpegFrameGrabber` |
| Resampling | `Resampler` | `libsamplerate`, `soxr` | `speexdsp` | `scipy.signal.resample_poly` | `rubato` | `javax.sound` (limited) |
| Loudness | `peak_rms_lufs` | `libebur128` | `libebur128` | `pyloudnorm` | `ebur128` | n/a |

Not provided: `PIL.ImageGrab`/`ImageShow` (windowing), GIL-based `Image.open` lazy-load semantics (decode is explicit and async), RAW camera formats (CR2/NEF/ARW/DNG-raw demosaic: out of scope, parse DNG as TIFF only), Java `ImageIO` service-provider plug-ins (codec registry is `CodecEngine`), FFmpeg filter graphs (`libavfilter`), lossy audio *encoders* in pure Vetra (MP3/AAC/Opus/Vorbis encode through `CodecEngine`).

## 9.5 Test & Benchmark Guidance

```vetra
$test: "image_bomb_limit_rejected_before_alloc" {
    $var: MediaDecodeLimits tiny <- MediaDecodeLimits {
        max_width_px: 100u32, max_height_px: 100u32,
        max_allocation_bytes: 40000u64, max_animation_frames: 10u32
    };
    assert_true($await ImageFile::decode_guarded("testdata/huge_4k.png", tiny).is_err());
}

$test: "png_signature_and_ihdr_probe" {
    $var: $buf[u8] head <- b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR\x00\x00\x00\x10\x00\x00\x00\x08\x08\x06\x00\x00\x00";
    $var: ImageHeaderProbe p <- ImageBuffer::probe_bytes(&head)?;
    assert_eq(p.format, ImageFormat::Png);
    assert_eq(p.width_px, 16u32);
    assert_eq(p.height_px, 8u32);
    assert_true(p.has_alpha);                      # colour type 6 = RGBA
}

$test: "wav_roundtrip_bit_exact_s16" {
    $var: $list[i16] src <- [0I16, 1I16, -1I16, 32767I16, -32768I16];
    $var: $list[f32] f <- $list[f32]::zeroed(5usize);
    PcmOps::i16_to_f32(&src, &mut f);
    $var: $list[i16] back <- $list[i16]::zeroed(5usize);
    PcmOps::f32_to_i16(&f, &mut back, DitherAudio::None);
    assert_eq(back, src);
}

$test: "exif_orientation_6_rotates_90cw" {
    $var: ImageBuffer img <- ImageBuffer::new(PixelFormat::Rgb8, (4u32, 2u32), [0u8, 0u8, 0u8, 255u8])?;
    $var: ImageBuffer r <- img.transpose(TransposeKind::Rotate270);       # EXIF 6 = rotate 90 CW to display = Pillow ROTATE_270
    assert_eq((r.width, r.height), (2u32, 4u32));
}

$test: "resampler_44100_to_48000_ratio" {
    $var: Resampler rs <- Resampler::new(44100u32, 48000u32, 1u16, ResampleQuality::High)?;   # ratio 160/147
    $var: $list[f32] input <- $list[f32]::zeroed(44100usize);
    $var: $list[f32] out <- $list[f32]::with_capacity(48100usize);
    $var: usize n <- rs.process(&input, &mut out);
    assert_true(n >= 47900usize && n <= 48000usize);        # filter delay withheld until flush
}

$bench: "simd_rgba_resize_1080p_to_720p" {
    $var: ImageBuffer img <- ImageBuffer::new(PixelFormat::Rgba8, (1920u32, 1080u32), [0u8, 0u8, 0u8, 255u8])?;
    $var: ImageBuffer _ <- img.resize((1280u32, 720u32), ResamplingKind::Lanczos)?;
}

$bench: "mp4_demux_1080p_packets_per_second" {
    $var: MediaContainerReader rd <- $await MediaContainerReader::open("testdata/1080p_h264.mp4", MediaDecodeLimits::default())?;
    $loop { $var: Option[MediaPacket] p <- $await rd.next_encoded_packet()?; if (p.is_none()) { $break; } }
}
```

## 9.6 Migration table

| Source idiom | Vetra |
| :--- | :--- |
| Python `Image.open(p); im.load()` | `$await ImageBuffer::decode_file(p, PixelFormat::Rgba8, max_pixels)?` |
| Python `Image.MAX_IMAGE_PIXELS = n` | `MediaDecodeLimits.max_allocation_bytes` (bytes, not pixels) |
| Python `im.thumbnail((w,h))` | `im.thumbnail((w, h), ResamplingKind::Lanczos)` |
| Python `wave.open(p, "rb").readframes(n)` | `$await WaveFileCodec::open_read(p)?` then `$await w.readframes(n)?` |
| Python `mutagen.File(p).tags` | `$await AudioTagEditor::open(p)?.tags()` |
| Rust `image::open(p)?` | `$await ImageBuffer::decode_file(...)?` |
| Rust `hound::WavReader::open(p)` | `WaveFileCodec::open_read` |
| C `png_read_info` + `png_get_image_width` | `ImageBuffer::probe_header_only` |
| C `avformat_open_input` + `av_read_frame` | `MediaContainerReader::open` + `next_encoded_packet` |
| Java `ImageIO.read(File)` | `ImageBuffer::decode_file` |


## Additional source libraries: image audio 3d (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `rawpy` | reads camera raw files | media formats module (raw image headers stubs) |

## Value container mapping

The container is the storage value format only (`docs/conventions/unified-value-container-format.md` section 15); external formats keep their bytes and are wrapped. Part `media_formats_container`.

| Value | Container form | Status |
| :--- | :--- | :--- |
| Image bytes (png, jpeg, wav, any container) | byte scalar run (domain 0 subtype 1) plus content hash address | Tier one, `mf_image_*` |
| Decoded pixels (RGB, 8 bit) | tensor of pixel domain 3 packed RGB subtype 2, dims h w 3 | Tier two, `mf_pixels_*`; other pixel subtypes remain |
| PCM samples (16 bit LPCM) | tensor of audio domain 4 subtype 0, dims frames channels | Tier two, `mf_pcm_*`; channel layout flags stay 0 (record helper writes tensor elements with flags 0), float and other widths remain |
