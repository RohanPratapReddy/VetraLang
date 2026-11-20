# expand.awk : expands ".include "path"" lines of a .vasm text (POSIX awk). Paths are relative to the including file; nesting depth is limited to 4.
# Usage: awk -f expand.awk -v dir=<directory of the input file> input.vasm
# Output: the text with every include replaced by the included file's lines (the include directive itself disappears).
function emit(file, base, depth,   line, path, q, rest) {
    while ((getline line < file) > 0) {
        if (line ~ /^[ \t]*\.include[ \t]/) {
            if (depth >= 4) { print "expand.awk: includes nested deeper than 4 in " file > "/dev/stderr"; bad = 1; continue }
            rest = line; sub(/^[ \t]*\.include[ \t]*"/, "", rest); sub(/".*/, "", rest)
            path = base "/" rest
            q = path; sub(/\/[^\/]*$/, "", q)
            emit(path, q, depth + 1)
        } else print line
    }
    close(file)
}
BEGIN { emit(ARGV[1], dir, 0); if (bad) exit 1 }
