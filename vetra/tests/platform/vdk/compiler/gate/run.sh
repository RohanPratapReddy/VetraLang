#!/bin/sh
# tests/platform/vdk/compiler/gate/run.sh : layer "gate" = the SHA-256 / comparison / reproducibility-gate programs of
# platform/vdk/gate and platform/vdk/compiler/unit/verify_reproducibility.vtra, built by the primitive compiler only.
# Oracles independent of the code under test: NIST FIPS 180-4 known answers (constants below), coreutils sha256sum and cmp.
# Environment: PRIMITIVE = path of the primitive compiler release binary (built when unset), TMPDIR = scratch root.
# Output: one "FAIL gate/<name>: <detail>" line per failure; exit 0 only if every check passed.
# GATE_BIG_MB (default 100) sets the size of the large-file check.
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../../.." && pwd)
PASS=0
FAIL=0
pass() { PASS=$((PASS + 1)); [ -n "${T_VERBOSE:-}" ] && echo "PASS gate/$1"; return 0; }
fail() { FAIL=$((FAIL + 1)); echo "FAIL gate/$1${2:+: $2}"; return 0; }

case ${TMPDIR:-} in "") TMPDIR=/tmp ;; esac
mkdir -p "$TMPDIR" || exit 99
D=$(mktemp -d "$TMPDIR/gate-tests.XXXXXX") || exit 99
trap 'rm -rf "$D"' EXIT
trap 'exit 130' INT TERM
export TMPDIR
LC_ALL=C; export LC_ALL

if [ -z "${PRIMITIVE:-}" ]; then
    PRIMITIVE=$(sh "$ROOT/platform/vdk/seed/build.sh" release "$D/primcc") || { echo "FAIL gate/build: primitive compiler build failed"; exit 1; }
fi
mkdir -p "$D/bin"
if ! sh "$ROOT/platform/vdk/gate/build_gate.sh" "$PRIMITIVE" "$D/bin" >"$D/build.log" 2>&1; then
    echo "FAIL gate/build: build_gate.sh failed: $(head -c 300 "$D/build.log" | tr '\n' '|')"
    exit 1
fi
SUM=$D/bin/sha256sum
CMPF=$D/bin/compare_files
VER=$D/bin/verify_reproducibility
W=$D/w
mkdir -p "$W"
cd "$W" || exit 99

oracle() { sha256sum "$1" | cut -d' ' -f1; }
mine() { "$SUM" "$1" | cut -d' ' -f1; }

# expect_hash <name> <file> <expected 64 hex>: our sha256sum prints exactly "<expected>  <file>"
expect_hash() {
    got=$("$SUM" "$2" 2>"$D/err"); rc=$?
    if [ "$rc" != 0 ]; then fail "$1" "exit $rc"; return 1; fi
    if [ "$got" = "$3  $2" ]; then pass "$1"; return 0; fi
    fail "$1" "got '$got' want '$3  $2'"
    return 1
}

# ---- NIST known answers (FIPS 180-4 / CAVS), constants not computed by anything in this repository
printf '' > v_empty
printf 'abc' > v_abc
printf 'abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq' > v_448
printf 'abcdefghbcdefghicdefghijdefghijkefghijklfghijklmghijklmnhijklmnoijklmnopjklmnopqklmnopqrlmnopqrsmnopqrstnopqrstu' > v_896
awk 'BEGIN { s = sprintf("%1000s", ""); gsub(/ /, "a", s); for (i = 0; i < 1000; i++) printf "%s", s }' > v_million_a
expect_hash nist.empty v_empty e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855
expect_hash nist.abc v_abc ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad
expect_hash nist.bits448 v_448 248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1
expect_hash nist.bits896 v_896 cf5b16a778af8380036ce59e7b0492370b249b11e8f07a51afac45037afee9d1
expect_hash nist.million_a v_million_a cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0

# ---- mutation check: a deliberately wrong expectation must be reported as a failure by the harness itself
FAIL_BEFORE=$FAIL
if expect_hash mutation.inner v_abc ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ae >/dev/null 2>&1; then
    FAIL=$FAIL_BEFORE; fail mutation.wrong_expectation_accepted "harness accepted a wrong hash"
else
    # the inner failure was deliberate: do not count it
    FAIL=$FAIL_BEFORE; pass mutation.wrong_expectation_rejected
fi

