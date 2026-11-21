#!/bin/sh
# cross_host_determinism.sh : compress on one host, decode on another, compare bytes. NOT part of the default gate (run.sh); run it by hand or in a release check.
#   1. builds determinism_encode (fixed inputs, fixed codec configurations; prints digests and the frames as hex) and runs it on host A and on host B: the two outputs must be byte for byte equal;
#   2. makes a decode unit from the frames printed by host A and runs it on host B: every restored buffer must have the digest of the input printed by host A.
# Hosts: HOST_A_RUN and HOST_B_RUN are command prefixes that run a program on that host (examples: "ssh user@hosta", "ssh -p 2222 user@hostb"); the program path must be the same on both, so STAGE_DIR (default: a scratch folder) has to be visible from both (shared file system), or copied there beforehand. Defaults run both sides on this machine with different environments (a local rehearsal: different locale and time zone, no inherited variables), which proves nothing across CPUs but checks the script and the independence from the environment.
# Environment: BOOT_COMPILER (a ready compiler; else the toolchain script builds it), TMPDIR, STAGE_DIR, HOST_A_RUN, HOST_B_RUN. Exit 0 only when every comparison holds.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../.." && pwd)
[ -n "${BOOT_COMPILER:-}" ] || BOOT_COMPILER=$(sh "$VETRA/tests/stdlib/support/runtime/toolchain.sh") || { echo "determinism: no compiler"; exit 1; }
export BOOT_COMPILER
HOST_A_RUN=${HOST_A_RUN-env -i LC_ALL=C TZ=UTC}
HOST_B_RUN=${HOST_B_RUN-env -i LC_ALL=en_US.UTF-8 TZ=Asia/Tokyo}
T=$(mktemp -d "${TMPDIR:-/tmp}/crosshost.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
STAGE=${STAGE_DIR:-$T}
mkdir -p "$STAGE" || exit 99
sh "$HERE/build_unit.sh" "$HERE/determinism_encode.vtra" "$STAGE/determinism_encode.bin" > "$T/build.log" 2>&1 || { echo "determinism: build failed"; cat "$T/build.log"; exit 1; }
# shellcheck disable=SC2086
$HOST_A_RUN "$STAGE/determinism_encode.bin" > "$T/a.out" 2> "$T/a.err" || { echo "determinism: host A run failed"; cat "$T/a.err"; exit 1; }
# shellcheck disable=SC2086
$HOST_B_RUN "$STAGE/determinism_encode.bin" > "$T/b.out" 2> "$T/b.err" || { echo "determinism: host B run failed"; cat "$T/b.err"; exit 1; }
rc=0
frames=$(grep -c '^frame ' "$T/a.out")
if cmp -s "$T/a.out" "$T/b.out" && [ "$frames" -gt 0 ]; then echo "encode: host A and host B outputs equal ($frames frames, $(wc -c < "$T/a.out") bytes)"; else echo "encode: MISMATCH between host A and host B"; diff "$T/a.out" "$T/b.out" | cut -c1-120 | head -10; rc=1; fi
# the decode unit: one d_decode_one call per frame line of host A
awk '/^frame / { printf "    d_decode_one(%s, %s, \"%s\");\n", $2, $3, $4 }' "$T/a.out" > "$T/calls.txt"
awk -v calls="$T/calls.txt" '/@FRAMES@/ { while ((getline l < calls) > 0) print l; next } { print }' "$HERE/determinism_decode_template.vtra" > "$T/determinism_decode.vtra"
cp "$HERE/determinism_common.vtra" "$T/determinism_common.vtra"
sh "$HERE/build_unit.sh" "$T/determinism_decode.vtra" "$STAGE/determinism_decode.bin" > "$T/build2.log" 2>&1 || { echo "determinism: decode build failed"; cat "$T/build2.log"; exit 1; }
# shellcheck disable=SC2086
$HOST_B_RUN "$STAGE/determinism_decode.bin" > "$T/c.out" 2> "$T/c.err" || { echo "determinism: host B decode run failed"; cat "$T/c.err"; exit 1; }
good=0; bad=0
while read -r tag cfg which len dig; do
    [ "$tag" = decoded ] || continue
    want=$(awk -v w="$which" '$1 == "input" && $3 == w { print $4 " " $5 }' "$T/a.out")
    if [ "$want" = "$len $dig" ]; then good=$((good + 1)); else bad=$((bad + 1)); echo "decode: configuration $cfg input $which differs"; fi
done < "$T/c.out"
if [ "$good" -eq "$frames" ] && [ "$bad" -eq 0 ]; then echo "decode: host B restored all $good frames of host A exactly"; else echo "decode: $good of $frames restored, $bad differ"; rc=1; fi
grep -c '^error ' "$T/c.out" | sed 's/^/decode errors: /'
[ "$rc" -eq 0 ] && echo "cross host determinism: ok" || echo "cross host determinism: FAILED"
exit $rc
