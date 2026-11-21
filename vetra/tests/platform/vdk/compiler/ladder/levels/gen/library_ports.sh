#!/bin/sh
# gen/library_ports.sh : writes the cases of the categories library_hashes, library_strings and library_memory (flat files in
# cases/<category>/, committed). Expected values come from the host sha256sum, printf, od and awk (u64.awk, library_ports.awk), never from a
# compiler. Usage: sh library_ports.sh [CASEDIR]  (default ../cases)   REGEN_CHECK=1: regenerate into a scratch directory, fail when
# the committed files differ.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
ARITH=$HERE/../../../../seed/arith/u_sixty_four.awk
OUT=${1:-$HERE/../cases}
if [ -n "${REGEN_CHECK:-}" ]; then
    SCR=$(mktemp -d "${TMPDIR:-/tmp}/genlib.XXXXXX") || exit 99
    trap 'rm -rf "$SCR"' EXIT
    mkdir -p "$SCR/library_hashes" "$SCR/library_strings" "$SCR/library_memory"
    REGEN_CHECK= sh "$0" "$SCR" || exit 1
    for c in library_hashes library_strings library_memory; do
        for f in "$SCR/$c"/*; do cmp -s "$f" "$OUT/$c/$(basename "$f")" || { echo "gen/library_ports.sh: $c/$(basename "$f") differs" >&2; exit 1; }; done
    done
    exit 0
fi
# AW [-v var=value ...] 'BEGIN program' : runs the program with u64.awk and library_ports.awk
AW() {
    for last; do :; done
    printf '%s\n' "$last" > "$T/prog.awk"
    aw_n=$(($# - 1)); aw_i=0
    while [ $aw_i -lt $aw_n ]; do set -- "$@" "$1"; shift; aw_i=$((aw_i + 1)); done
    shift
    awk -f "$ARITH" -f "$HERE/library_ports.awk" -f "$T/prog.awk" "$@" /dev/null
}

# the common part of every program: the imports, the output helpers, the pattern buffer
PRE='$import: $bt::hash;
$import: $bt::str;
$import: $bt::mem;

$buf[uint8:4096] t_msg;
$buf[uint8:4096] t_region;
$buf[uint8:64] t_records;

$fn:"t_emit"(str s) {
    $sys_write(1, s.ptr, s.len);
    $ret;
}

$fn:"t_line"(str s) {
    t_emit(s);
    t_emit("\n");
    $ret;
}

$fn:"t_fill"(uint64 n) {
    $var: uint64 i <- 0;
    $while (i < n) {
        t_msg[i] <- ((i * 31 + 7) & 255) as uint8;
        i += 1;
    }
    $ret;
}

$fn:"t_hex_digest"(str data) {
    $var: Arr[uint8:32] d;
    $var: Arr[uint8:64] h;
    hash_sha256(data, &d);
    str_hex_encode(d[0:32], h[0:64]);
    t_line(h[0:64]);
    $ret;
}

$fn:"t_hex64"(uint64 v) {
    $var: Arr[uint8:16] h;
    $var: str digits <- "0123456789abcdef";
    $var: uint64 i <- 0;
    $while (i < 16) {
        h[i] <- digits[(v >&s (60 - i * 4)) & 15];
        i += 1;
    }
    t_line(h[0:16]);
    $ret;
}

$fn:"t_dec"(uint64 v) {
    $var: Arr[uint8:24] b;
    $var: uint64 n <- str_u64_to_dec(b[0:24], v);
    t_line(b[0:n]);
    $ret;
}

$fn:"t_sdec"(int64 v) {
    $var: Arr[uint8:24] b;
    $var: uint64 n <- str_i64_to_dec(b[0:24], v);
    t_line(b[0:n]);
    $ret;
}

$fn:"t_hex_bytes"(str s) {
    $var: Arr[uint8:512] h;
    $var: uint64 n <- str_hex_encode(s, h[0:512]);
    t_line(h[0:n]);
    $ret;
}

$fn:"t_off"(&uint8 p) {
    $if ((p as uint64) == 0) {
        t_line("null");
        $ret;
    }
    t_dec((p as uint64) - (t_region as uint64));
    $ret;
}
'

# put CAT NAME : the program is read from stdin (main part appended to PRE); EXP is the file with the expected output
# mkcase CAT NAME EXPFILE [RC [ERRFILE]] with the main part on stdin
mkcase() {
    cat=$1; name=$2; exp=$3; rc=${4:-}; errf=${5:-}
    d=$OUT/$cat
    mkdir -p "$d"
    { printf '%s\n' "$PRE"; cat; } > "$d/$name.vtra"
    printf '%s\n' '--root bt=../../../../../../../../platform/vdk/lib' > "$d/$name.flags"
    cp "$exp" "$d/$name.out"
    [ -n "$rc" ] && printf '%s\n' "$rc" > "$d/$name.rc"
    [ -n "$errf" ] && cp "$errf" "$d/$name.err"
    return 0
}
T=$(mktemp -d "${TMPDIR:-/tmp}/genlibw.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
mkdir -p "$OUT/library_hashes" "$OUT/library_strings" "$OUT/library_memory"
printf 'vetra: runtime trap (bounds)\n' > "$T/trap.err"

# pattern bytes of length n as a file
patfile2() { f=$(awk -v n="$1" 'BEGIN { s = ""; for (i = 0; i < n; i++) s = s sprintf("\\%03o", (i * 31 + 7) % 256); printf "%s", s }'); printf "$f" > "$2"; }
shaof() { sha256sum "$1" | cut -d' ' -f1; }
shastr() { printf '%s' "$1" | sha256sum | cut -d' ' -f1; }

# ---------------------------------------------------------------- library_hashes
H=library_hashes
# published and host vectors of SHA-256 over literal strings
i=0
for s in "" "a" "abc" "message digest" "abcdefghijklmnopqrstuvwxyz" "The quick brown fox jumps over the lazy dog" "The quick brown fox jumps over the lazy dog." \
         "abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq" \
         "abcdefghbcdefghicdefghijdefghijkefghijklfghijklmghijklmnhijklmnoijklmnopjklmnopqklmnopqrlmnopqrsmnopqrstnopqrstu"; do
    i=$((i + 1))
    case $i in 1) nm=sha_of_the_empty_string;; 2) nm=sha_of_one_letter;; 3) nm=sha_of_abc_published;; 4) nm=sha_of_message_digest;; 5) nm=sha_of_the_alphabet;; 6) nm=sha_of_the_fox_sentence;; 7) nm=sha_of_the_fox_sentence_with_a_dot;; 8) nm=sha_of_the_four_four_eight_bit_message;; 9) nm=sha_of_the_eight_nine_six_bit_message;; esac
    shastr "$s" > "$T/e"
    mkcase $H "$nm" "$T/e" <<EOF
\$fn:"main"() -> int64 {
    t_hex_digest("$s");
    \$ret 0;
}
EOF
done
# boundary lengths of the padding
for n in 0 1 54 55 56 57 63 64 65 119 120 121 127 128 129 191 192 193 255 256 1000 4096; do
    patfile2 $n "$T/m"; shaof "$T/m" > "$T/e"
    mkcase $H "sha_of_pattern_of_length_$n" "$T/e" <<EOF
\$fn:"main"() -> int64 {
    t_fill($n);
    t_hex_digest(t_msg[0:$n]);
    \$ret 0;
}
EOF
done
# every length from 0 to 200
: > "$T/e"; n=0
while [ $n -le 200 ]; do patfile2 $n "$T/m"; shaof "$T/m" >> "$T/e"; n=$((n + 1)); done
mkcase $H sha_of_every_length_from_zero_to_two_hundred "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    $var: uint64 n <- 0;
    $while (n <= 200) {
        t_fill(n);
        t_hex_digest(t_msg[0:n]);
        n += 1;
    }
    $ret 0;
}
EOF
# digest bytes are written to the whole 32 byte array and nothing past it
shastr abc > "$T/e0"; { cat "$T/e0"; echo ok; } > "$T/e"
mkcase $H sha_writes_exactly_thirty_two_bytes "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    $var: Arr[uint8:40] area;
    $var: Arr[uint8:64] h;
    $var: Arr[uint8:32] d;
    $var: uint64 i <- 0;
    $while (i < 40) {
        area[i] <- 0xA5;
        i += 1;
    }
    hash_sha256("abc", &d);
    str_hex_encode(d[0:32], h[0:64]);
    t_line(h[0:64]);
    i <- 0;
    $while (i < 40) {
        $if (area[i] != 0xA5) {
            t_line("area touched");
            $ret 1;
        }
        i += 1;
    }
    t_line("ok");
    $ret 0;
}
EOF
# two digests in a row (the module state is reset by every call)
{ shastr abc; shastr ""; shastr abc; } > "$T/e"
mkcase $H sha_state_is_reset_between_calls "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    t_hex_digest("abc");
    t_hex_digest("");
    t_hex_digest("abc");
    $ret 0;
}
EOF
# a sub-slice and a slice of a buffer hash like the bytes they cover
patfile2 100 "$T/m"; dd if="$T/m" bs=1 skip=10 count=50 2>/dev/null > "$T/m2"; shaof "$T/m2" > "$T/e"
mkcase $H sha_of_a_slice_inside_a_buffer "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    t_fill(100);
    t_hex_digest(t_msg[10:60]);
    $ret 0;
}
EOF
# FNV-1a vectors
fnvcase() { # name literal
    nm=$1; lit=$2
    AW -v S="$lit" 'BEGIN { print fnv64("s", S, length(S)) }' > "$T/e"
    mkcase $H "$nm" "$T/e" <<EOF
\$fn:"main"() -> int64 {
    t_hex64(hash_fnv1a64("$lit"));
    \$ret 0;
}
EOF
}
fnvcase fnv_six_four_of_the_empty_string ""
fnvcase fnv_six_four_of_a_published "a"
fnvcase fnv_six_four_of_foobar_published "foobar"
fnvcase fnv_six_four_of_two_letters "ab"
fnvcase fnv_six_four_of_the_fox_sentence "The quick brown fox jumps over the lazy dog"
fnvcase fnv_six_four_of_digits "0123456789"
for n in 1 7 8 9 64 255 4096; do
    AW -v N=$n 'BEGIN { print fnv64("p", "", N) }' > "$T/e"
    mkcase $H "fnv64_of_pattern_of_length_$n" "$T/e" <<EOF
\$fn:"main"() -> int64 {
    t_fill($n);
    t_hex64(hash_fnv1a64(t_msg[0:$n]));
    \$ret 0;
}
EOF
done
for lit in "" "a" "foobar" "The quick brown fox jumps over the lazy dog"; do
    case $lit in "") nm=empty;; a) nm=a;; foobar) nm=foobar;; *) nm=fox;; esac
    AW -v S="$lit" 'BEGIN { print fnv32("s", S, length(S)) }' > "$T/e"
    mkcase $H "fnv32_of_$nm" "$T/e" <<EOF
\$fn:"main"() -> int64 {
    t_hex64(hash_fnv1a32("$lit") as uint64);
    \$ret 0;
}
EOF
done
for n in 5 64 1000; do
    AW -v N=$n 'BEGIN { print fnv32("p", "", N) }' > "$T/e"
    mkcase $H "fnv32_of_pattern_of_length_$n" "$T/e" <<EOF
\$fn:"main"() -> int64 {
    t_fill($n);
    t_hex64(hash_fnv1a32(t_msg[0:$n]) as uint64);
    \$ret 0;
}
EOF
done
# the update form against one-shot hashing over every split point of 70 bytes
AW 'BEGIN { print 0; print fnv64("p", "", 70) }' > "$T/e"
mkcase $H fnv_six_four_update_equals_one_shot_at_every_split_point "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    $var: uint64 split <- 0;
    $var: uint64 bad <- 0;
    $var: uint64 whole <- 0;
    $var: uint64 state <- 0;
    t_fill(70);
    whole <- hash_fnv1a64(t_msg[0:70]);
    $while (split <= 70) {
        state <- hash_fnv1a64_update(hash_fnv1a64(t_msg[0:split]), t_msg[split:70]);
        $if (state != whole) {
            bad += 1;
        }
        split += 1;
    }
    t_dec(bad);
    t_hex64(whole);
    $ret 0;
}
EOF
# update from the initial state, and chained updates of single bytes
AW 'BEGIN { print fnv64("p", "", 40) }' > "$T/e"
mkcase $H fnv_six_four_update_from_the_offset_basis_and_byte_by_byte "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    $var: uint64 h <- 0xCBF29CE484222325;
    $var: uint64 i <- 0;
    t_fill(40);
    $while (i < 40) {
        h <- hash_fnv1a64_update(h, t_msg[i:i + 1]);
        i += 1;
    }
    t_hex64(h);
    $ret 0;
}
EOF
# hash values with all byte values 0 .. 255 in one buffer (including NUL and 0xFF)
AW 'BEGIN { h = "cbf29ce484222325"; for (i = 0; i < 256; i++) h = u_mul(u_xor(h, u_from(i)), "00000100000001b3"); print h }' > "$T/e"
mkcase $H fnv_six_four_of_every_byte_value "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    $var: uint64 i <- 0;
    $while (i < 256) {
        t_msg[i] <- i as uint8;
        i += 1;
    }
    t_hex64(hash_fnv1a64(t_msg[0:256]));
    $ret 0;
}
EOF
awk 'BEGIN { for (i = 0; i < 256; i++) printf "\\%03o", i }' > "$T/f"; f=$(cat "$T/f"); printf "$f" > "$T/all"; shaof "$T/all" > "$T/e"
mkcase $H sha_of_every_byte_value "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    $var: uint64 i <- 0;
    $while (i < 256) {
        t_msg[i] <- i as uint8;
        i += 1;
    }
    t_hex_digest(t_msg[0:256]);
    $ret 0;
}
EOF

# ---------------------------------------------------------------- library_strings
S=library_strings
# decimal conversion of unsigned values (hex literal in the program, decimal text from the awk model)
for hx in 0 1 9 a 63 64 3e7 ffffffff 100000000 20000000000000 7fffffffffffffff 8000000000000000 ffffffffffffffff ab54a98ceb1f0ad2; do
    AW -v H="$(printf '%016s' "$hx" | tr ' ' 0)" 'BEGIN { d = u_udec(H); print length(d); print d }' > "$T/e"
    mkcase $S "u64_to_dec_of_0x$hx" "$T/e" <<EOF
\$fn:"main"() -> int64 {
    \$var: Arr[uint8:24] b;
    \$var: uint64 n <- str_u64_to_dec(b[0:24], 0x$hx);
    t_dec(n);
    t_line(b[0:n]);
    \$ret 0;
}
EOF
done
# decimal conversion of signed values (expression text, expected text)
sdec() { # name expr expected
    printf '%s\n%s\n' "${#3}" "$3" > "$T/e"
    mkcase $S "$1" "$T/e" <<EOF
\$fn:"main"() -> int64 {
    \$var: Arr[uint8:24] b;
    \$var: uint64 n <- str_i64_to_dec(b[0:24], $2);
    t_dec(n);
    t_line(b[0:n]);
    \$ret 0;
}
EOF
}
sdec i_six_four_to_dec_of_zero 0 0
sdec i_six_four_to_dec_of_one 1 1
sdec i_six_four_to_dec_of_minus_one -1 -1
sdec i_six_four_to_dec_of_forty_two 42 42
sdec i_six_four_to_dec_of_minus_forty_two -42 -42
sdec i_six_four_to_dec_of_the_maximum 0x7FFFFFFFFFFFFFFF 9223372036854775807
sdec i_six_four_to_dec_of_the_minimum "0x8000000000000000 as int64" -9223372036854775808
sdec i_six_four_to_dec_of_minus_the_maximum -9223372036854775807 -9223372036854775807
sdec i_six_four_to_dec_of_minus_ten -10 -10
# round trips over generated values
for seed in 11 12; do
    AW -v SEED=$seed 'BEGIN { u_seed(SEED); for (i = 0; i < 24; i++) { v = u_rand(); if (i % 3 == 0) v = u_shr(v, 32); if (i % 3 == 1) v = u_shr(v, 48); calls = calls "    t_rt(0x" v ");\n"; exps = exps u_udec(v) "\n" } printf "%s", calls > "'"$T"'/calls"; printf "%s", exps }' > "$T/e"
    { cat <<'EOF'
$fn:"t_rt"(uint64 v) {
    $var: Arr[uint8:24] b;
    $var: uint64 n <- str_u64_to_dec(b[0:24], v);
    $var: uint64 back <- 1;
    $var: int64 st <- str_dec_to_u64(b[0:n], &back);
    $if (st != 0) {
        t_line("status");
    }
    t_dec(back);
    $ret;
}

$fn:"main"() -> int64 {
EOF
      cat "$T/calls"; printf '    $ret 0;\n}\n'; } | mkcase $S "round_trip_of_generated_values_seed_$seed" "$T/e"
done
# decimal parsing: input text, expected status and value (777 stays when the status is not 0)
dtou() { # name text status value
    printf '%s\n%s\n' "$3" "$4" > "$T/e"
    mkcase $S "$1" "$T/e" <<EOF
\$fn:"main"() -> int64 {
    \$var: uint64 v <- 777;
    \$var: int64 st <- str_dec_to_u64("$2", &v);
    t_sdec(st);
    t_dec(v);
    \$ret 0;
}
EOF
}
dtou dec_to_u_six_four_of_zero 0 0 0
dtou dec_to_u_six_four_of_a_number 12345 0 12345
dtou dec_to_u_six_four_of_leading_zeros 0000000000000000000000000042 0 42
dtou dec_to_u_six_four_of_the_maximum 18446744073709551615 0 18446744073709551615
dtou dec_to_u_six_four_one_above_the_maximum 18446744073709551616 2 777
dtou dec_to_u_six_four_of_twenty_nines 99999999999999999999 2 777
dtou dec_to_u_six_four_of_an_extra_digit 184467440737095516150 2 777
dtou dec_to_u_six_four_of_the_largest_below_the_limit_digit 18446744073709551609 0 18446744073709551609
dtou dec_to_u_six_four_of_the_empty_text "" 1 777
dtou dec_to_u_six_four_of_a_trailing_letter 12a 1 777
dtou dec_to_u_six_four_of_a_sign -1 1 777
dtou dec_to_u_six_four_of_a_leading_blank " 1" 1 777
dtou dec_to_u_six_four_non_digit_wins_over_overflow 99999999999999999999x 1 777
dtou dec_to_u_six_four_of_a_hexadecimal_prefix 0x10 1 777
# hexadecimal encoding
printf '0\n\n' > "$T/e"
mkcase $S hex_encode_of_the_empty_string "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    $var: Arr[uint8:4] o;
    t_dec(str_hex_encode("", o[0:4]));
    t_hex_bytes("");
    $ret 0;
}
EOF
printf '6\n616263\n' > "$T/e"
mkcase $S hex_encode_of_abc "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    $var: Arr[uint8:16] o;
    $var: uint64 n <- str_hex_encode("abc", o[0:16]);
    t_dec(n);
    t_line(o[0:n]);
    $ret 0;
}
EOF
awk 'BEGIN { for (i = 0; i < 256; i++) printf "%02x", i; printf "\n" }' > "$T/e"
mkcase $S hex_encode_of_every_byte_value "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    $var: uint64 i <- 0;
    $var: Arr[uint8:512] o;
    $while (i < 256) {
        t_msg[i] <- i as uint8;
        i += 1;
    }
    i <- str_hex_encode(t_msg[0:256], o[0:512]);
    t_line(o[0:i]);
    $ret 0;
}
EOF
printf '616263\na5\n' > "$T/e"
mkcase $S hex_encode_leaves_the_rest_of_the_output_alone "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    $var: Arr[uint8:8] o;
    $var: uint64 i <- 0;
    $while (i < 8) {
        o[i] <- 0xA5;
        i += 1;
    }
    str_hex_encode("abc", o[0:6]);
    t_line(o[0:6]);
    t_hex_bytes(o[6:7]);
    $ret 0;
}
EOF
printf 'ff00\n' > "$T/e"
mkcase $S hex_encode_into_an_exactly_sized_output "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    $var: Arr[uint8:4] o;
    t_msg[0] <- 255;
    t_msg[1] <- 0;
    $var: uint64 n <- str_hex_encode(t_msg[0:2], o[0:4]);
    t_line(o[0:n]);
    $ret 0;
}
EOF
# find_byte
fb() { # name text byte expected
    printf '%s\n' "$4" > "$T/e"
    mkcase $S "$1" "$T/e" <<EOF
\$fn:"main"() -> int64 {
    t_sdec(str_find_byte("$2", $3));
    \$ret 0;
}
EOF
}
fb find_byte_at_the_start hello 104 0
fb find_byte_in_the_middle hello 108 2
fb find_byte_at_the_end hello 111 4
fb find_byte_absent hello 120 -1
fb find_byte_in_the_empty_string "" 104 -1
fb find_byte_returns_the_first_of_duplicates banana 97 1
fb find_byte_zero_byte_inside 'a\0b' 0 1
fb find_byte_high_byte 'a\xffb' 255 1
fb find_byte_is_case_sensitive Hello 104 -1
# starts_with and eq
sw() { printf '%s\n' "$4" > "$T/e"
    mkcase $S "$1" "$T/e" <<EOF
\$fn:"main"() -> int64 {
    \$var: str s <- "$2";
    \$var: str p <- "$3";
    \$if (str_starts_with(s, p)) {
        t_line("yes");
    } \$else {
        t_line("no");
    }
    \$ret 0;
}
EOF
}
sw starts_with_a_true_prefix foobar foo yes
sw starts_with_the_whole_string foobar foobar yes
sw starts_with_an_empty_prefix foobar "" yes
sw starts_with_an_empty_string_and_prefix "" "" yes
sw starts_with_a_longer_prefix foo foobar no
sw starts_with_a_mismatch_in_the_last_byte foobar foobaz no
sw starts_with_different_case foobar Foo no
sw starts_with_a_suffix_is_not_a_prefix foobar bar no
eqc() { printf '%s\n' "$4" > "$T/e"
    mkcase $S "$1" "$T/e" <<EOF
\$fn:"main"() -> int64 {
    \$var: str a <- "$2";
    \$var: str b <- "$3";
    \$if (str_eq(a, b)) {
        t_line("equal");
    } \$else {
        t_line("different");
    }
    \$ret 0;
}
EOF
}
eqc eq_of_equal_strings abc abc equal
eqc eq_of_two_empty_strings "" "" equal
eqc eq_of_different_lengths abc abcd different
eqc eq_of_different_bytes abc abd different
eqc eq_of_a_prefix abc ab different
eqc eq_with_an_embedded_zero 'a\0b' 'a\0b' equal
eqc eq_with_a_different_embedded_zero 'a\0b' 'a\0c' different
# traps of too short outputs: the status is 1 and standard error holds the 29 byte message
: > "$T/e"
mkcase $S u_six_four_to_dec_into_a_too_short_output_traps "$T/e" 1 "$T/trap.err" <<'EOF'
$fn:"main"() -> int64 {
    $var: Arr[uint8:19] b;
    str_u64_to_dec(b[0:19], 0xFFFFFFFFFFFFFFFF);
    $ret 0;
}
EOF
mkcase $S i_six_four_to_dec_into_a_too_short_output_traps "$T/e" 1 "$T/trap.err" <<'EOF'
$fn:"main"() -> int64 {
    $var: Arr[uint8:3] b;
    str_i64_to_dec(b[0:3], -123);
    $ret 0;
}
EOF
mkcase $S hex_encode_into_a_too_short_output_traps "$T/e" 1 "$T/trap.err" <<'EOF'
$fn:"main"() -> int64 {
    $var: Arr[uint8:5] o;
    str_hex_encode("abc", o[0:5]);
    $ret 0;
}
EOF
mkcase $S u_six_four_to_dec_into_an_empty_output_traps "$T/e" 1 "$T/trap.err" <<'EOF'
$fn:"main"() -> int64 {
    $var: Arr[uint8:4] b;
    str_u64_to_dec(b[0:0], 0);
    $ret 0;
}
EOF
printf '20\n18446744073709551615\n' > "$T/e"
mkcase $S u_six_four_to_dec_into_an_exactly_sized_output "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    $var: Arr[uint8:20] b;
    $var: uint64 n <- str_u64_to_dec(b[0:20], 0xFFFFFFFFFFFFFFFF);
    t_dec(n);
    t_line(b[0:n]);
    $ret 0;
}
EOF
printf '4\n-123\n' > "$T/e"
mkcase $S i_six_four_to_dec_into_an_exactly_sized_output "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    $var: Arr[uint8:4] b;
    $var: uint64 n <- str_i64_to_dec(b[0:4], -123);
    t_dec(n);
    t_line(b[0:n]);
    $ret 0;
}
EOF
printf 'a5a5a5\n3\n123\n' > "$T/e"
mkcase $S u_six_four_to_dec_leaves_the_bytes_after_the_digits_alone "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    $var: Arr[uint8:6] b;
    $var: uint64 i <- 0;
    $while (i < 6) {
        b[i] <- 0xA5;
        i += 1;
    }
    t_hex_bytes(b[3:6]);
    i <- str_u64_to_dec(b[0:3], 123);
    t_dec(i);
    t_line(b[0:3]);
    $ret 0;
}
EOF

# ---------------------------------------------------------------- library_memory
M=library_memory
# arena sequences from the awk model: alignment, exhaustion, mark and rewind
for spec in "1 256 40" "2 1000 60" "3 4096 80" "4 64 30" "5 130 50"; do
    set -- $spec
    AW -v SEED=$1 -v CAP=$2 -v OPS=$3 'BEGIN {
        x = SEED * 7919; used = 0; nm = 0
        print "    $var: Arena a;" > "'"$T"'/calls"
        print "    $var: uint64 m0 <- 0;" > "'"$T"'/calls"
        print "    $var: uint64 m1 <- 0;" > "'"$T"'/calls"
        print "    mem_arena_init(&a, t_region, " CAP ");" > "'"$T"'/calls"
        for (k = 0; k < OPS; k++) {
            x = (x * 69069 + 1) % 4294967296; r = int(x / 65536) % 100
            x = (x * 69069 + 1) % 4294967296; sz = int(x / 65536) % 70
            x = (x * 69069 + 1) % 4294967296; al = 2 ^ (int(x / 65536) % 5)
            if (r < 8) { mk = k % 2; print "    m" mk " <- mem_arena_mark(&a);" > "'"$T"'/calls"; m[mk] = used; have[mk] = 1; continue }
            if (r < 14) { mk = k % 2; if (!have[mk]) continue; print "    mem_arena_rewind(&a, m" mk ");" > "'"$T"'/calls"; if (m[mk] <= used) used = m[mk]; continue }
            pad = (al - used % al) % al
            print "    t_off(mem_arena_alloc(&a, " sz ", " al "));" > "'"$T"'/calls"
            if (pad + sz > CAP - used) print "null"; else { print used + pad; used += pad + sz }
            print "    t_dec(mem_arena_used(&a));" > "'"$T"'/calls"; print used
        }
    }' > "$T/e"
    { printf '$fn:"main"() -> int64 {\n'; cat "$T/calls"; printf '    $ret 0;\n}\n'; } | mkcase $M "arena_random_sequence_$1_capacity_$2" "$T/e"
done
printf '0\n64\n64\nnull\n64\n' > "$T/e"
mkcase $M arena_allocation_of_the_whole_capacity_then_exhaustion "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    $var: Arena a;
    mem_arena_init(&a, t_region, 64);
    t_off(mem_arena_alloc(&a, 64, 1));
    t_dec(mem_arena_used(&a));
    t_dec(mem_arena_used(&a));
    t_off(mem_arena_alloc(&a, 1, 1));
    t_off(mem_arena_alloc(&a, 0, 1));
    $ret 0;
}
EOF
printf '0\n8\n16\n' > "$T/e"
mkcase $M arena_alignment_of_eight_from_an_aligned_base "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    $var: Arena a;
    mem_arena_init(&a, t_region, 100);
    t_off(mem_arena_alloc(&a, 3, 8));
    t_off(mem_arena_alloc(&a, 3, 8));
    t_off(mem_arena_alloc(&a, 3, 8));
    $ret 0;
}
EOF
printf '0\n1\n2\n3\n' > "$T/e"
mkcase $M arena_alignment_of_one_packs_bytes "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    $var: Arena a;
    mem_arena_init(&a, t_region, 100);
    t_off(mem_arena_alloc(&a, 1, 1));
    t_off(mem_arena_alloc(&a, 1, 1));
    t_off(mem_arena_alloc(&a, 1, 1));
    t_off(mem_arena_alloc(&a, 1, 1));
    $ret 0;
}
EOF
printf 'null\nnull\nnull\nnull\n0\n' > "$T/e"
mkcase $M arena_refuses_alignments_that_are_not_a_power_of_two "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    $var: Arena a;
    mem_arena_init(&a, t_region, 100);
    t_off(mem_arena_alloc(&a, 4, 0));
    t_off(mem_arena_alloc(&a, 4, 3));
    t_off(mem_arena_alloc(&a, 4, 6));
    t_off(mem_arena_alloc(&a, 4, 0x8000000000000001));
    t_dec(mem_arena_used(&a));
    $ret 0;
}
EOF
printf 'null\nnull\n' > "$T/e"
mkcase $M arena_size_near_the_top_of_the_range_does_not_wrap "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    $var: Arena a;
    mem_arena_init(&a, t_region, 100);
    mem_arena_alloc(&a, 3, 1);
    t_off(mem_arena_alloc(&a, 0xFFFFFFFFFFFFFFFF, 1));
    t_off(mem_arena_alloc(&a, 0xFFFFFFFFFFFFFFF0, 16));
    $ret 0;
}
EOF
printf '3\n10\n3\n3\n4\n' > "$T/e"
mkcase $M arena_mark_and_rewind_release_later_allocations "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    $var: Arena a;
    $var: uint64 m <- 0;
    mem_arena_init(&a, t_region, 100);
    mem_arena_alloc(&a, 3, 1);
    m <- mem_arena_mark(&a);
    t_dec(m);
    mem_arena_alloc(&a, 7, 1);
    t_dec(mem_arena_used(&a));
    mem_arena_rewind(&a, m);
    t_dec(mem_arena_used(&a));
    t_off(mem_arena_alloc(&a, 1, 1));
    t_dec(mem_arena_used(&a));
    $ret 0;
}
EOF
printf '0\n0\n0\n' > "$T/e"
mkcase $M arena_init_again_resets_the_arena "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    $var: Arena a;
    mem_arena_init(&a, t_region, 100);
    mem_arena_alloc(&a, 50, 1);
    mem_arena_init(&a, t_region, 100);
    t_dec(mem_arena_used(&a));
    t_off(mem_arena_alloc(&a, 5, 1));
    mem_arena_init(&a, t_region, 10);
    t_dec(mem_arena_used(&a));
    $ret 0;
}
EOF
printf '0\n100\n10\n10\nnull\n' > "$T/e"
mkcase $M arena_two_arenas_are_independent "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    $var: Arena a;
    $var: Arena b;
    mem_arena_init(&a, t_region, 10);
    mem_arena_init(&b, t_region + 100, 10);
    t_off(mem_arena_alloc(&a, 10, 1));
    t_off(mem_arena_alloc(&b, 10, 1));
    t_dec(mem_arena_used(&a));
    t_dec(mem_arena_used(&b));
    t_off(mem_arena_alloc(&a, 1, 1));
    $ret 0;
}
EOF
printf '1\n1\n1\n' > "$T/e"
mkcase $M arena_large_alignment_is_applied_to_the_address "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    $var: Arena a;
    $var: &uint8 p <- 0;
    mem_arena_init(&a, t_region, 4000);
    mem_arena_alloc(&a, 1, 1);
    p <- mem_arena_alloc(&a, 8, 64);
    t_dec(((p as uint64) & 63) == 0);
    p <- mem_arena_alloc(&a, 8, 256);
    t_dec(((p as uint64) & 255) == 0);
    p <- mem_arena_alloc(&a, 1, 1024);
    t_dec(((p as uint64) & 1023) == 0);
    $ret 0;
}
EOF
printf '0\n' > "$T/e"
mkcase $M arena_rewind_above_the_used_mark_is_ignored "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    $var: Arena a;
    mem_arena_init(&a, t_region, 100);
    mem_arena_rewind(&a, 50);
    t_dec(mem_arena_used(&a));
    $ret 0;
}
EOF
printf '12\nZZZZ\n' > "$T/e"
mkcase $M arena_memory_is_usable_through_the_returned_pointer "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    $var: Arena a;
    $var: &uint8 p <- 0;
    $var: &[uint8] s <- t_msg[0:0];
    mem_arena_init(&a, t_region, 100);
    mem_arena_alloc(&a, 8, 8);
    p <- mem_arena_alloc(&a, 4, 1);
    s <- $slice(p, 4);
    mem_set(s, 90);
    t_dec(mem_arena_used(&a));
    t_line(s);
    $ret 0;
}
EOF
# byte primitives: the buffer holds the pattern of 16 bytes, the dump is the 32 hex digits
awk 'BEGIN { for (i = 0; i < 16; i++) printf "%02x", (i * 31 + 7) % 256; printf "\n" }' > "$T/orig"
dump='    t_hex_bytes(t_msg[0:16]);'
# mem_move model: snapshot of the source, then write
mv_case() { # name function dst_off src_off n
    AW -v D=$3 -v S=$4 -v N=$5 'BEGIN { for (i = 0; i < 16; i++) b[i] = (i * 31 + 7) % 256; for (i = 0; i < N; i++) t[i] = b[S + i]; for (i = 0; i < N; i++) b[D + i] = t[i]; for (i = 0; i < 16; i++) printf "%02x", b[i]; printf "\n" }' > "$T/e"
    mkcase $M "$1" "$T/e" <<EOF
\$fn:"main"() -> int64 {
    t_fill(16);
    $2(t_msg[$3:16], t_msg[$4:$4 + $5]);
$dump
    \$ret 0;
}
EOF
}
mv_case move_forward_overlap_by_one mem_move 1 0 8
mv_case move_backward_overlap_by_one mem_move 0 1 8
mv_case move_forward_overlap_by_four mem_move 4 0 10
mv_case move_backward_overlap_by_four mem_move 0 4 10
mv_case move_to_the_same_place mem_move 3 3 7
mv_case move_without_overlap mem_move 8 0 8
mv_case move_of_zero_bytes mem_move 5 2 0
mv_case move_of_one_byte_backward mem_move 2 3 1
mv_case move_of_one_byte_forward mem_move 3 2 1
mv_case move_the_whole_buffer_one_up mem_move 1 0 15
mv_case move_the_whole_buffer_one_down mem_move 0 1 15
mv_case copy_without_overlap mem_copy 8 0 8
mv_case copy_of_zero_bytes mem_copy 4 4 0
mv_case copy_of_one_byte mem_copy 15 0 1
mv_case copy_to_the_start_from_the_end mem_copy 0 12 4
mv_case copy_of_a_prefix_leaves_the_rest_of_the_destination mem_copy 0 8 3
# set
set_case() { # name offset len value
    AW -v O=$2 -v L=$3 -v V=$4 'BEGIN { for (i = 0; i < 16; i++) b[i] = (i * 31 + 7) % 256; for (i = 0; i < L; i++) b[O + i] = V; for (i = 0; i < 16; i++) printf "%02x", b[i]; printf "\n" }' > "$T/e"
    mkcase $M "$1" "$T/e" <<EOF
\$fn:"main"() -> int64 {
    t_fill(16);
    mem_set(t_msg[$2:$2 + $3], $4);
$dump
    \$ret 0;
}
EOF
}
set_case set_the_whole_buffer_to_zero 0 16 0
set_case set_the_whole_buffer_to_ff 0 16 255
set_case set_a_middle_range 5 4 90
set_case set_nothing 7 0 1
set_case set_one_byte_at_the_end 15 1 170
set_case set_one_byte_at_the_start 0 1 170
# eq
eqm() { # name a b expected
    printf '%s\n' "$4" > "$T/e"
    mkcase $M "$1" "$T/e" <<EOF
\$fn:"main"() -> int64 {
    \$var: str a <- "$2";
    \$var: str b <- "$3";
    \$if (mem_eq(a, b)) {
        t_line("equal");
    } \$else {
        t_line("different");
    }
    \$ret 0;
}
EOF
}
eqm mem_eq_of_equal_bytes abcdef abcdef equal
eqm mem_eq_of_empty_ranges "" "" equal
eqm mem_eq_of_different_lengths abc abcd different
eqm mem_eq_of_a_difference_in_the_last_byte abcdef abcdeg different
eqm mem_eq_of_a_difference_in_the_first_byte abcdef Abcdef different
eqm mem_eq_of_a_zero_byte_inside 'ab\0cd' 'ab\0cd' equal
eqm mem_eq_of_a_zero_byte_against_a_letter 'ab\0cd' 'abXcd' different
eqm mem_eq_of_high_bytes 'a\xffb' 'a\xffb' equal
# traps: a destination shorter than the source
: > "$T/e"
mkcase $M copy_into_a_shorter_destination_traps "$T/e" 1 "$T/trap.err" <<'EOF'
$fn:"main"() -> int64 {
    t_fill(8);
    mem_copy(t_msg[0:3], t_msg[4:8]);
    $ret 0;
}
EOF
mkcase $M move_into_a_shorter_destination_traps "$T/e" 1 "$T/trap.err" <<'EOF'
$fn:"main"() -> int64 {
    t_fill(8);
    mem_move(t_msg[0:3], t_msg[4:8]);
    $ret 0;
}
EOF
mkcase $M copy_into_an_empty_destination_traps "$T/e" 1 "$T/trap.err" <<'EOF'
$fn:"main"() -> int64 {
    t_fill(8);
    mem_copy(t_msg[0:0], t_msg[4:5]);
    $ret 0;
}
EOF
printf 'a5a5a5a5\n' > "$T/e"
mkcase $M copy_of_an_empty_source_changes_nothing "$T/e" <<'EOF'
$fn:"main"() -> int64 {
    t_msg[0] <- 0xA5;
    t_msg[1] <- 0xA5;
    t_msg[2] <- 0xA5;
    t_msg[3] <- 0xA5;
    mem_copy(t_msg[0:4], t_msg[0:0]);
    t_hex_bytes(t_msg[0:4]);
    $ret 0;
}
EOF
