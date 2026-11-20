#!/bin/sh
# tests/platform/vvm/interpreter/selfcheck/run.sh : layer "selfcheck" = the harness must fail when an expectation is wrong. Copies one case of each case-driven layer into a
# scratch tree, corrupts its expectation, runs the layer's own run.sh there and requires a non-zero exit status and a FAIL line.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
t_init selfcheck
D=$T_DIR
SRC=$(cd "$HERE/.." && pwd)
mk() {   # mk <layer> <case files...>: scratch tree with lib.sh, the layer's run.sh and the named files
    layer=$1; shift
    rm -rf "$D/tree"; mkdir -p "$D/tree/$layer"
    cp "$SRC/lib.sh" "$D/tree/"; cp "$SRC/$layer/run.sh" "$D/tree/$layer/"
    for f in "$@"; do mkdir -p "$D/tree/$layer/$(dirname "$f")"; cp "$SRC/$layer/$f" "$D/tree/$layer/$f"; done
    [ -d "$SRC/$layer/lib" ] && cp -r "$SRC/$layer/lib" "$D/tree/$layer/"
}
expect_fail() {   # expect_fail <name> <layer>
    VETRA_ROOT=$T_ROOT sh "$D/tree/$2/run.sh" > "$D/lo" 2>&1; rc=$?
    if [ "$rc" != 0 ] && grep -q '^FAIL' "$D/lo"; then t_pass "$1"; else t_fail "$1" "harness did not fail on a wrong expectation (exit $rc)"; fi
}
expect_pass() {
    VETRA_ROOT=$T_ROOT sh "$D/tree/$2/run.sh" > "$D/lo" 2>&1; rc=$?
    if [ "$rc" = 0 ]; then t_pass "$1"; else t_fail "$1" "unmodified copy failed: $(head -c 200 "$D/lo" | tr '\n' '|')"; fi
}
mk machine hello.vasm hello.out hello.rc; expect_pass machine_control machine
printf 'goodbye\n' > "$D/tree/machine/hello.out"; expect_fail machine_wrong_stdout machine
mk machine hello.vasm hello.out hello.rc; echo 3 > "$D/tree/machine/hello.rc"; expect_fail machine_wrong_status machine
mk machine div_by_zero.vasm div_by_zero.out div_by_zero.rc div_by_zero.err; printf 'vetra: runtime trap (memory)\n' > "$D/tree/machine/div_by_zero.err"; expect_fail machine_wrong_stderr machine
mk arithmetic add_edge.vasm add_edge.out; expect_pass arithmetic_control arithmetic
printf '\001' | dd of="$D/tree/arithmetic/add_edge.out" bs=1 seek=0 conv=notrunc 2>/dev/null; expect_fail arithmetic_wrong_result arithmetic
mk verifier reject/bad_magic.vasm reject/bad_magic.expect; echo 'header: fn=- pc=0 something else' > "$D/tree/verifier/reject/bad_magic.expect"; expect_fail verifier_wrong_payload verifier
mk verifier reject/bad_magic.vasm reject/bad_magic.expect; echo 'bad magic' > /dev/null; rm "$D/tree/verifier/reject/bad_magic.expect"; echo 'header: fn=- pc=0 bad magic' > "$D/tree/verifier/reject/bad_magic.expect"
mk verifier accept/minimal.vasm; printf '.module "m"\n.fn 0 "main" nregs 1 argc 0 nret 1\n RET v0\n.end\n' > "$D/tree/verifier/accept/minimal.vasm"; expect_fail verifier_wrong_accept verifier
# ---- the layers added with the bytecode compiler
mkdbg() { rm -rf "$D/tree"; mkdir -p "$D/tree/debugger/programs"; cp "$SRC/lib.sh" "$D/tree/"; cp "$SRC/debugger/run.sh" "$D/tree/debugger/"; cp "$SRC/debugger/programs/sum_loop.vtra" "$D/tree/debugger/programs/"; cp "$SRC/debugger/$1.dbg" "$SRC/debugger/$1.out" "$D/tree/debugger/"; }
mkdbg break_function; expect_pass debugger_control debugger
mkdbg break_function; sed -i 's/pc=0 line=2/pc=0 line=3/' "$D/tree/debugger/break_function.out"; expect_fail debugger_wrong_transcript debugger
mkdbg run_to_exit; sed -i 's/status 10/status 11/' "$D/tree/debugger/run_to_exit.out"; expect_fail debugger_wrong_status debugger
mkbc() {
    rm -rf "$D/tree"; mkdir -p "$D/tree/bytecode_compiler/constructs" "$D/tree/debugger/programs"
    cp "$SRC/lib.sh" "$D/tree/"; cp "$SRC/bytecode_compiler/run.sh" "$SRC/bytecode_compiler/probes.tbl" "$SRC/bytecode_compiler/hashes.txt" "$D/tree/bytecode_compiler/"
    for c in return_constant recursion six_arguments while_loop string_literal; do cp "$SRC/bytecode_compiler/constructs/$c".* "$D/tree/bytecode_compiler/constructs/"; done
    cp "$SRC/debugger/programs/div_trap.vtra" "$D/tree/debugger/programs/"
    awk 'NR <= 5' "$SRC/bytecode_compiler/probes.tbl" > "$D/tree/bytecode_compiler/probes.tbl"
}
mkbc; expect_pass bytecode_control bytecode_compiler
mkbc; sed -i 's/LOAD_IMM v0, 7/LOAD_IMM v0, 8/' "$D/tree/bytecode_compiler/constructs/return_constant.dis"; expect_fail bytecode_wrong_listing bytecode_compiler
mkbc; sed -i 's/rc=1$/rc=0/' "$D/tree/bytecode_compiler/probes.tbl"; expect_fail bytecode_wrong_probe bytecode_compiler
mkbc; printf '0000000000000000000000000000000000000000000000000000000000000000 return_constant\n' > "$D/tree/bytecode_compiler/hashes.txt"; expect_fail bytecode_wrong_hash bytecode_compiler
# the differential layer must fail when the machine misbehaves: a wrapper that corrupts the standard output of exec
mkdiff() {
    rm -rf "$D/tree" "$D/corpus"; mkdir -p "$D/tree/differential" "$D/corpus/end_to_end"
    cp "$SRC/lib.sh" "$SRC/compare.sh" "$D/tree/"; cp "$SRC/differential/run.sh" "$SRC/differential/skip.txt" "$D/tree/differential/"
    cp "$SRC/../../vdk/seed/end_to_end/hello".* "$D/corpus/end_to_end/"
}
mkdiff
PRIMITIVE_CORPUS=$D/corpus DIFF_ONLY=end_to_end VETRA_ROOT=$T_ROOT sh "$D/tree/differential/run.sh" > "$D/lo" 2>&1; rc=$?
if [ "$rc" = 0 ]; then t_pass differential_control; else t_fail differential_control "unmodified copy failed: $(head -c 200 "$D/lo" | tr '\n' '|')"; fi
cat > "$D/fakevm" <<FAKE
#!/bin/sh
if [ "\$1" = exec ]; then "$VMTOOL" "\$@"; rc=\$?; echo extra; exit \$rc; fi
exec "$VMTOOL" "\$@"
FAKE
VMTOOL=$D/fakevm PRIMITIVE_CORPUS=$D/corpus DIFF_ONLY=end_to_end VETRA_ROOT=$T_ROOT sh "$D/tree/differential/run.sh" > "$D/lo" 2>&1; rc=$?
if [ "$rc" != 0 ] && grep -q '^FAIL' "$D/lo"; then t_pass differential_wrong_stdout; else t_fail differential_wrong_stdout "harness did not fail on corrupted machine output (exit $rc)"; fi
cat > "$D/fakevm2" <<FAKE
#!/bin/sh
if [ "\$1" = exec ]; then "$VMTOOL" "\$@"; exit 7; fi
exec "$VMTOOL" "\$@"
FAKE
VMTOOL=$D/fakevm2 PRIMITIVE_CORPUS=$D/corpus DIFF_ONLY=end_to_end VETRA_ROOT=$T_ROOT sh "$D/tree/differential/run.sh" > "$D/lo" 2>&1; rc=$?
if [ "$rc" != 0 ] && grep -q '^FAIL' "$D/lo"; then t_pass differential_wrong_status; else t_fail differential_wrong_status "harness did not fail on a wrong exit status (exit $rc)"; fi
t_summary
