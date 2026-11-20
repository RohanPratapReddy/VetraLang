#!/bin/sh
# asm_oracle.sh : the independent oracle for generated code. Turns a small assembly listing (Intel syntax) into hexadecimal bytes using
# GNU as and objcopy; nothing of the compiler under test is involved. POSIX sh + awk + binutils.
#
# Usage: sh asm_oracle.sh LISTING            prints the bytes as one line of lowercase hexadecimal
#        sh asm_oracle.sh --whole SOURCE     SOURCE is a complete GNU as file (Intel syntax is selected here); prints its .text bytes
#        sh asm_oracle.sh --prelude LISTING  the same, with the 93 byte prelude of every image in front (the call to main is resolved:
#                                            main is the label `main`, which must exist in the listing)
# Listing lines (a '#' starts a comment, blank lines are ignored):
#   NAME:            a label (letters, digits, underscore, dot); the byte offset of the next byte (the 93 prelude bytes count with --prelude)
#   INSN             one instruction in Intel syntax, assembled by as; the destination operand of j<cc>, jmp and call may be a label: the
#                    near form with a rel32 is assembled against an unknown symbol (as then emits the 32 bit displacement as zeros) and the
#                    displacement is filled here from the label offsets
#   INSN with {STR+K}  an address of the read-only data (the movabs of a string literal): K is the byte offset of the string in the data pool
#                    (strings follow each other, each with its terminating NUL); the address 0x400000 + R + K is filled in once the code size is
#                    known (R = round_up(176 + code size, 16), spec/primitive_code_layout.md section 1.2)
#   INSN with {BSS+K}  an address in the writable segment (a static or buffer): K is its offset; the address B + K is filled in (B from the layout formulas
#                    of spec/primitive_code_layout.md, with a data pool of DATA_BYTES bytes, default 0, from the environment)
#   INSN with {ADDR+NAME}  the code address of the label NAME (0x400000 + 176 + its offset, the prelude included)
#   .bytes HH HH ..  raw bytes, for the few encodings that as will not produce (the imm32 form of cmp for a small value)
#   .stub NAME       the bytes of stubs/NAME.s, a complete GNU as file (the runtime stubs, assembled with their own labels)
#   .ascii "..."     any other directive line is assembled as written (strings)
HERE=$(cd "$(dirname "$0")" && pwd)
PRELUDE_ASM=$HERE/prelude.asm
MODE=plain
if [ "$1" = "--prelude" ]; then MODE=prelude; shift; fi
if [ "$1" = "--whole" ]; then MODE=whole; shift; fi
LIST=$1
[ -f "$LIST" ] || { echo "asm_oracle: no such listing: $LIST" >&2; exit 2; }
case ${TMPDIR:-} in "") TMPDIR=/tmp ;; esac
W=$(mktemp -d "$TMPDIR/asm-oracle.XXXXXX") || exit 99
trap 'rm -rf "$W"' EXIT
export LC_ALL=C

if [ "$MODE" = whole ]; then
    { echo ".intel_syntax noprefix"; echo ".text"; cat "$LIST"; } > "$W/w.s"
    as "$W/w.s" -o "$W/w.o" 2> "$W/as.err" || { echo "asm_oracle: as rejects $LIST: $(head -c 200 "$W/as.err")" >&2; exit 1; }
    objcopy -O binary -j .text "$W/w.o" "$W/w.bin" || exit 1
    od -An -v -tx1 "$W/w.bin" | tr -d ' \n'; echo
    exit 0
fi
SRC=$LIST
if [ "$MODE" = prelude ]; then
    cat "$PRELUDE_ASM" "$LIST" > "$W/all.lst"
    SRC=$W/all.lst
fi

# split into items; an instruction with a label operand is assembled against a symbol
awk '
/^[ \t]*#/ || /^[ \t]*$/ { next }
{
    line = $0; sub(/^[ \t]+/, "", line); sub(/[ \t]+$/, "", line)
    if (line ~ /^[A-Za-z_.][A-Za-z0-9_.]*:$/) { print "L\t" substr(line, 1, length(line) - 1); next }
    if (line ~ /^\.stub[ \t]/) { print "T\t" line; next }
    if (line ~ /^\.bytes[ \t]/) { sub(/^\.bytes[ \t]+/, "", line); gsub(/[ \t]/, "", line); print "B\t" tolower(line); next }
    m = line; sub(/[ \t].*$/, "", m); op = line; sub(/^[^ \t]+[ \t]+/, "", op)
    if ((m ~ /^j[a-z]+$/ || m == "call") && op ~ /^[A-Za-z_.][A-Za-z0-9_.]*$/ && op !~ /^(r[0-9]+[dwb]?|[re]?[abcd]x|[re]?[sd]i|[re]?[sb]p)$/) { print "J\t" m "\t" op; next }
    if (line ~ /\{BSS\+[0-9]+\}/) {
        k = line; sub(/^.*\{BSS\+/, "", k); sub(/\}.*$/, "", k); sub(/\{BSS\+[0-9]+\}/, "0x1122334455667788", line); print "Z\t" line "\t" k; next
    }
    if (line ~ /\{ADDR\+[A-Za-z0-9_.]+\}/) {
        k = line; sub(/^.*\{ADDR\+/, "", k); sub(/\}.*$/, "", k); sub(/\{ADDR\+[A-Za-z0-9_.]+\}/, "0x1122334455667788", line); print "Y\t" line "\t" k; next
    }
    if (line ~ /\{STR\+[0-9]+\}/) {
        k = line; sub(/^.*\{STR\+/, "", k); sub(/\}.*$/, "", k); sub(/\{STR\+[0-9]+\}/, "0x1122334455667788", line); print "S\t" line "\t" k; next
    }
    print "I\t" line
}' "$SRC" > "$W/items"

