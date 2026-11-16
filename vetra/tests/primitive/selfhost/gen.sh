#!/bin/sh
# selfhost/gen.sh : regenerates the workload inputs (in/*) and the expected outputs (in/*.exp, elfhdr.exp).
# Expected values are computed WITHOUT the compiler: an awk lexer + the exact 64-bit routines of ../arith/u_sixty_four.awk, and printf.
# POSIX sh + awk + coreutils.
HERE=$(cd "$(dirname "$0")" && pwd)
cd "$HERE" || exit 1
U64=$HERE/../arith/u_sixty_four.awk
END_TO_END=$HERE/../end_to_end
mkdir -p in
rm -f in/*
UAWK_P=${TMPDIR:-/tmp}/.s1awk.$$
trap 'rm -f "$UAWK_P"' EXIT
uawk() { printf "%s\n" "$1" > "$UAWK_P"; shift; awk -f "$U64" -f "$UAWK_P" "$@"; }

# ---------------------------------------------------------------- (a) lexer inputs
for f in fnv_master_twenty_three prec_table ctl_else_if misc_comments misc_hash_in_string str_atoi shift_logical; do cp "$END_TO_END/$f.vtra" "in/lex_$f.src"; done
cp lexer.vtra in/lex_self.src
cp symtab_fnv.vtra in/lex_symtab.src
printf '' > in/lex_empty.src
printf '$fn:"main"() -> int64 { $ret 0b1010_1010 + 0xFF_FF // 3 <&s 2 >&s 1 <- -> <= >= == != && || ; }' > in/lex_ops_noeol.src
printf '"unterminated \\" escaped quote" # c\n"a\\\\" x /? c ?/ y\n' > in/lex_strings.src
printf 'a/?b?/c /? multi\nline # not ended here ?/ d\n#last' > in/lex_comments.src
for f in in/lex_*.src; do
    uawk 'BEGIN { RS = "\001" }
    function isalpha_(c) { return c ~ /[A-Za-z_]/ }
    function isidc(c) { return c ~ /[A-Za-z0-9_]/ }
    { s = $0; n = length(s); i = 1; tokens = 0
      while (i <= n) {
        c = substr(s, i, 1); d = substr(s, i + 1, 1)
        if (c == " " || c == "\t" || c == "\n" || c == "\r") { i++; continue }
        if (c == "#") { while (i <= n && substr(s, i, 1) != "\n") i++; continue }
        if (c == "/" && d == "?") { i += 2; while (i <= n && !(substr(s, i, 1) == "?" && substr(s, i + 1, 1) == "/")) i++; i += 2; continue }
        tokens++
        if (c == "\"") { i++; while (i <= n && substr(s, i, 1) != "\"") { if (substr(s, i, 1) == "\\") i++; i++ } i++; continue }
        if (c == "$") { i++; while (i <= n && isidc(substr(s, i, 1))) i++; continue }
        if (isalpha_(c)) { st = i; while (i <= n && isidc(substr(s, i, 1))) i++
            h = "cbf29ce484222325"; for (k = st; k < i; k++) { ch = substr(s, k, 1); h = u_mul(u_xor(h, u_from(ORD[ch])), "00000100000001b3") }
            print "I " h; continue }
        if (c ~ /[0-9]/) { while (i <= n && isidc(substr(s, i, 1))) i++; continue }
        t3 = substr(s, i, 3)
        if (t3 == "<&s" || t3 == ">&s") { i += 3; continue }
        t2 = c d
        if (t2 == "<-" || t2 == "->" || t2 == "//" || t2 == "<=" || t2 == ">=" || t2 == "==" || t2 == "!=" || t2 == "&&" || t2 == "||") { i += 2; continue }
        i++
      }
      print "tokens=" tokens }
    BEGIN { for (k = 1; k < 256; k++) ORD[sprintf("%c", k)] = k }' "$f" > "${f%.src}.exp"
    [ -s "${f%.src}.exp" ] || printf "tokens=0\n" > "${f%.src}.exp"
done

# ---------------------------------------------------------------- (b) symbol table inputs
awk 'BEGIN{ for (i = 0; i < 1600; i++) { v = (i * 7919) % 701; if (v % 50 == 7) printf "sym.%d_x", v; else if (v % 50 == 8) printf "Dup-%d", v; else printf "id%d", v; printf "%s", (i % 9 == 8) ? "\n" : ((i % 5 == 4) ? "\t" : " ") } }' > in/sym_words.src
printf '' > in/sym_empty.src
printf 'only\n' > in/sym_one.src
printf 'a a a a  a\n\n\t b b a   \r\n' > in/sym_repeat.src
awk 'BEGIN{ for (i = 0; i < 900; i++) printf "w%x\n", i * 2654435 + 12345 }' > in/sym_many.src
for f in in/sym_*.src; do
    uawk 'function hexn(a,   n) { return U_HV[substr(a, 14, 1)] * 256 + U_HV[substr(a, 15, 1)] * 16 + U_HV[substr(a, 16, 1)] }
    BEGIN { u_init(); for (k = 1; k < 256; k++) ORD[sprintf("%c", k)] = k; distinct = 0; probes = 0 }
    { gsub(/\r/, " "); for (w = 1; w <= NF; w++) {
        word = $w; h = "cbf29ce484222325"
        for (k = 1; k <= length(word); k++) h = u_mul(u_xor(h, u_from(ORD[substr(word, k, 1)])), "00000100000001b3")
        slot = hexn(h) % 1024
        while (1) {
            if (!(slot in KEY)) { KEY[slot] = h; CNT[slot] = 1; ORDER[distinct] = slot; distinct++; break }
            if (KEY[slot] == h) { CNT[slot]++; break }
            probes++; slot = (slot + 1) % 1024
        } } }
    END { for (i = 0; i < distinct; i++) { s = ORDER[i]; print i " " KEY[s] " " CNT[s] } print "distinct=" distinct " probes=" probes }' "$f" > "${f%.src}.exp"
done

# ---------------------------------------------------------------- (c) ELF header: 176 bytes built from the arch 3.1 table
# bytes are listed as hex pairs (little-endian fields written out by hand from the table, no code shared with the program)
{
    echo "7f 45 4c 46 02 01 01 00  00 00 00 00 00 00 00 00"      # e_ident
    echo "02 00 3e 00 01 00 00 00"                               # e_type=2 e_machine=0x3e e_version=1
    echo "b0 00 40 00 00 00 00 00"                               # e_entry = 0x4000b0
    echo "40 00 00 00 00 00 00 00"                               # e_phoff = 64
    echo "00 00 00 00 00 00 00 00"                               # e_shoff = 0
    echo "00 00 00 00 40 00 38 00 02 00 40 00 00 00 00 00"       # e_flags, e_ehsize=64, e_phentsize=56, e_phnum=2, e_shentsize=64, e_shnum=0, e_shstrndx=0
    echo "01 00 00 00 05 00 00 00"                               # phdr0: PT_LOAD, PF_R|PF_X
    echo "00 00 00 00 00 00 00 00"                               #   p_offset 0
    echo "00 00 40 00 00 00 00 00  00 00 40 00 00 00 00 00"      #   p_vaddr = p_paddr = 0x400000
    echo "c0 00 00 00 00 00 00 00  c0 00 00 00 00 00 00 00"      #   p_filesz = p_memsz = 0xc0
    echo "00 10 00 00 00 00 00 00"                               #   p_align 0x1000
    echo "01 00 00 00 06 00 00 00"                               # phdr1: PT_LOAD, PF_R|PF_W
    echo "c0 00 00 00 00 00 00 00"                               #   p_offset 0xc0
    echo "c0 10 40 00 00 00 00 00  c0 10 40 00 00 00 00 00"      #   p_vaddr = p_paddr = 0x4010c0
    echo "00 00 00 00 00 00 00 00  00 10 00 00 00 00 00 00"      #   p_filesz 0, p_memsz 0x1000
    echo "00 10 00 00 00 00 00 00"                               #   p_align 0x1000
} > in/elfhdr.hex
: > elfhdr.exp
for b in $(cat in/elfhdr.hex); do printf "\\$(printf '%03o' "0x$b")" >> elfhdr.exp; done
[ "$(wc -c < elfhdr.exp | tr -d ' ')" = 176 ] || { echo "gen.sh: elfhdr.exp is not 176 bytes" >&2; exit 1; }
rm -f in/elfhdr.hex
echo "gen.sh: $(ls in/*.src | wc -l) inputs, $(ls in/*.exp | wc -l) expectations"