# ---- every length 0..200 and the block-boundary neighbourhood, against coreutils
head -c 1048576 /dev/urandom > rand
n=0
bad=0
for len in $(awk 'BEGIN { for (i = 0; i <= 200; i++) print i; split("247 248 249 255 256 257 511 512 513 1023 1024 1025 4095 4096 4097 65535 65536 65537 65599 65600 131071 131072 131073", a, " "); for (i = 1; i in a; i++) print a[i] }'); do
    head -c "$len" rand > len.bin
    n=$((n + 1))
    if [ "$(mine len.bin)" != "$(oracle len.bin)" ]; then bad=$((bad + 1)); fail "length.$len" "digest differs from coreutils"; fi
done
[ "$bad" = 0 ] && pass "lengths.all.$n"
for len in 55 56 57 63 64 65 119 120 121 127 128; do
    head -c "$len" rand > b.bin
    [ "$(mine b.bin)" = "$(oracle b.bin)" ] && pass "boundary.$len" || fail "boundary.$len" "digest differs from coreutils"
done

# ---- larger inputs
head -c 1048576 rand > mib.bin
[ "$(mine mib.bin)" = "$(oracle mib.bin)" ] && pass size.1MiB || fail size.1MiB "digest differs"
head -c 1000003 rand > odd.bin
[ "$(mine odd.bin)" = "$(oracle odd.bin)" ] && pass size.1000003 || fail size.1000003 "digest differs"
BIG=${GATE_BIG_MB:-100}
head -c $((BIG * 1000000)) /dev/urandom > big.bin
t0=$(date +%s)
want=$(oracle big.bin)
got=$(timeout 120 "$SUM" big.bin | cut -d' ' -f1)
t1=$(date +%s)
[ "$got" = "$want" ] && pass "size.${BIG}MB" || fail "size.${BIG}MB" "digest differs or timed out"
echo "INFO gate: ${BIG} MB hashed in $((t1 - t0)) s (sha256sum included)" >&2
rm -f big.bin

# ---- NUL bytes
printf '\0' > nul1; expect_hash nul.single nul1 6e340b9cffb37a989ca544e6bb780a2c78901d3fb33738768511a30617afa01d
head -c 100000 /dev/zero > nul100k; [ "$(mine nul100k)" = "$(oracle nul100k)" ] && pass nul.zeros_100k || fail nul.zeros_100k "differs"
printf 'a\0b\0\0c\0' > nulmix; [ "$(mine nulmix)" = "$(oracle nulmix)" ] && pass nul.mixed || fail nul.mixed "differs"
: > allbytes; i=0; while [ "$i" -lt 256 ]; do printf "$(printf "\\%03o" "$i")" >> allbytes; i=$((i + 1)); done
[ "$(wc -c < allbytes | tr -d ' ')" = 256 ] && { [ "$(mine allbytes)" = "$(oracle allbytes)" ] && pass bytes.all256 || fail bytes.all256 "differs"; } || printf 'SKIP gate/bytes.all256: could not build the 256-byte file\n'

