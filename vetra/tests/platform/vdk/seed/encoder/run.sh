#!/bin/sh
# tests/platform/vdk/seed/encoder/run.sh : known answers of the stage 0 instruction encoder (seed/src/encoder.inc).
#   cases.table   one encoder driver input per line, '|', the bytes GNU as produced (oracle, private: gen_encoder_cases.sh)
#   classes.table one construct emitter class per line (emitter_forms.inc), '|', the bytes GNU as produced
#   decode.table  forms GNU as encodes differently (flag D): driver input, '|', disassembly text of GNU as's encoding
# Checks: (1) the generated data files (seed/src/encoder_tables.inc, emitter_forms_data.inc) are reproducible from
# platform/vdk/tools/encoder_forms_*.table and encoder_classes.table; (2) every case of cases.table encodes to the expected
# bytes; (3) every class of classes.table emits the expected bytes; (4) the form listing has one line per form.
# With ENCODER_ORACLE=1 the two expectation tables are also regenerated with as + objdump and compared (needs binutils).
# Env: TMPDIR.  Exit 0 = all pass; one line per failure (at most 20 per check).
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../../.." && pwd)
VDK=$ROOT/platform/vdk
T=${TMPDIR:-/tmp}/encoder.$$
mkdir -p "$T"; trap 'rm -rf "$T"' EXIT
fail=0
bad() { echo "FAIL $1"; fail=$((fail+1)); }

mkdir -p "$T/src"
sh "$VDK/tools/gen_encoder_tables.sh" "$T/src" || bad "table generation failed"
cmp -s "$T/src/encoder_tables.inc" "$VDK/seed/src/encoder_tables.inc" || bad "seed/src/encoder_tables.inc is stale (run tools/gen_encoder_tables.sh)"
cmp -s "$T/src/emitter_forms_data.inc" "$VDK/seed/src/emitter_forms_data.inc" || bad "seed/src/emitter_forms_data.inc is stale (run tools/gen_encoder_tables.sh)"

DRV=$(sh "$VDK/seed/build.sh" enctest "$T/build") || { echo "FAIL encoder driver build"; exit 1; }

cut -d'|' -f1 "$HERE/cases.table" > "$T/in"
cut -d'|' -f2 "$HERE/cases.table" > "$T/exp"
"$DRV" < "$T/in" > "$T/got"
nin=$(wc -l < "$T/in"); ngot=$(wc -l < "$T/got")
[ "$nin" = "$ngot" ] || bad "cases: $nin inputs but $ngot outputs"
paste -d'|' "$T/in" "$T/exp" "$T/got" | awk -F'|' '$2 != $3 { n++; if (n <= 20) print "FAIL case " NR ": " $1 " expected " $2 " got " $3 } END { if (n > 0) print "FAIL cases: " n " mismatches" }' > "$T/cmp"
if [ -s "$T/cmp" ]; then cat "$T/cmp"; fail=$((fail+1)); fi

cut -d'|' -f2 "$HERE/classes.table" > "$T/cexp"
"$DRV" classes < /dev/null > "$T/cgot"
paste -d'|' "$HERE/classes.table" "$T/cgot" | awk -F'|' '$2 != $3 { n++; if (n <= 20) print "FAIL class " $1 " expected " $2 " got " $3 } END { if (n > 0) print "FAIL classes: " n " mismatches" }' > "$T/ccmp"
if [ -s "$T/ccmp" ]; then cat "$T/ccmp"; fail=$((fail+1)); fi
[ "$(wc -l < "$T/cgot")" = "$(wc -l < "$HERE/classes.table")" ] || bad "classes: output line count differs"

"$DRV" names < /dev/null > "$T/names"
want=$(awk -v mode=count -f "$VDK/tools/encoder_forms.awk" "$VDK"/tools/encoder_forms_*.table)
[ "$(wc -l < "$T/names")" = "$want" ] || bad "names: $(wc -l < "$T/names") forms listed, $want expected"


# (5) decode check: forms where GNU as prefers another encoding of the same instruction (flag D): the disassembly of the
# encoder's bytes must read exactly as the disassembly of GNU as's encoding (needs as and objdump)
if [ -s "$HERE/decode.table" ]; then
  if command -v as >/dev/null 2>&1 && command -v objdump >/dev/null 2>&1; then
    cut -d'|' -f1 "$HERE/decode.table" > "$T/din"
    "$DRV" < "$T/din" | awk '{ s = ".byte "; for (i = 1; i <= length($0); i += 2) s = s (i > 1 ? ", " : "") "0x" substr($0, i, 2); print s }' > "$T/dec.s"
    as --64 -o "$T/dec.o" "$T/dec.s" 2> "$T/dec.err" || bad "decode check: as failed"
    objdump -d -M x86-64,intel --insn-width=16 "$T/dec.o" | awk -F'\t' '/^ +[0-9a-f]+:\t/ { t = $3; sub(/ *#.*/, "", t); gsub(/ +/, " ", t); sub(/ +$/, "", t); print t }' > "$T/dgot"
    cut -d'|' -f2 "$HERE/decode.table" > "$T/dexp"
    paste -d'|' "$T/dexp" "$T/dgot" | awk -F'|' '$1 != $2 { n++; if (n <= 20) print "FAIL decode " NR ": expected [" $1 "] got [" $2 "]" } END { if (n > 0) print "FAIL decode: " n " mismatches" }' > "$T/dcmp"
    if [ -s "$T/dcmp" ]; then cat "$T/dcmp"; fail=$((fail+1)); fi
  else
    echo "SKIP decode check (as/objdump not found)"
  fi
fi

if [ "${ENCODER_ORACLE:-0}" = 1 ]; then
  sh "$VDK/tools/gen_encoder_cases.sh" "$T/cases.regen" 2> "$T/regen.err" && cmp -s "$T/cases.regen" "$HERE/cases.table" || bad "cases.table differs from a fresh oracle run"
  sh "$VDK/tools/gen_encoder_classes.sh" "$T/classes.regen" 2>> "$T/regen.err" && cmp -s "$T/classes.regen" "$HERE/classes.table" || bad "classes.table differs from a fresh oracle run"
fi
echo "encoder: $nin cases, $(wc -l < "$HERE/classes.table") classes, $want forms, $fail failing checks"
[ "$fail" = 0 ]
