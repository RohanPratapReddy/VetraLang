$lang: 1;
# fuzz : fixed seed mutations (byte replaced, byte inserted, byte deleted, tail truncated, block duplicated) of one valid stream per codec, 400 variants each. Every
# variant must end without a trap and with status 0 or a registered CompressError, and a successful decode must stay inside the 8192 byte destination. Generated from
# fuzz.tpl by gen.sh, do not edit.
$import: $ck::ckit;
$import: $sc::compress::flate::zlib_gzip;
$import: $sc::compress::block::lz_four;
$import: $sc::compress::block::snappy;
$import: $sc::compress::lzma::xz;
$import: $sc::compress::bzip_two::decoder;
$import: $sc::compress::zstd::decoder;
$import: $sc::compress::vlz::decoder;
@@DECODE@@
$buf[uint8:4096] fz_orig;
$buf[uint8:4096] fz_var;
$fn:"fuzz"(str name, str hex, uint64 codec) {
    $var: uint64 n <- ck_unhex(hex, fz_orig[0:4096]);
    $var: uint64 x <- 777;
    $var: uint64 it <- 0;
    $var: uint64 m <- 0;
    $var: uint64 pos <- 0;
    $var: uint64 kind <- 0;
    $var: uint64 k <- 0;
    $var: uint64 ol <- 0;
    $var: uint64 bad <- 0;
    $var: uint64 oks <- 0;
    $var: int64 st <- 0;
    $while (it < 400) {
        x <- ck_lcg(x); pos <- (x >&s 8) % n;
        x <- ck_lcg(x); kind <- (x >&s 16) % 5;
        k <- 0;
        $while (k < n) { fz_var[k] <- fz_orig[k]; k += 1; }
        m <- n;
        $if (kind == 0) {
            x <- ck_lcg(x); fz_var[pos] <- (x >&s 24) as uint8;
        } $else $if (kind == 1) {
            k <- m;
            $while (k > pos) { fz_var[k] <- fz_var[k - 1]; k -= 1; }
            x <- ck_lcg(x); fz_var[pos] <- (x >&s 24) as uint8;
            m += 1;
        } $else $if (kind == 2) {
            k <- pos;
            $while (k + 1 < m) { fz_var[k] <- fz_var[k + 1]; k += 1; }
            m -= 1;
        } $else $if (kind == 3) {
            m <- pos;
        } $else {
            k <- 0;
            $while (k < 16 && pos + k < n && m + k < 4096) { fz_var[m + k] <- fz_orig[pos + k]; k += 1; }
            m += k;
        }
        st <- dec(codec, fz_var[0:m], &ol);
        $if (!known(st) || ol > 8192) { bad += 1; }
        $if (st == 0) { oks += 1; }
        it += 1;
    }
    tk_str(name); tk_str(" variants 400 bad "); tk_u64(bad); tk_nl();
    $ret;
}
$fn:"main"() -> int64 {
    tk_init();
@@ROWS@@
    $ret tk_finish();
}
