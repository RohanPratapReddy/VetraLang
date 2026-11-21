$lang: 1;
# corrupt : truncation at every length and a flipped bit at every position of one small valid stream per codec. For each stream the unit prints how many
# variants decode to the original bytes (same), fail with a registered error (err) or decode to different bytes without an error (diff, must be zero for every codec with a
# checksum). gen.sh counts `same` with the host tool (gzip, pigz, zstd, xz, bzip2) on the same variants; generated from corrupt.tpl, do not edit.
$import: $ck::ckit;
$import: $sc::compress::flate::zlib_gzip;
$import: $sc::compress::block::lz_four;
$import: $sc::compress::block::snappy;
$import: $sc::compress::lzma::xz;
$import: $sc::compress::bzip_two::decoder;
$import: $sc::compress::zstd::decoder;
$import: $sc::compress::vlz::decoder;
@@DECODE@@
$buf[uint8:4096] cs_orig;
$buf[uint8:4096] cs_var;
$buf[uint8:4096] cs_ref;
$fn:"sweep"(str name, str hex, uint64 codec) {
    $var: uint64 n <- ck_unhex(hex, cs_orig[0:4096]);
    $var: uint64 ref_len <- 0;
    $var: uint64 ol <- 0;
    $var: uint64 same <- 0;
    $var: uint64 err <- 0;
    $var: uint64 diff <- 0;
    $var: uint64 bad <- 0;
    $var: uint64 i <- 0;
    $var: uint64 b <- 0;
    $var: uint64 k <- 0;
    $var: int64 st <- 0;
    st <- dec(codec, cs_orig[0:n], &ref_len);
    $if (st != 0) { tk_str(name); tk_str(" reference stream does not decode"); tk_nl(); $ret; }
    k <- 0;
    $while (k < ref_len) { cs_ref[k] <- dz_out[k]; k += 1; }
    # truncations
    i <- 0;
    $while (i < n) {
        st <- dec(codec, cs_orig[0:i], &ol);
        $if (!known(st)) { bad += 1; }
        $if (st != 0) { err += 1; } $else $if (ol == ref_len && ck_same(dz_out[0:ol], cs_ref[0:ref_len])) { same += 1; } $else { diff += 1; }
        i += 1;
    }
    tk_str(name); tk_str(" prefixes "); tk_u64(n); tk_str(" same "); tk_u64(same); tk_str(" err "); tk_u64(err); tk_str(" diff "); tk_u64(diff); tk_str(" bad "); tk_u64(bad); tk_nl();
    same <- 0; err <- 0; diff <- 0; bad <- 0;
    i <- 0;
    $while (i < n) {
        b <- 0;
        $while (b < 8) {
            k <- 0;
            $while (k < n) { cs_var[k] <- cs_orig[k]; k += 1; }
            cs_var[i] <- (cs_var[i] ^ (1 <&s b)) as uint8;
            st <- dec(codec, cs_var[0:n], &ol);
            $if (!known(st)) { bad += 1; }
            $if (st != 0) { err += 1; } $else $if (ol == ref_len && ck_same(dz_out[0:ol], cs_ref[0:ref_len])) { same += 1; } $else { diff += 1; }
            b += 1;
        }
        i += 1;
    }
    tk_str(name); tk_str(" flips "); tk_u64(n * 8); tk_str(" same "); tk_u64(same); tk_str(" err "); tk_u64(err); tk_str(" diff "); tk_u64(diff); tk_str(" bad "); tk_u64(bad); tk_nl();
    $ret;
}
$fn:"main"() -> int64 {
    tk_init();
@@ROWS@@
    $ret tk_finish();
}
