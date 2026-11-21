#!/bin/sh
# tests/platform/vvm/interpreter/tables/run.sh : layer "tables" = the instruction set table and everything generated from it. Checks: the committed generated files are
# current, the unit is current, every doc-assigned opcode of docs/engines/interpreter-engine.md is present in isa.tbl with the same byte and mnemonic,
# rows beyond the document never collide with document rows, row counts, every integer-profile opcode has a handler, and the assembler encodes known words exactly.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
t_init tables
D=$T_DIR
E=$T_ENGINE
TBL=$E/spec/isa.tbl
t_exec sh "$E/tools/gen_isa.sh" --check; t_assert_rc generated_isa_current 0
t_exec sh "$E/tools/gen_messages.sh" --check; t_assert_rc generated_messages_current 0
t_exec sh "$E/build.sh" --check; t_assert_rc unit_current 0
# uniqueness and format
awk '{ sub(/#.*/, ""); if (NF == 0) next; if (NF != 10) bad++; if ($1 in b) bad++; b[$1] = 1; if ($2 in n) bad++; n[$2] = 1 } END { exit bad > 0 }' "$TBL"; t_assert_rc rows_well_formed 0
# doc rows: extract "| `0xNN` | `NAME`" style cells from the engine document (first byte and first mnemonic of each row, plus the explicit
# "`0x17` `ADD_I64_CHK` / `SUB_I64_CHK` (`0x18`)" forms handled by the second extractor below)
DOC=$T_ROOT/../docs/engines/interpreter-engine.md
if [ -f "$DOC" ]; then
    awk '/^\| `0x[0-9A-F][0-9A-F]` \| `[A-Z0-9_]+`/ { b = $2; gsub(/[`|]/, "", b); m = $4; gsub(/[`|]/, "", m); sub(/^0x/, "", b); print b, m }' "$DOC" > "$D/docrows"
    # "`0x85` `SHL` / `0x86` `SHR` ..." : every "`0xNN` `NAME`" pair on a table row
    grep '^| ' "$DOC" | grep -o '`0x[0-9A-F][0-9A-F]` `[A-Z][A-Z0-9_]*`' | sed 's/[`]//g; s/^0x//' >> "$D/docrows"
    grep '^| ' "$DOC" | grep -o '`[A-Z][A-Z0-9_]*` (`0x[0-9A-F][0-9A-F]`)' | sed 's/[`()]//g; s/^\([A-Z0-9_]*\) 0x\(..\)$/\2 \1/' >> "$D/docrows"
    sort -u "$D/docrows" > "$D/docrows.s"
    miss=0
    while read -r byte name; do
        row=$(awk -v b="$byte" '{ sub(/#.*/, ""); if ($1 == b) print $2 " " $6 }' "$TBL")
        case $row in
            "$name D") ;;
            *) echo "FAIL tables/doc_row.$byte: doc says $name, table has '${row:-nothing}'"; miss=$((miss + 1)); T_FAIL=$((T_FAIL + 1)) ;;
        esac
    done < "$D/docrows.s"
    [ "$miss" -eq 0 ] && t_pass "doc_rows_present ($(wc -l < "$D/docrows.s" | tr -d ' ') pairs checked)"
else
    t_skip doc_rows "docs/engines/interpreter-engine.md not found"
fi
# profile counts and handlers
sh "$E/tools/gen_isa.sh" --summary > "$D/sum"
t_assert_eq p0_rows "$(awk '$1 == "P0" && NF == 2 { print $2 }' "$D/sum")" 55
t_assert_eq total_rows "$(awk '$1 == "rows" { print $2 }' "$D/sum")" 133
for m in $(awk '{ sub(/#.*/, ""); if (NF >= 10 && $5 == "P0" && $1 != "FF") print tolower($2) }' "$TBL"); do
    grep -q "\$fn:\"vh_$m\"" "$E"/*.vtra "$E"/*/*.vtra || t_fail "handler.$m" "no handler function"
done
t_pass handlers_present
# the assembler against hand-computed words: ADD_I64 v1,v2,v3 = 0x10010203 ; LOAD_IMM v5,-2 = 0x0105FFFE ; JMP back 3 words = 0x22FFFFFD ; RET v1,v2 = 0x34010200
cat > "$D/w.vasm" <<'EOT'
.module "w" isa 1 profile P0
.fn 0 "main" nregs 8 argc 0 nret 2
        ADD_I64 v1, v2, v3
        LOAD_IMM v5, -2
        .word 0x22FFFFFD
        RET v1, v2
.end
EOT
t_asm "$D/w.vasm" "$D/w.vmar"
off=$(od -An -tu8 -j136 -N8 "$D/w.vmar" | tr -d ' ')
t_assert_eq encoded_words "$(od -An -tx4 -v -j"$off" -N16 -w16 "$D/w.vmar" | tr -d '\n' | sed 's/^ *//')" "10010203 0105fffe 22fffffd 34010200"
# assembler errors
printf '.module "m"\n.fn 0 "main" nregs 1 argc 0 nret 0\n BOGUS v0\n.end\n' > "$D/e1.vasm"; t_exec sh -c "$ASM $D/e1.vasm $D/e1.vmar"; t_assert_rc assembler_unknown_mnemonic 1
printf '.module "m"\n.fn 0 "main" nregs 1 argc 0 nret 0\n JMP nowhere\n.end\n' > "$D/e2.vasm"; t_exec sh -c "$ASM $D/e2.vasm $D/e2.vmar"; t_assert_rc assembler_unknown_label 1
printf '.module "m"\n.fn 0 "main" nregs 1 argc 0 nret 0\n ADD_I64 v300, v0, v0\n.end\n' > "$D/e3.vasm"; t_exec sh -c "$ASM $D/e3.vasm $D/e3.vmar"; t_assert_rc assembler_register_too_big 1
t_summary
