# IMAGE, AUDIO & VIDEO MEDIA CONTAINER FILES LIBRARY ($std:$file:media)

- **NOTE**: This specification defines the complete **Raster Image, Audio & Video Media Container File Handling Standard Library** (`$std:$file:media`, `$default` scope), covering `.png`, `.jpg`/`.jpeg`, `.webp`, `.avif`, `.gif`, `.bmp`, `.tiff` images (pixel buffers, animated frames, EXIF/XMP/IPTC/ICC metadata & privacy-safe GPS stripping), `.wav`, `.flac`, `.mp3` (ID3v2) audio streams, and `.mp4`/`.mkv` ISO-BMFF/Matroska container demuxing/remuxing without buffering multi-gigabyte video files into RAM, serving directly as the export codec backend for [`$std::graphics`](std-graphics-library.md) (`FrameBufferHdr` renders and animation clips) and pairing with [`$std::transforms`](std-transforms-library.md) (`DCT`, `MDCT`, `DWT` codec primitives) and [`$std::signals`](std-signals-library.md) (`IIR`/`FIR` audio filters, resampling & Welch spectrum analysis).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | Formats Covered | Hardware / `$vmem` Affinity |
| :--- | :--- | :--- |
| **`$std:$file:media::image`** | `.png`, `.jpg`, `.webp`, `.avif`, `.gif`, `.bmp`, `.tiff` (`RGBA8`, `RGB8`, `F16`) | `$vmem.$tier2_dram` / `$tier1_vram` |
| **`$std:$file:media::meta`** | EXIF, XMP, IPTC, ICC color profiles, ID3v2 tags, privacy metadata scrubber | `$vmem.$tier0_cache` |
| **`$std:$file:media::audio`** | `.wav` (RIFF PCM/IEEE float), `.flac`, `.mp3`, `.ogg` frame streaming | `$vmem.$tier0_cache` (DMA ring) |
| **`$std:$file:media::video`** | `.mp4` (ISO-BMFF `ftyp`/`moov`/`mdat` atoms), `.mkv` chunked streaming demux/remux | `$vmem.$tier5_storage` -> `$tier2_dram` |

---

# 2. IMAGE CODECS, METADATA SCRUBBING, AUDIO & MP4 CONTAINER DEMUXING (`$std:$file:media`)

```vetra
$enum: PixelFormat : uint8 { Gray8 = 0, Rgb8 = 1, Rgba8 = 2, RgbaF16 = 3 }
$enum: ImageFormat : uint8 { Png = 0, Jpeg = 1, WebP = 2, Avif = 3, Gif = 4, Bmp = 5, Tiff = 6 }

$struct: ImageHeaderProbe {
    $field: ImageFormat format;
    $field: uint32 width_px;
    $field: uint32 height_px;
    $field: uint32 frame_count;
    $field: bool has_alpha;
    $field: bool has_exif_gps;
}

$cls: ($name <- "ImageBuffer") {
    $attr: width: uint32;
    $attr: height: uint32;
    $attr: fmt: PixelFormat;

    $static $method: "probe_header_only"(str path) -> Result[ImageHeaderProbe, FileFormatError];  # O(1) header check blocks 100MP decompression bombs
    $static $method: "decode_file"(str path, PixelFormat target_fmt, uint64 max_pixels) -> Result[ImageBuffer, FileFormatError];
    $method: "encode_file"(str out_path, ImageFormat fmt, uint8 quality_1_to_100, bool strip_exif_pii) -> Result[void, SystemError];
}

$cls: ($name <- "AudioStreamReader") {
    $attr: sample_rate_hz: uint32;
    $attr: channels: uint16;
    $static $method: "open"(str path) -> Result[AudioStreamReader, FileFormatError];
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
    $enum:   { PixelFormat, ImageFormat },
    $struct: { ImageHeaderProbe, $state_med_magic_probed, $state_med_moov_indexed, $state_med_bomb_aborted, $state_med_pkt_streaming, $state_med_eos_closed },
    $obj:    { ImageBuffer, AudioStreamReader, MediaContainerReader },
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