# ---- stdin versus argv versus dash
"$SUM" < v_abc > o1; rc=$?
[ "$rc" = 0 ] && [ "$(cat o1)" = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad  -" ] && pass stdin.no_args || fail stdin.no_args "rc $rc: $(cat o1)"
"$SUM" - < v_abc > o1; [ "$(cat o1)" = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad  -" ] && pass stdin.dash || fail stdin.dash "$(cat o1)"
"$SUM" v_abc v_empty - < v_448 > o1; sha256sum v_abc v_empty - < v_448 > o2
cmp -s o1 o2 && pass argv.multiple_with_dash || fail argv.multiple_with_dash "differs from coreutils"
"$SUM" < mib.bin > o1; sha256sum < mib.bin > o2; cmp -s o1 o2 && pass stdin.1MiB || fail stdin.1MiB "differs from coreutils"

# ---- short reads through pipes
dd if=mib.bin bs=997 2>/dev/null | "$SUM" > o1; sha256sum < mib.bin | sed 's/-$/-/' > o2
cmp -s o1 o2 && pass pipe.small_writes_997 || fail pipe.small_writes_997 "differs"
dd if=mib.bin bs=65537 2>/dev/null | "$SUM" > o1; cmp -s o1 o2 && pass pipe.writes_65537 || fail pipe.writes_65537 "differs"
( i=0; while [ "$i" -lt 20 ]; do head -c 1000 v_million_a; sleep 0.02; i=$((i + 1)); done ) | "$SUM" > o1
( head -c 20000 v_million_a ) | sha256sum > o2
cmp -s o1 o2 && pass pipe.slow_writer || fail pipe.slow_writer "differs"
( printf 'ab'; sleep 0.2; printf 'c' ) | "$SUM" > o1; [ "$(cut -d' ' -f1 o1)" = ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad ] && pass pipe.byte_pieces || fail pipe.byte_pieces "differs"
# a fifo as a file argument
mkfifo ff; ( dd if=mib.bin bs=1000 2>/dev/null > ff & ) ; "$SUM" ff > o1; [ "$(cut -d' ' -f1 o1)" = "$(oracle mib.bin)" ] && pass pipe.fifo_argument || fail pipe.fifo_argument "differs"

# ---- errors
"$SUM" no_such_file > o1 2> e1; rc=$?
sha256sum no_such_file > o2 2> e2; rc2=$?
[ "$rc" = "$rc2" ] && [ "$rc" = 1 ] && [ ! -s o1 ] && pass error.missing_status || fail error.missing_status "rc $rc want 1, stdout '$(cat o1)'"
sed 's/^[^:]*: //' e2 > e2b; sed 's/^[^:]*: //' e1 > e1b; cmp -s e1b e2b && pass error.missing_message || fail error.missing_message "'$(cat e1)' vs '$(cat e2)'"
mkdir adir; "$SUM" adir > o1 2> e1; rc=$?; sha256sum adir > o2 2> e2; rc2=$?
[ "$rc" = "$rc2" ] && [ ! -s o1 ] && pass error.directory_status || fail error.directory_status "rc $rc want $rc2, stdout '$(cat o1)'"
sed 's/^[^:]*: //' e2 > e2b; sed 's/^[^:]*: //' e1 > e1b; cmp -s e1b e2b && pass error.directory_message || fail error.directory_message "'$(cat e1)' vs '$(cat e2)'"
"$SUM" v_abc no_such_file v_empty > o1 2> e1; rc=$?
[ "$rc" = 1 ] && [ "$(wc -l < o1 | tr -d ' ')" = 2 ] && pass error.continues_after_failure || fail error.continues_after_failure "rc $rc, $(cat o1)"
"$SUM" - < /dev/null > o1; [ "$(cut -d' ' -f1 o1)" = e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855 ] && pass stdin.empty || fail stdin.empty "differs"
"$SUM" v_abc > /dev/full 2>/dev/null; rc=$?; [ "$rc" = 2 ] && pass error.output_failure || fail error.output_failure "rc $rc want 2"
# names needing escapes, as coreutils prints them
printf 'x' > 'back\slash'; "$SUM" 'back\slash' > o1; sha256sum 'back\slash' > o2; cmp -s o1 o2 && pass name.backslash || fail name.backslash "'$(cat o1)' vs '$(cat o2)'"
printf 'x' > 'new
line'; "$SUM" 'new
line' > o1; sha256sum 'new
line' > o2; cmp -s o1 o2 && pass name.newline || fail name.newline "differs"
printf 'x' > 'sp ace  name'; "$SUM" 'sp ace  name' > o1; sha256sum 'sp ace  name' > o2; cmp -s o1 o2 && pass name.spaces || fail name.spaces "differs"

# ---- reproducibility gate: identical copies and tampered copies
EXE=$SUM
cp "$EXE" copy_a; cp "$EXE" copy_b
"$VER" copy_a copy_b > o1 2> e1; rc=$?
if [ "$rc" = 0 ] && grep -q "^first  $(oracle copy_a)  copy_a\$" o1 && grep -q "^second $(oracle copy_b)  copy_b\$" o1 && grep -q '^PASS' o1; then pass verify.identical_copies; else fail verify.identical_copies "rc $rc: $(cat o1 e1 | tr '\n' '|')"; fi
"$VER" copy_a copy_a > o1 2> e1; [ "$?" = 0 ] && pass verify.same_path || fail verify.same_path "rc nonzero"
size=$(wc -c < "$EXE" | tr -d ' ')
flip() { # flip <file> <offset> <bit>: xor one bit of the byte at offset, in place
    b=$(od -An -tu1 -j "$2" -N 1 "$1" | tr -d ' ')
    nb=$(( b ^ (1 << $3) ))
    printf "$(printf '\\%03o' "$nb")" | dd of="$1" bs=1 seek="$2" conv=notrunc 2>/dev/null
}
for spec in "0 0" "1 7" "$((size / 2)) 3" "$((size - 1)) 0" "100 5" "4095 1" "4096 2" "65535 4" "65536 6" "65537 0"; do
    set -- $spec
    off=$1; bit=$2
    [ "$off" -lt "$size" ] || continue
    cp "$EXE" t.bin
    flip t.bin "$off" "$bit"
    "$VER" "$EXE" t.bin > o1 2> e1; rc=$?
    if [ "$rc" = 7 ] && grep -q "first differing byte $off)" o1 && [ "$(oracle t.bin)" != "$(oracle "$EXE")" ]; then pass "verify.tamper.offset$off.bit$bit"; else fail "verify.tamper.offset$off.bit$bit" "rc $rc want 7: $(tail -1 o1)"; fi
    "$VER" t.bin "$EXE" > /dev/null 2>&1; [ "$?" = 7 ] && pass "verify.tamper.swapped.$off" || fail "verify.tamper.swapped.$off" "not 7"
done
for s in 1 17 4096; do
    head -c $((size - s)) "$EXE" > trunc.bin
    "$VER" "$EXE" trunc.bin > o1 2>&1; rc=$?
    [ "$rc" = 7 ] && grep -q "first differing byte $((size - s)))" o1 && pass "verify.truncated.$s" || fail "verify.truncated.$s" "rc $rc: $(tail -1 o1)"
done
cp "$EXE" appended.bin; printf '\0' >> appended.bin
"$VER" "$EXE" appended.bin > o1 2>&1; [ "$?" = 7 ] && grep -q "first differing byte $size)" o1 && pass verify.appended_byte || fail verify.appended_byte "$(tail -1 o1)"
: > empty_a; : > empty_b; "$VER" empty_a empty_b > o1 2>&1; [ "$?" = 0 ] && pass verify.both_empty || fail verify.both_empty "rc nonzero"
"$VER" empty_a copy_a > /dev/null 2>&1; [ "$?" = 7 ] && pass verify.empty_vs_file || fail verify.empty_vs_file "not 7"
"$VER" copy_a no_such > /dev/null 2> e1; rc=$?; [ "$rc" = 2 ] && [ -s e1 ] && pass verify.missing_second || fail verify.missing_second "rc $rc"
"$VER" no_such copy_a > /dev/null 2> e1; rc=$?; [ "$rc" = 2 ] && pass verify.missing_first || fail verify.missing_first "rc $rc"
"$VER" copy_a > /dev/null 2>&1; [ "$?" = 2 ] && pass verify.usage_one_arg || fail verify.usage_one_arg "not 2"
"$VER" > /dev/null 2>&1; [ "$?" = 2 ] && pass verify.usage_no_args || fail verify.usage_no_args "not 2"
"$VER" copy_a copy_b copy_a > /dev/null 2>&1; [ "$?" = 2 ] && pass verify.usage_three_args || fail verify.usage_three_args "not 2"
"$VER" adir copy_a > /dev/null 2>&1; [ "$?" = 2 ] && pass verify.directory || fail verify.directory "not 2"
# the compiler itself as a second real executable: hash must match coreutils
"$VER" "$PRIMITIVE" "$PRIMITIVE" > o1 2>&1; [ "$?" = 0 ] && grep -q "^first  $(oracle "$PRIMITIVE")  " o1 && pass verify.compiler_binary || fail verify.compiler_binary "differs"

# ---- compare_files differential against cmp over 200 generated pairs
awk 'BEGIN { srand(7); for (i = 0; i < 200; i++) print int(rand() * 4000000000) }' > seeds
pairs=0
sizes="0 1 2 63 64 65 1000 4096 65535 65536 65537 100000 131072 200003"
set -- $sizes
nsz=$#
while read -r seed; do
    pairs=$((pairs + 1))
    i=$((seed % nsz + 1)); j=$(((seed / 7) % nsz + 1))
    eval "la=\${$i}"; eval "lb=\${$j}"
    kind=$((seed % 5))
    head -c "$la" rand > pa.bin
    case $kind in
        0) cp pa.bin pb.bin ;;                                           # identical
        1) head -c "$lb" rand > pb.bin ;;                                # same stream, other length (prefix relation)
        2) if [ "$la" -gt 0 ]; then cp pa.bin pb.bin; flip pb.bin $((seed % la)) $((seed % 8)); else : > pb.bin; fi ;;
        3) if [ "$la" -gt 0 ]; then head -c "$lb" rand > pb.bin; flip pb.bin $(( (seed / 3) % (lb > 0 ? lb : 1) )) 0 2>/dev/null; else head -c "$lb" rand > pb.bin; fi ;;
        4) head -c "$lb" /dev/urandom > pb.bin ;;                        # unrelated
    esac
    cmp pa.bin pb.bin > co 2>&1; crc=$?
    "$CMPF" pa.bin pb.bin > mo 2> me; mrc=$?
    if [ "$crc" != "$mrc" ]; then fail "compare.pair$pairs" "exit $mrc, cmp says $crc (sizes $la $lb kind $kind)"; continue; fi
    if [ "$crc" = 0 ]; then
        [ ! -s mo ] && pass "compare.pair$pairs" || fail "compare.pair$pairs" "output on equal files"
    else
        if grep -q '^pa.bin pb.bin differ: \(byte\|char\)' co; then
            want=$(sed 's/^pa.bin pb.bin differ: \(byte\|char\) \([0-9]*\).*/\2/' co); want="differ: byte $((want - 1))"
        else
            lasta=$(wc -c < pa.bin | tr -d ' '); lastb=$(wc -c < pb.bin | tr -d ' ')
            if grep -q 'EOF on .pa.bin' co; then want="differ: a ends at $lasta"; else want="differ: b ends at $lastb"; fi
        fi
        [ "$(cat mo)" = "$want" ] && pass "compare.pair$pairs" || fail "compare.pair$pairs" "message '$(cat mo)' want '$want' (sizes $la $lb kind $kind)"
    fi
