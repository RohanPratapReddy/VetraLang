#!/bin/sh
# cross_host_bundle.sh : real cross host determinism run tooling. NOT part of the default gate.
#   pack DIR     builds the encode unit and the decode unit (decode of the frames of this host) once and writes a self contained bundle into DIR: encode.bin, decode.bin, expected.out (what the encode unit printed here: digests and every frame), expected_decoded.txt (input digests), verify.sh, SHA256SUMS. Copy DIR to another machine (scp, rsync, a USB stick, a container image) and run `sh DIR/verify.sh` there: nothing else from the repository is needed (the units are native programs of the platform, so the other host must run the same operating system and instruction set family; a different CPU model, vendor, microcode, kernel or libc is exactly the point).
#   verify DIR   the same check from a bundle on this host (a rehearsal; the bundle verify.sh is the real tool).
# verify.sh runs the encode unit under a list of environments and compares its output byte for byte with expected.out, then runs the decode unit and compares every restored digest with the input digest of expected.out: (1) the plain environment (LC_ALL=C, TZ=UTC), (2) another locale and time zone, (3) a restricted CPU feature set (GLIBC_TUNABLES hwcaps mask: AVX2 and AVX-512 paths of the C library off), (4) every CPU core in turn when taskset exists (hybrid and heterogeneous cores). It prints the CPU model and the kernel so a report can say which hosts were compared, and exits 0 only when every comparison holds.
# Environment of pack: BOOT_COMPILER (a ready compiler; else the toolchain script), TMPDIR.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../.." && pwd)
mode=${1:-}; DIR=${2:-}
[ -n "$mode" ] && [ -n "$DIR" ] || { echo "usage: cross_host_bundle.sh pack|verify DIR" >&2; exit 2; }
case $DIR in /*) ;; *) DIR=$PWD/$DIR ;; esac
if [ "$mode" = verify ]; then exec sh "$DIR/verify.sh"; fi
[ "$mode" = pack ] || { echo "usage: cross_host_bundle.sh pack|verify DIR" >&2; exit 2; }
[ -n "${BOOT_COMPILER:-}" ] || BOOT_COMPILER=$(sh "$VETRA/tests/stdlib/support/runtime/toolchain.sh") || { echo "bundle: no compiler"; exit 1; }
export BOOT_COMPILER
T=$(mktemp -d "${TMPDIR:-/tmp}/bundle.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
mkdir -p "$DIR" || exit 99
sh "$HERE/build_unit.sh" "$HERE/determinism_encode.vtra" "$DIR/encode.bin" > "$T/build.log" 2>&1 || { echo "bundle: encode build failed"; cat "$T/build.log"; exit 1; }
env -i LC_ALL=C TZ=UTC "$DIR/encode.bin" > "$DIR/expected.out" 2> "$T/err" || { echo "bundle: encode run failed"; cat "$T/err"; exit 1; }
frames=$(grep -c '^frame ' "$DIR/expected.out")
[ "$frames" -gt 0 ] || { echo "bundle: no frames"; exit 1; }
awk '/^frame / { printf "    d_decode_one(%s, %s, \"%s\");\n", $2, $3, $4 }' "$DIR/expected.out" > "$T/calls.txt"
awk -v calls="$T/calls.txt" '/@FRAMES@/ { while ((getline l < calls) > 0) print l; next } { print }' "$HERE/determinism_decode_template.vtra" > "$T/determinism_decode.vtra"
cp "$HERE/determinism_common.vtra" "$T/determinism_common.vtra"
sh "$HERE/build_unit.sh" "$T/determinism_decode.vtra" "$DIR/decode.bin" > "$T/build2.log" 2>&1 || { echo "bundle: decode build failed"; cat "$T/build2.log"; exit 1; }
awk '$1 == "input" { print $3, $4, $5 }' "$DIR/expected.out" > "$DIR/expected_decoded.txt"
cat > "$DIR/verify.sh" <<'VERIFY'
#!/bin/sh
# verify.sh : run the cross host determinism check of this bundle (see cross_host_bundle.sh in the repository).
D=$(cd "$(dirname "$0")" && pwd)
T=$(mktemp -d "${TMPDIR:-/tmp}/verify.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
echo "host: $(uname -srm)  cpu: $(awk -F': ' '/model name/ { print $2; exit }' /proc/cpuinfo 2>/dev/null)"
[ -f "$D/SHA256SUMS" ] && { (cd "$D" && sha256sum -c SHA256SUMS > "$T/sum" 2>&1) && echo "bundle files: checksums ok" || { echo "bundle files: CHECKSUM FAILURE"; cat "$T/sum"; exit 1; }; }
frames=$(grep -c '^frame ' "$D/expected.out")
rc=0
check() { # name, command prefix words...
    name=$1; shift
    if ! "$@" "$D/encode.bin" > "$T/enc.out" 2> "$T/enc.err"; then echo "$name: encode run FAILED"; rc=1; return; fi
    if ! cmp -s "$T/enc.out" "$D/expected.out"; then echo "$name: encode output DIFFERS from expected.out"; rc=1; return; fi
    if ! "$@" "$D/decode.bin" > "$T/dec.out" 2> "$T/dec.err"; then echo "$name: decode run FAILED"; rc=1; return; fi
    good=0; bad=0
    while read -r tag cfg which len dig; do
        [ "$tag" = decoded ] || continue
        want=$(awk -v w="$which" '$1 == w { print $2 " " $3 }' "$D/expected_decoded.txt")
        if [ "$want" = "$len $dig" ]; then good=$((good + 1)); else bad=$((bad + 1)); fi
    done < "$T/dec.out"
    if [ "$good" -eq "$frames" ] && [ "$bad" -eq 0 ]; then echo "$name: ok ($frames frames, encode bytes equal, every decode exact)"; else echo "$name: decode $good of $frames exact, $bad differ"; rc=1; fi
}
check plain env -i LC_ALL=C TZ=UTC
check locale_and_zone env -i LC_ALL=en_US.UTF-8 TZ=Asia/Tokyo
check cpu_features_masked env -i LC_ALL=C TZ=UTC GLIBC_TUNABLES=glibc.cpu.hwcaps=-AVX2,-AVX512F,-AVX512VL,-BMI2,-ERMS,-FSRM
if command -v taskset > /dev/null 2>&1 && [ -r /proc/cpuinfo ]; then
    n=$(grep -c '^processor' /proc/cpuinfo); c=0
    while [ "$c" -lt "$n" ] && [ "$c" -lt "${MAX_CORES:-64}" ]; do
        check "core_$c" env -i LC_ALL=C TZ=UTC taskset -c "$c"
        c=$((c + 1))
    done
fi
[ "$rc" -eq 0 ] && echo "cross host determinism bundle: ok" || echo "cross host determinism bundle: FAILED"
exit $rc
VERIFY
(cd "$DIR" && sha256sum encode.bin decode.bin expected.out expected_decoded.txt verify.sh > SHA256SUMS)
echo "bundle written to $DIR ($frames frames); run: sh $DIR/verify.sh"
