# cell_dump.awk : independent oracle of the gradient store tests. Reads derivatives-unified.csv and prints one line per cell,
# "row TAB col TAB value" with backslash, TAB, LF and CR escaped (\\ \t \n \r), rows counted from 0 after the header line.
# Usage: awk -v mode=cold -f cell_dump.awk SOURCE.csv     mode cold: every cell of every row; mode hot: the cells the hot store covers
#   hot cells: entry rows 1-8 15-19 26-29 41 42 44, @domain rows 1 2 3 7 20-25, @set rows 1 2 8 15-18
# The scanner is a regular expression match of one cell at a time (a different method from the store builder's character scanner).
function esc(s) { gsub(/\\/, "\\\\", s); gsub(/\t/, "\\t", s); gsub(/\r/, "\\r", s); return s }
function covered(cls, c) {
    if (mode != "hot") return 1
    if (cls == 0) return (c <= 8) || (c >= 15 && c <= 19) || (c >= 26 && c <= 29) || c == 41 || c == 42 || c == 44
    if (cls == 1) return (c <= 3) || c == 7 || (c >= 20 && c <= 25)
    return c == 1 || c == 2 || c == 8 || (c >= 15 && c <= 18)
}
NR == 1 { next }
{
    line = $0; col = 0; rest = line; row = NR - 2
    cls = 0
    if (substr(line, 1, 7) == "@domain") cls = 1
    else if (substr(line, 1, 4) == "@set") cls = 2
    while (1) {
        col++
        if (substr(rest, 1, 1) == "\"") {
            match(rest, /^"([^"]|"")*"/)
            cell = substr(rest, 2, RLENGTH - 2); gsub(/""/, "\"", cell)
            rest = substr(rest, RLENGTH + 1)
        } else {
            i = index(rest, ",")
            if (i == 0) { cell = rest; rest = "" } else { cell = substr(rest, 1, i - 1); rest = substr(rest, i) }
        }
        if (covered(cls, col)) printf "%d\t%d\t%s\n", row, col, esc(cell)
        if (substr(rest, 1, 1) != ",") break
        rest = substr(rest, 2)
    }
}
