#!/bin/sh
# Tests of the dictionary harness (tools/dictionary). Deterministic; temporary files live in a private directory removed at the end.
ROOT=$(cd "$(dirname "$0")/../../../../.." && pwd)
TOOLS=$ROOT/platform/vdk/tools/dictionary
DICT=$ROOT/platform/vdk/dictionary
T=$(mktemp -d "${TMPDIR:-/tmp}/dicttest.XXXXXX")
fails=0; passes=0
ok() { passes=$((passes+1)); }
bad() { fails=$((fails+1)); echo "FAIL: $1"; }
check() { if [ "$1" = 0 ]; then ok; else bad "$2"; fi; }
cleanup() { find "$T" -type f -exec rm -f {} + 2>/dev/null; find "$T" -depth -type d -exec rmdir {} + 2>/dev/null; }
trap cleanup EXIT

# matrix table: shape, candidate coverage, execution only for x86_64 Linux
TB=$DICT/targets.table
rows=$(grep -vc '^#' "$TB"); [ "$rows" -ge 50 ]; check $? "targets.table has at least fifty rows"
awk -F'|' '!/^#/ && NF!=13{exit 1}' "$TB"; check $? "targets.table has thirteen columns"
awk -F'|' '!/^#/ && $11=="yes" && !($2=="x86_64" && $3=="linux"){exit 1}' "$TB"; check $? "executable here only for x86_64 Linux"
awk -F'|' '!/^#/ && $1=="x86_64_linux_gnu" && $11!="yes"{exit 1}' "$TB"; check $? "x86_64 Linux is executable here"
for want in x86_64_windows_msvc aarch64_macos aarch64_ios riscv64_linux wasm_thirtytwo_wasi amdgcn_vega nvptx_hopper spirv_sixtyfour bpf hexagon; do
  grep -q "^$want|" "$TB"; check $? "target $want listed"
done
# probe is deterministic and reproduces the committed table
sh "$TOOLS/probe_targets.sh" --out "$T/targets.table" >/dev/null; check $? "probe runs"
cmp -s "$T/targets.table" "$TB"; check $? "probe output equals the committed table"

# harvest: rows, bytes, determinism
snip=$TOOLS/snippets/bit_ops
for tg in x86_64_linux_gnu aarch64_macos riscv64_linux wasm_thirtytwo_unknown x86_64_windows_msvc; do
  sh "$TOOLS/harvest.sh" "$snip" $tg > "$T/h.$tg" 2>/dev/null
  n=$(grep -vc '^#' "$T/h.$tg"); [ "$n" -ge 8 ]; check $? "harvest rows for $tg"
  awk -F'|' '!/^#/ && ($5=="" || $4==""){exit 1}' "$T/h.$tg"; check $? "harvest rows carry asm and hex for $tg"
  sh "$TOOLS/harvest.sh" "$snip" $tg > "$T/h2.$tg" 2>/dev/null; cmp -s "$T/h.$tg" "$T/h2.$tg"; check $? "harvest deterministic for $tg"
done
grep -q '|c_two|' "$T/h.x86_64_linux_gnu" && grep -q 'ir_two' "$T/h.x86_64_linux_gnu"; check $? "variants present"
grep -F 'swap_word|x86_64_linux_gnu|c_two|' "$T/h.x86_64_linux_gnu" | grep -q '|[0-9a-f]*0fc8[0-9a-f]*|'; check $? "known bytes of the byte swap on x86_64"
sh "$TOOLS/harvest.sh" "$TOOLS/snippets/call_args_few" x86_64_linux_gnu 2>/dev/null | grep -q 'R_X86_64_PLT32:sink'; check $? "call relocation recorded as a hole"
if grep -q 'cfi_' "$T"/h.*; then bad "cfi directives left in rows"; else ok; fi

