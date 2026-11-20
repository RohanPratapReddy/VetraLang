#!/bin/sh
# run.sh : build the bootstrap compiler, compile every check unit of this folder against std/core and platform/vbf and run it in this folder (the fixtures are read from here).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
export LC_ALL=C
RUN=$(mktemp -d "${TMPDIR:-/tmp}/vbftest.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
if [ -d "$VETRA/platform/vdk/seed" ]; then
    SEED=$VETRA/platform/vdk/seed/build.sh; UNIT=$VETRA/platform/vdk/compiler/unit/compiler.vtra; LIB=$VETRA/platform/vdk/lib
else
    SEED=$VETRA/platform/vdk/seed/build.sh; UNIT=$VETRA/platform/vdk/compiler/unit/compiler.vtra; LIB=$VETRA/bootstrap/lib
fi
if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$SEED" release "$RUN/prim") || { echo "run.sh: primitive build failed"; exit 1; }
    "$PRIM" "$UNIT" -o "$RUN/boot" --arena-mb 64 || { echo "run.sh: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot; export BOOT_COMPILER
fi
BUILD() { sh "$HERE/../../tools/boot_vpi.sh" "$1" -o "$2" --arena-mb 64 --root sc="$VETRA/std/core" --root vbf="$VETRA/platform/vbf" --root bt="$LIB" --root tk="$VETRA/tests/stdlib/support_text"; }
BUILD "$HERE/check.vtra" "$RUN/check" || { echo "run.sh: build failed"; exit 1; }
cd "$HERE" && "$RUN/check" < /dev/null || exit 1
BUILD "$HERE/check_version.vtra" "$RUN/check_version" || { echo "run.sh: version build failed"; exit 1; }
"$RUN/check_version" < /dev/null || exit 1
BUILD "$HERE/check_fill.vtra" "$RUN/check_fill" || { echo "run.sh: fill build failed"; exit 1; }
"$RUN/check_fill" < /dev/null
BUILD "$HERE/check_rigorous.vtra" "$RUN/check_rigorous" || { echo "run.sh: rigorous build failed"; exit 1; }
(cd "$HERE" && "$RUN/check_rigorous" < /dev/null) > "$RUN/rig.out" || { cat "$RUN/rig.out"; exit 1; }
grep -c '^ok ' "$RUN/rig.out" | sed 's/^/rigorous ok: /'
# mutation check: a wrong expected checksum must make the rigorous harness fail
sed 's/^\(\$fn:"main"() -> int64 {\)$/\1/; s/var: uint64 want <- [0-9]*;/var: uint64 want <- 1;/' "$HERE/check_rigorous.vtra" > "$RUN/mut.vtra"
BUILD "$RUN/mut.vtra" "$RUN/mut" || { echo "run.sh: mutant build failed"; exit 1; }
if (cd "$HERE" && "$RUN/mut" < /dev/null > /dev/null); then echo "FAIL mutant passed"; exit 1; else echo "ok mutant rejected"; fi
# globals, constants, data blobs, pointer and float operations
BUILD "$HERE/check_data_floats.vtra" "$RUN/check_data_floats" || { echo "run.sh: data floats build failed"; exit 1; }
(cd "$HERE" && "$RUN/check_data_floats" < /dev/null) > "$RUN/df.out"; ST=$?
grep -v '^ok ' "$RUN/df.out"
[ "$ST" -eq 0 ] || { echo "run.sh: check_data_floats failed"; exit 1; }
echo "check_data_floats ok: $(grep -c '^ok ' "$RUN/df.out") checks"
# atomic operations, fences and vector operations
BUILD "$HERE/check_atomic_vector.vtra" "$RUN/check_atomic_vector" || { echo "run.sh: atomic vector build failed"; exit 1; }
(cd "$HERE" && "$RUN/check_atomic_vector" < /dev/null) > "$RUN/av.out"; ST=$?
grep -v '^ok ' "$RUN/av.out"
[ "$ST" -eq 0 ] || { echo "run.sh: check_atomic_vector failed"; exit 1; }
echo "check_atomic_vector ok: $(grep -c '^ok ' "$RUN/av.out") checks"
# revision 2.1 and 2.2: stream form, merge, async pipeline, optional sections, inode structure
for U in check_stream check_records check_passes; do
    BUILD "$HERE/$U.vtra" "$RUN/$U" || { echo "run.sh: $U build failed"; exit 1; }
    (cd "$HERE" && "$RUN/$U" < /dev/null) > "$RUN/$U.out"; ST=$?
    grep -v '^ok ' "$RUN/$U.out"
    [ "$ST" -eq 0 ] || { echo "run.sh: $U failed"; exit 1; }
    echo "$U ok: $(grep -c '^ok ' "$RUN/$U.out") checks"
done
# mutation rows: a wrong oracle value must be rejected
sed 's/b52e0252533bfb2671c5c245d51105cc8c12d27f6f48b4988d14687f808c1ff7/b52e0252533bfb2671c5c245d51105cc8c12d27f6f48b4988d14687f808c1ff8/' "$HERE/check_stream.vtra" > "$RUN/mut_stream.vtra"
BUILD "$RUN/mut_stream.vtra" "$RUN/mut_stream" || { echo "run.sh: stream mutant build failed"; exit 1; }
if (cd "$HERE" && "$RUN/mut_stream" < /dev/null > /dev/null); then echo "FAIL stream mutant passed"; exit 1; else echo "ok stream mutant rejected"; fi
sed 's/"0b0501000000000b0120010301000e/"0b0501000000000b0120010301000f/' "$HERE/check_records.vtra" > "$RUN/mut_records.vtra"
BUILD "$RUN/mut_records.vtra" "$RUN/mut_records" || { echo "run.sh: records mutant build failed"; exit 1; }
if (cd "$HERE" && "$RUN/mut_records" < /dev/null > /dev/null); then echo "FAIL records mutant passed"; exit 1; else echo "ok records mutant rejected"; fi
sed 's/"pass_inline.vbfs", 1, 3, 0, 0, 0)/"pass_inline.vbfs", 1, 4, 0, 0, 0)/' "$HERE/check_passes.vtra" > "$RUN/mut_passes.vtra"
BUILD "$RUN/mut_passes.vtra" "$RUN/mut_passes" || { echo "run.sh: passes mutant build failed"; exit 1; }
if (cd "$HERE" && "$RUN/mut_passes" < /dev/null > /dev/null); then echo "FAIL passes mutant passed"; exit 1; else echo "ok passes mutant rejected"; fi
sed 's/"vbf_pass_dce_unused"//; s/"merge_ab.vbfs"/"merge_a.vbfs"/' "$HERE/check_passes.vtra" > "$RUN/mut_merge.vtra"
BUILD "$RUN/mut_merge.vtra" "$RUN/mut_merge" || { echo "run.sh: merge mutant build failed"; exit 1; }
if (cd "$HERE" && "$RUN/mut_merge" < /dev/null > /dev/null); then echo "FAIL merge mutant passed"; exit 1; else echo "ok merge mutant rejected"; fi
