# shared body of the corruption and fuzz units: one decode entry for every codec of the module (codec ids as in gen.sh)
$static: CompLzma dz_lz;
$static: CompBz dz_bz;
$static: CompZstd dz_zs;
$static: CompLzma dz_vm;
$buf[uint8:8192] dz_out;
$fn:"dec"(uint64 codec, &[uint8] src, &uint64 ol) -> int64 {
    $var: uint64 ie <- 0;
    $var: int64 st <- 0;
    *ol <- 0;
    $if (codec == 1) { st <- compress_gzip_decompress(src, dz_out[0:8192], 8192, ol); }
    $if (codec == 2) { st <- compress_zlib_decompress(src, dz_out[0:8192], "", 8192, &ie, ol); }
    $if (codec == 3) { st <- compress_lz4_frame_decompress(src, dz_out[0:8192], "", 8192, ol); }
    $if (codec == 6) { st <- compress_snappy_uncompress_framed(src, dz_out[0:8192], 8192, ol); }
    $if (codec == 7) { st <- compress_xz_decompress(&dz_lz, src, dz_out[0:8192], 8192, 0, ol); }
    $if (codec == 9) { st <- compress_bzip_two_decompress(&dz_bz, src, dz_out[0:8192], 8192, ol); }
    $if (codec == 10) { st <- compress_zstd_decompress(&dz_zs, src, dz_out[0:8192], 8192, ol); }
    $if (codec == 11) { st <- compress_vlz_decode(&dz_vm, src, dz_out[0:8192], "", 0, &ie, ol); }
    $ret st;
}
$fn:"known"(int64 st) -> bool {
    $ret st == 0 || (st >= 8860 && st <= 8869);
}
