# STANDARD COMPRESSION & STREAMING ARCHIVES LIBRARY ($std::compress)

- **NOTE**: This specification defines the complete Standard Compression & Archives Library (`$std::compress`, aliased as `$std::archive`). It provides ultra-fast streaming codecs (LZ4, Zstandard, DEFLATE, Snappy, Brotli) and archive formats (Tar, Zip).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::compress` provides both high-ratio and ultra-low-latency streaming codecs:

| Sub-Namespace | Core Algorithms | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::compress::lz4`** | Ultra-fast block and streaming compression (multi-GB/s per core) | `$vmem.$tier0_cache` |
| **`$std::compress::zstd`** | High-ratio compression combining finite state entropy (tANS) and LZ77 | `$vmem.$tier2_dram` |
| **`$std::compress::deflate`**| RFC 1951 DEFLATE & Gzip web/archive compatibility | `$vmem.$tier2_dram` |
| **`$std::compress::snappy`** | Google byte-oriented fast database streaming compression | `$vmem.$tier0_cache` |
| **`$std::compress::brotli`** | Asymmetric high-density text & web dictionary compression | `$vmem.$tier2_dram` |
| **`$std::compress::archive`**| Tar (POSIX ustar) streaming reader/writer and Zip container parser | `$vmem.$tier5_storage` |

---

# 2. STREAMING CODEC INTERFACES ($std::compress::stream)

All compression algorithms implement zero-copy stream interfaces:

```vetra
$struct: CompressionConfig {
    i32 compression_level;          # 1 (fastest) to 22 (ultra)
    u32 window_log_size;            # LZ77 sliding window bit width (e.g., 10 to 31)
    bool use_dictionary;            # Custom pre-trained dictionary enabled
    *const u8 dictionary_ptr;
    u64 dictionary_size;
}

$struct: CompressionMetrics {
    u64 uncompressed_bytes;
    u64 compressed_bytes;
    f64 compression_ratio;
    u64 elapsed_nanoseconds;
}

$interface: CompressStream {
    $fn:"write_chunk"(&$buf[u8] uncompressed_chunk) -> Result<u64, string>;
    $fn:"flush"() -> Result<void, string>;
    $fn:"finish"() -> Result<CompressionMetrics, string>;
}

$interface: DecompressStream {
    $fn:"read_chunk"(&mut $buf[u8] output_buffer) -> Result<u64, string>;
}
```

---

# 3. HIGH-SPEED ALGORITHM ENGINES ($std::compress::*)

## 1. LZ4 Real-Time Codec (`Lz4Codec`)
Optimized for real-time memory buses and network packet streams:
```vetra
$class: "Lz4Codec" {
    $fn:"compress"(mut $buf[u8] src, mut $buf[u8] dst) -> Result<u64, string>;
    $fn:"decompress"(mut $buf[u8] src, mut $buf[u8] dst) -> Result<u64, string>;
    $fn:"compress_stream"($std::io::Writer sink) -> CompressStream;
}
```

## 2. Zstandard Adaptive Entropy Codec (`ZstdCodec`)
Combines LZ77 sliding matches with asymmetric numeral systems (tANS):
```vetra
$class: "ZstdCodec" {
    $fn:"new"(CompressionConfig config) -> ZstdCodec;
    $fn:"compress"(&$buf[u8] src, &mut $buf[u8] dst) -> Result<u64, string>;
    $fn:"decompress"(&$buf[u8] src, &mut $buf[u8] dst) -> Result<u64, string>;
    $fn:"train_dictionary"($list<&$buf[u8]> samples, u64 dict_size) -> Result<$buf[u8], string>;
}
```

---

## 3. RFC 1951 DEFLATE / Gzip, Google Snappy & Brotli Codecs (`$std::compress::deflate`, `snappy`, `brotli`)
Implements the `deflate`, `snappy`, and `brotli` sub-namespaces promised in Section 1:
```vetra
$class: "DeflateCodec" {
    $fn:"compress_gzip"(&$buf[u8] src, u8 level) -> Result<$buf[u8], string>;
    $fn:"decompress_gzip"(&$buf[u8] src) -> Result<$buf[u8], string>;
}

$class: "SnappyCodec" {
    $fn:"compress_framed"(&$buf[u8] src) -> Result<$buf[u8], string>;
    $fn:"uncompress_framed"(&$buf[u8] src) -> Result<$buf[u8], string>;
    $fn:"max_compressed_length"(u64 source_bytes) -> u64;
}

$class: "BrotliCodec" {
    $fn:"compress_web"(&$buf[u8] src, u32 quality, u32 lgwin) -> Result<$buf[u8], string>;
    $fn:"decompress_web"(&$buf[u8] src) -> Result<$buf[u8], string>;
}
```

---

# 4. ARCHIVE FORMATS ($std::compress::archive)