# round trip: x86_64 Linux and a foreign target agree with llvm-mc (padding differences are reported, not hidden)
sh "$TOOLS/harvest.sh" "$TOOLS/snippets/switch_table" x86_64_linux_gnu 2>/dev/null | sh "$TOOLS/roundtrip.sh" > "$T/rt1"
grep -q '^# summary rows=[1-9]' "$T/rt1"; check $? "round trip summary x86_64"
! grep '^mismatch' "$T/rt1" | grep -qv '|gcc_'; check $? "round trip clean for the clang switch snippets (gcc rows may differ by jump relaxation)"
cat "$T"/h.aarch64_macos "$T"/h.riscv64_linux | sh "$TOOLS/roundtrip.sh" > "$T/rt2"
grep -q 'mismatch=0 ' "$T/rt2"; check $? "round trip clean for aarch64 macos and riscv64"
sh "$TOOLS/harvest.sh" "$TOOLS/snippets/atomic_rmw" x86_64_linux_gnu 2>/dev/null | sh "$TOOLS/roundtrip.sh" > "$T/rt3"
grep -q '^mismatch|.*|padding|' "$T/rt3" || grep -q 'mismatch=0 ' "$T/rt3"; check $? "alignment padding differences classified"

# jvm: opcode map and programs
sh "$TOOLS/jvm_semantics.sh" > "$T/jvm" 2>&1; check $? "jvm programs match their expectations"
n=$(grep -vc '^#' "$DICT/jvm_opcode_map.table"); [ "$n" -ge 200 ]; check $? "opcode map has about two hundred rows"
awk -F'|' '!/^#/ && $1==183 && $3!="invokespecial"{exit 1} !/^#/ && $1==0 && $3!="nop"{exit 1}' "$DICT/jvm_opcode_map.table"; check $? "opcode map anchors"

# gcc against clang
sh "$TOOLS/gcc_clang_diff.sh" > "$T/diff" 2>&1; check $? "gcc and clang outputs agree"
[ "$(grep -c '|same|' "$T/diff")" -ge 5 ]; check $? "five differential programs"

# pilot: forty snippets, subset rendering, committed output complete
[ "$(ls "$TOOLS"/snippets/*.c "$TOOLS"/snippets/*.cpp | wc -l)" -eq 40 ]; check $? "forty pilot snippets"
sh "$TOOLS/pilot.sh" --targets "x86_64_linux_gnu riscv64_linux" --out "$T/pilot" --roundtrip > "$T/pilot.log" 2>&1; check $? "pilot runs on a subset"
[ -s "$T/pilot/riscv64_linux.csv" ] && head -1 "$T/pilot/riscv64_linux.csv" | grep -q '^catalog_id,target,variant,asm,hex,relocations,clobbers'; check $? "csv header"
c=$(awk -F'|' '$1=="riscv64_linux"{print $3}' "$T/pilot/coverage.table"); [ "${c:-0}" -ge 35 ]; check $? "riscv64 covers most snippets"
c=$(grep -c . "$DICT/pilot/coverage.table"); [ "$c" -ge 50 ]; check $? "committed coverage lists all compiling targets"
for t in $(awk -F'|' '!/^#/ && $9=="yes"{print $1}' "$TB"); do [ -s "$DICT/pilot/$t.csv" ] || { bad "committed pilot csv missing for $t"; }; done

# naming rules for the new files
bad_names=$(find "$TOOLS" "$ROOT/tests/platform/vdk/dictionary/harness" "$DICT" -type f | sed 's|.*/||' | sed 's/x86_64//g; s/aarch64//g; s/riscv64//g; s/int128//g' | grep '[0-9]')
[ -z "$bad_names" ]; check $? "no digits in file names: $bad_names"
w1=dm; w2=pha; w3=pla; w4=sta
words=$(grep -rilE "\\.${w1}p|\\b${w2}se\\b|\\b${w3}n\\b|\\b${w4}ge\\b" "$TOOLS" "$ROOT/tests/platform/vdk/dictionary/harness" --include='*.sh' --include='*.awk' --include='*.md' --include='*.spec' 2>/dev/null)
[ -z "$words" ]; check $? "no banned words or private folder references: $words"

echo "dictionary_harness: passed=$passes failed=$fails"
[ "$fails" = 0 ]