done < seeds
# fixed boundary pairs
for off in 0 65535 65536 65537 131071; do
    head -c 200000 rand > cb_a; cp cb_a cb_b; flip cb_b "$off" 4
    "$CMPF" cb_a cb_b > mo 2>&1; rc=$?
    [ "$rc" = 1 ] && [ "$(cat mo)" = "differ: byte $off" ] && pass "compare.offset$off" || fail "compare.offset$off" "rc $rc '$(cat mo)'"
done
head -c 70000 /dev/zero > z_a; head -c 70001 /dev/zero > z_b
"$CMPF" z_a z_b > mo; [ "$?" = 1 ] && [ "$(cat mo)" = "differ: a ends at 70000" ] && pass compare.zeros_prefix || fail compare.zeros_prefix "'$(cat mo)'"
: > e_a; : > e_b; "$CMPF" e_a e_b > mo; [ "$?" = 0 ] && pass compare.both_empty || fail compare.both_empty "nonzero"
"$CMPF" e_a z_a > mo; [ "$?" = 1 ] && [ "$(cat mo)" = "differ: a ends at 0" ] && pass compare.empty_vs_file || fail compare.empty_vs_file "'$(cat mo)'"
"$CMPF" > /dev/null 2>&1; [ "$?" = 2 ] && pass compare.usage_none || fail compare.usage_none "not 2"
"$CMPF" e_a > /dev/null 2>&1; [ "$?" = 2 ] && pass compare.usage_one || fail compare.usage_one "not 2"
"$CMPF" e_a e_b e_a > /dev/null 2>&1; [ "$?" = 2 ] && pass compare.usage_three || fail compare.usage_three "not 2"
"$CMPF" e_a no_such > /dev/null 2> e1; rc=$?; [ "$rc" = 2 ] && [ -s e1 ] && pass compare.missing_second || fail compare.missing_second "rc $rc"
"$CMPF" no_such e_a > /dev/null 2> e1; rc=$?; [ "$rc" = 2 ] && [ -s e1 ] && pass compare.missing_first || fail compare.missing_first "rc $rc"
"$CMPF" adir e_a > /dev/null 2>&1; [ "$?" = 2 ] && pass compare.directory || fail compare.directory "not 2"
"$CMPF" copy_a copy_b > /dev/null; [ "$?" = 0 ] && pass compare.identical_executables || fail compare.identical_executables "nonzero"
# mutation: comparer must report a one-bit change in a large file
head -c 1048576 rand > m_a; cp m_a m_b; flip m_b 1048575 7
"$CMPF" m_a m_b > /dev/null; [ "$?" = 1 ] && pass mutation.compare_detects_last_bit || fail mutation.compare_detects_last_bit "missed"

echo "gate: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
