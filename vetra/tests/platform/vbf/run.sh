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
BUILD() { sh "$HERE/../../tools/boot_vpi.sh" "$1" -o "$2" --arena-mb 64 --root sc="$VETRA/std/core" --root vbf="${VBF_ROOT:-$VETRA/platform/vbf}" --root cr="$VETRA/std/crypto" --root vdk="$VETRA/platform/vdk" --root bt="$LIB" --root tk="$VETRA/tests/stdlib/support/text"; }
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
# float math, number theory and complex operations (doc 29)
BUILD "$HERE/check_fmath.vtra" "$RUN/check_fmath" || { echo "run.sh: fmath build failed"; exit 1; }
(cd "$HERE" && "$RUN/check_fmath" < /dev/null) > "$RUN/fm.out"; ST=$?
grep -v '^ok ' "$RUN/fm.out"
[ "$ST" -eq 0 ] || { echo "run.sh: check_fmath failed"; exit 1; }
echo "check_fmath ok: $(grep -c '^ok ' "$RUN/fm.out") checks"
# derivative rule table (gradient_rules): validation against the operation table, coverage
sh "$VETRA/platform/vbf/gradient_rules/check_rules.sh" || exit 1
BUILD "$HERE/check_gradient_rules.vtra" "$RUN/check_gradient_rules" || { echo "run.sh: gradient rules build failed"; exit 1; }
(cd "$HERE" && "$RUN/check_gradient_rules" < /dev/null) > "$RUN/gr.out"; ST=$?
grep -v '^ok ' "$RUN/gr.out"
[ "$ST" -eq 0 ] || { echo "run.sh: check_gradient_rules failed"; exit 1; }
echo "check_gradient_rules ok: $(grep -c '^ok ' "$RUN/gr.out") checks"
# canonical_dataflow and the semantic hash
BUILD "$HERE/check_dataflow.vtra" "$RUN/check_dataflow" || { echo "run.sh: dataflow build failed"; exit 1; }
(cd "$HERE" && "$RUN/check_dataflow" < /dev/null) > "$RUN/df.out"; ST=$?
grep -v '^ok ' "$RUN/df.out"
[ "$ST" -eq 0 ] || { echo "run.sh: check_dataflow failed"; exit 1; }
echo "check_dataflow ok: $(grep -c '^ok ' "$RUN/df.out") checks"
# GRAD and SEMH optional sections
BUILD "$HERE/check_grad_link.vtra" "$RUN/check_grad_link" || { echo "run.sh: grad link build failed"; exit 1; }
(cd "$HERE" && "$RUN/check_grad_link" < /dev/null) > "$RUN/gl.out"; ST=$?
grep -v '^ok ' "$RUN/gl.out"
[ "$ST" -eq 0 ] || { echo "run.sh: check_grad_link failed"; exit 1; }
echo "check_grad_link ok: $(grep -c '^ok ' "$RUN/gl.out") checks"
# hex cells (module_hex)
BUILD "$HERE/check_module_hex.vtra" "$RUN/check_module_hex" || { echo "run.sh: module_hex build failed"; exit 1; }
(cd "$HERE" && "$RUN/check_module_hex" < /dev/null) > "$RUN/mh.out"; ST=$?
grep -v '^ok ' "$RUN/mh.out"
[ "$ST" -eq 0 ] || { echo "run.sh: check_module_hex failed"; exit 1; }
echo "check_module_hex ok: $(grep -c '^ok ' "$RUN/mh.out") checks"
# indirect calls (call.ind) and function addresses (faddr)
BUILD "$HERE/check_call_ind.vtra" "$RUN/check_call_ind" || { echo "run.sh: call_ind build failed"; exit 1; }
(cd "$HERE" && "$RUN/check_call_ind" < /dev/null) > "$RUN/ci.out"; ST=$?
grep -v '^ok ' "$RUN/ci.out"
[ "$ST" -eq 0 ] || { echo "run.sh: check_call_ind failed"; exit 1; }
echo "check_call_ind ok: $(grep -c '^ok ' "$RUN/ci.out") checks"
# function catalog: identification of the functions of a module from the generated index (platform/vbf/function_catalog)
# the function index is a generated file (not tracked): build it from the CSV when absent
IDX=$VETRA/../docs/adv-math-calc/calculus/grad/derivatives-function-index.table
[ -f "$IDX" ] || sh "$VETRA/platform/vbf/function_catalog/cli/build_index.sh" -o "$IDX" 2>/dev/null || { echo "run.sh: index build failed"; exit 1; }
BUILD "$HERE/check_catalog.vtra" "$RUN/check_catalog" || { echo "run.sh: catalog build failed"; exit 1; }
(cd "$HERE" && "$RUN/check_catalog" < /dev/null) > "$RUN/cat.out"; ST=$?
grep -v '^ok ' "$RUN/cat.out"
[ "$ST" -eq 0 ] || { echo "run.sh: check_catalog failed"; exit 1; }
echo "check_catalog ok: $(grep -c '^ok ' "$RUN/cat.out") checks"
# the committed index is the one the builder writes from the CSV (reproducible: same bytes), and every converted form identifies back to its row
BUILD "$VETRA/platform/vbf/function_catalog/cli/build_main.vtra" "$RUN/catalog_build" || { echo "run.sh: catalog builder build failed"; exit 1; }
CSVDIR=$VETRA/../docs/adv-math-calc/calculus/grad
sh "$VETRA/platform/vbf/function_catalog/cli/build_index.sh" -b "$RUN/catalog_build" -o "$RUN/index.table" -f "$RUN/forms.tsv" 2> "$RUN/index.err" || { cat "$RUN/index.err"; echo "run.sh: index build failed"; exit 1; }
cmp -s "$RUN/index.table" "$CSVDIR/derivatives-function-index.table" || { echo "FAIL the committed function index is stale (run function_catalog/cli/build_index.sh)"; exit 1; }
echo "ok function index is current"
BUILD "$VETRA/platform/vbf/function_catalog/cli/identify_main.vtra" "$RUN/catalog_identify" || { echo "run.sh: catalog driver build failed"; exit 1; }
{ echo "index $CSVDIR/derivatives-function-index.table"; echo tsv; cat "$RUN/forms.tsv"; } | "$RUN/catalog_identify" > "$RUN/self.out"
cat "$RUN/self.out"
grep -q ' pid_missing=0 ' "$RUN/self.out" && grep -q ' rate=100.00$' "$RUN/self.out" || { echo "FAIL function catalog self consistency"; exit 1; }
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
# transport of VBF over the unified value container (platform/vbf/transport): round trips, tamper cases, replay, work messages
BUILD "$HERE/check_transport.vtra" "$RUN/check_transport" || { echo "run.sh: transport build failed"; exit 1; }
(cd "$HERE" && "$RUN/check_transport" < /dev/null) > "$RUN/transport.out"; ST=$?
grep -v '^ok ' "$RUN/transport.out"
[ "$ST" -eq 0 ] || { echo "run.sh: check_transport failed"; exit 1; }
echo "check_transport ok: $(grep -c '^ok ' "$RUN/transport.out") checks"
sed 's/ct_want_len <- 1725;/ct_want_len <- 1726;/' "$HERE/check_transport.vtra" > "$RUN/mut_transport.vtra"
BUILD "$RUN/mut_transport.vtra" "$RUN/mut_transport" || { echo "run.sh: transport mutant build failed"; exit 1; }
if (cd "$HERE" && "$RUN/mut_transport" < /dev/null > /dev/null); then echo "FAIL transport mutant passed"; exit 1; else echo "ok transport mutant rejected"; fi
# a weakened receiver (the mode policy check removed) must fail the tamper and downgrade checks
cp -r "$VETRA/platform/vbf" "$RUN/vbfmut" || exit 1
sed 's/^    \$if (h.sealed != (keys.mode & 1).*$//' "$VETRA/platform/vbf/transport/wire.vtra" > "$RUN/vbfmut/transport/wire.vtra"
cmp -s "$RUN/vbfmut/transport/wire.vtra" "$VETRA/platform/vbf/transport/wire.vtra" && { echo "FAIL weakened receiver mutation did not apply"; exit 1; }
VBF_ROOT=$RUN/vbfmut BUILD "$HERE/check_transport.vtra" "$RUN/mut_weak" || { echo "run.sh: weakened receiver build failed"; exit 1; }
if (cd "$HERE" && "$RUN/mut_weak" < /dev/null > /dev/null); then echo "FAIL weakened receiver passed"; exit 1; else echo "ok weakened receiver rejected"; fi
# the pipeline wiring over pipes (vdk_pipeline_send and vdk_pipeline_receive through transport_main)
export HERE VETRA RUN
. "$HERE/transport_cli.sh" || exit 1