# assemble every distinct instruction text once
n=0
: > "$W/hexmap"
awk -F'\t' '$1 == "I" || $1 == "S" || $1 == "T" || $1 == "Z" || $1 == "Y" { print $2 } $1 == "J" { print $2 " ext_symbol" }' "$W/items" | sort -u > "$W/uniq"
while IFS= read -r text; do
    n=$((n + 1))
    case $text in
        ".stub "*) { echo ".intel_syntax noprefix"; echo ".text"; cat "$HERE/stubs/${text#.stub }.s"; } > "$W/i.s" ;;
        *) { echo ".intel_syntax noprefix"; echo ".text"; printf '%s\n' "$text"; } > "$W/i.s" ;;
    esac
    as "$W/i.s" -o "$W/i.o" 2> "$W/as.err" || { echo "asm_oracle: as rejects '$text': $(head -c 200 "$W/as.err")" >&2; exit 1; }
    objcopy -O binary -j .text "$W/i.o" "$W/i.bin" || exit 1
    hex=$(od -An -v -tx1 "$W/i.bin" | tr -d ' \n')
    printf '%s\t%s\n' "$text" "$hex" >> "$W/hexmap"
done < "$W/uniq"

# lay out, resolve the labels and print
awk -F'\t' -v prelude="$MODE" -v dbytes="${DATA_BYTES:-0}" '
FNR == NR { hx[$1] = $2; next }
{ item[++cnt] = $0 }
END {
    off = 0
    for (i = 1; i <= cnt; i++) {
        split(item[i], f, "\t")
        if (f[1] == "L") { lab[f[2]] = off; continue }
        if (f[1] == "B") { b = f[2]; len[i] = length(b) / 2; byt[i] = b }
        else if (f[1] == "I" || f[1] == "S" || f[1] == "T" || f[1] == "Z" || f[1] == "Y") { b = hx[f[2]]; if (b == "" && f[2] !~ /^\./) { print "asm_oracle: no bytes for " f[2] > "/dev/stderr"; exit 1 }; len[i] = length(b) / 2; byt[i] = b }
        else { b = hx[f[2] " ext_symbol"]; len[i] = length(b) / 2; byt[i] = b }
        pos[i] = off; off += len[i]
    }
    out = ""
    for (i = 1; i <= cnt; i++) {
        split(item[i], f, "\t")
        if (f[1] == "L") continue
        b = byt[i]
        if (f[1] == "J") {
            if (!(f[3] in lab)) { print "asm_oracle: unknown label " f[3] > "/dev/stderr"; exit 1 }
            d = lab[f[3]] - (pos[i] + len[i]); if (d < 0) d += 4294967296
            b = substr(b, 1, length(b) - 8) sprintf("%02x%02x%02x%02x", d % 256, int(d / 256) % 256, int(d / 65536) % 256, int(d / 16777216) % 256)
        }
        if (f[1] == "S") {
            r = int((176 + off + 15) / 16) * 16; a = 4194304 + r + f[3]
            b = substr(b, 1, length(b) - 16) sprintf("%02x%02x%02x%02x00000000", a % 256, int(a / 256) % 256, int(a / 65536) % 256, int(a / 16777216) % 256)
        }
        if (f[1] == "Z") {
            r = int((176 + off + 15) / 16) * 16; fz = int((r + dbytes + 15) / 16) * 16
            a = int((4194304 + fz + 4095) / 4096) * 4096 + (fz % 4096) + f[3]
            b = substr(b, 1, length(b) - 16) sprintf("%02x%02x%02x%02x00000000", a % 256, int(a / 256) % 256, int(a / 65536) % 256, int(a / 16777216) % 256)
        }
        if (f[1] == "Y") {
            if (!(f[3] in lab)) { print "asm_oracle: unknown label " f[3] > "/dev/stderr"; exit 1 }
            a = 4194304 + 176 + lab[f[3]]
            b = substr(b, 1, length(b) - 16) sprintf("%02x%02x%02x%02x00000000", a % 256, int(a / 256) % 256, int(a / 65536) % 256, int(a / 16777216) % 256)
        }
        out = out b
    }
    print out
}' "$W/hexmap" "$W/items"
