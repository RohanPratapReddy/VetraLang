# gen_expect.awk : independent oracle of lookup.vtra. Input 1: units.table (spelling|dimension|fnum|fden|fexp10|fexp2|pi,ln2,ln10|kind|lit); input 2: the spellings in the order of the test. Prints the expected lines (all values as the table text, so no floating point is involved).
BEGIN { FS = "|" }
FNR == NR { if ($1 !~ /^#/) R[$1] = $0; next }
{
    sp = $0
    if (!(sp in R)) { print "0"; next }
    split(R[sp], f, "|"); n = split(f[2], e, ","); split(f[7], t, ",")
    kd = (f[8] == "cel" ? 1 : (f[8] == "fah" ? 2 : 0))
    out = "1"
    for (i = 1; i <= 8; i++) out = out " " e[i]
    out = out " " f[3] " " f[4] " " f[5] " " f[6] " " t[1] " " t[2] " " t[3] " " kd " " f[9]
    print out
}