## 1. Tar Archive Streamer (`TarArchive`)
```vetra
$struct: ArchiveEntry {
    string path;
    u64 file_size;
    u32 file_mode;
    u64 modified_timestamp;
    bool is_directory;
}

$class: "TarArchive" {
    $fn:"create"($std::io::Writer output_stream) -> TarArchive;
    $fn:"append_file"(string archive_path, &$buf[u8] content) -> Result<void, string>;
    $fn:"extract_all"(string destination_directory) -> Result<u64, string>;
}

$class: "ZipArchive" {
    $fn:"open_central_directory"(&$buf[u8] zip_bytes) -> Result<ZipArchive, string>;
    $fn:"list_entries"() -> $list<ArchiveEntry>;
    $fn:"extract_entry"(string name) -> Result<$buf[u8], string>;
}
```

---

# 5. FORMAL STATE MACHINE: STREAMING COMPRESSION PIPELINE ($stmac)

The progressive block compression lifecycle is modeled by **`compression_stream_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_comp_init {
    $id: 0;
    $name: "COMPRESSION_INITIALIZED";
    $desc: "Codec instantiated, sliding window and level parameters set";
}

$struct: $state_comp_dict_primed {
    $id: 1;
    $name: "DICTIONARY_PRIMED";
    $desc: "Pre-trained entropy dictionary loaded into fast L1 cache";
}

$struct: $state_comp_block_compressing {
    $id: 2;
    $name: "BLOCK_COMPRESSING";
    $desc: "Active LZ77 match finder and Huffman/tANS entropy encoding";
}

$struct: $state_comp_entropy_flushing {
    $id: 3;
    $name: "ENTROPY_FLUSHING";
    $desc: "Flushing remaining bitstream buffer to underlying I/O writer";
}

$struct: $state_comp_trailer_emitted {
    $id: 4;
    $name: "TRAILER_EMITTED";
    $desc: "Frame end-mark and checksum written; metrics finalized";
}

$struct: $state_comp_error {
    $id: 5;
    $name: "COMPRESSION_ERROR";
    $desc: "Corrupted input stream, checksum mismatch, or buffer overrun";
}

# State machine declaration
$stmac: ($name <- "compression_stream_fsm"; $model <- "compression-codec") {
    $current_state: &$state_comp_init;

    $transition: ($from <- &$state_comp_init, $to <- &$state_comp_dict_primed, $guard <- (has_dictionary == true)) {
        $current_state <- &$state_comp_dict_primed;
    }

    $transition: ($from <- &$state_comp_init, $to <- &$state_comp_block_compressing, $guard <- (has_dictionary == false)) {
        $current_state <- &$state_comp_block_compressing;
    }

    $transition: ($from <- &$state_comp_dict_primed, $to <- &$state_comp_block_compressing, $guard <- (data_arrived == true)) {
        $current_state <- &$state_comp_block_compressing;
    }

    $transition: ($from <- &$state_comp_block_compressing, $to <- &$state_comp_entropy_flushing, $guard <- (stream_finished == true)) {
        $current_state <- &$state_comp_entropy_flushing;
    }

    $transition: ($from <- &$state_comp_entropy_flushing, $to <- &$state_comp_trailer_emitted, $guard <- (checksum_written == true)) {
        $current_state <- &$state_comp_trailer_emitted;
    }

    $transition: ($from <- &$state_comp_block_compressing, $to <- &$state_comp_error, $guard <- (corrupted_data == true)) {
        $current_state <- &$state_comp_error;
    }
}
```

---

# 6. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        Lz4Codec,
        ZstdCodec,
        DeflateCodec,
        SnappyCodec,
        BrotliCodec,
        TarArchive,
        ZipArchive
    };
    $struct: {
        CompressionConfig,
        CompressionMetrics,
        ArchiveEntry,
        $state_comp_init,
        $state_comp_dict_primed,
        $state_comp_block_compressing,
        $state_comp_entropy_flushing,
        $state_comp_trailer_emitted,
        $state_comp_error
    };
    $stmac: {
        compression_stream_fsm
    }
}
```

---

# 7. PRACTICAL INGESTION & USAGE EXAMPLES

## 1. Real-Time LZ4 Payload Compression
```vetra
at $env:$path::$default <- "std.compress" get { "Lz4Codec" }

$fn:"compress_network_packet"(mut $buf[u8] packet_data) -> $buf[u8] {
    $var: $buf[u8] out_buf <- $buf[u8].new(packet_data.len());
    $var: Result<u64, string> res <- Lz4Codec.compress(packet_data, out_buf);

    $match (res) {
        Ok(compressed_len) -> {
            $std::io::println("Compressed from {packet_data.len()} to {compressed_len} bytes");
            ret out_buf.slice(0, compressed_len);
        },
        Err(err) -> {
            $std::io::println("LZ4 compression failed: {err}");
            ret packet_data;
        }
    }
}
```
