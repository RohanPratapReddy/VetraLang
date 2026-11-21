# status_tests.awk : which test file mentions a Vetra std name (POSIX awk). Input: the file NAMES (one defined name per line), then the test files (paths relative to TESTS, sorted).
# Output: name<TAB>top folder<TAB>file : the first file (in input order) of every name and of every (name, top folder) pair; comment text counts, a mention in a test file is the evidence.
FILENAME == NAMES { want[$0] = 1; next }
FNR == 1 { f = FILENAME; if (index(f, TESTS "/") == 1) f = substr(f, length(TESTS) + 2); top = f; sub(/\/.*$/, "", top); delete seen }
{
    line = $0
    gsub(/[^A-Za-z0-9_]+/, " ", line)
    n = split(line, a, " ")
    for (i = 1; i <= n; i++) {
        t = a[i]
        if (!(t in want) || (t in seen)) continue
        seen[t] = 1
        if (!(t in first)) { first[t] = 1; print t "\t*\t" f }
        if (!((t SUBSEP top) in firsttop)) { firsttop[t SUBSEP top] = 1; print t "\t" top "\t" f }
    }
}
