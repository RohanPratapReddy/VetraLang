#!/bin/sh
# gen/bounds_checks.sh : the generated cases of the bounds_checks category (files cases/bounds_checks/generated_*.vtra with .out, .rc, .err).
# Every expected value is computed by awk from the fill rule v(i) = 10 * i + 3 and the length of the base, never by a compiler.
#   bases   an int32 array of 6, a slice a[1:5] of it (4 elements), a string over a byte array of 5, a uint16 buffer view of 6, a byte buffer view of 7
#   forms   read, store then read back, compound assignment then read back, address-of then read through the pointer
#   index   the last valid index, then the length, the length plus one, 2^31, 2^32 - 1, 2^32, 2^63 and 2^64 - 1 (an index variable of type uint64)
# A valid index prints the element (after 7 and before 8); every other one prints 7, then the trap message on standard error and status 1.
# Usage: sh bounds_checks.sh                  writes the files
#        REGEN_CHECK=1 sh bounds_checks.sh    writes into a scratch directory and fails when the committed files differ
HERE=$(cd "$(dirname "$0")/.." && pwd)
export LC_ALL=C
OUT=$HERE/cases/bounds_checks
if [ -n "${REGEN_CHECK:-}" ]; then
    OUT=$(mktemp -d "${TMPDIR:-/tmp}/genbounds.XXXXXX") || exit 99
    trap 'rm -rf "$OUT"' EXIT
else
    rm -f "$OUT"/generated_*
fi
HELPER=$(sh "$HERE/gen/printing_helpers.sh")
export HELPER
awk -v out="$OUT" '
function put(name, text) { f = out "/generated_" name ".vtra"; printf "%s", text > f; close(f) }
BEGIN {
    help = ENVIRON["HELPER"]
    nb = split("array slice string view16 view8", B, " ")
    nf = split("read store compound address", F, " ")
    ni = split("LAST 6 7 2147483648 4294967295 4294967296 9223372036854775808 18446744073709551615", X, " ")
    for (b = 1; b <= nb; b++) {
        base = B[b]
        if (base == "array" || base == "slice") { kind = "int32"; n = (base == "array" ? 6 : 4); first = (base == "array" ? 0 : 1) }
        else if (base == "string") { kind = "uint8"; n = 5; first = 0 }
        else if (base == "view16") { kind = "uint16"; n = 6; first = 0 }
        else { kind = "uint8"; n = 7; first = 0 }
        for (fi = 1; fi <= nf; fi++) for (xi = 1; xi <= ni; xi++) {
            form = F[fi]; idx = X[xi]
            ok = 0
            if (idx == "LAST") { idx = n - 1; ok = 1 } else if (idx == "6" || idx == "7") idx = n + (idx - 6)
            name = base "_" form "_index_" idx
            txt = help "\n"
            if (base == "view16") txt = txt "$buf[uint16:6] x;\n"
            if (base == "view8") txt = txt "$buf[uint8:7] x;\n"
            txt = txt "$fn:\"main\"() -> int64 {\n    $var: int64 k <- 0;\n"
            if (base == "array") txt = txt "    $var: Arr[int32:6] x;\n"
            if (base == "slice") txt = txt "    $var: Arr[int32:6] a;\n"
            if (base == "string") txt = txt "    $var: Arr[uint8:5] a;\n"
            fillname = (base == "slice" || base == "string") ? "a" : "x"
            fillcount = (base == "array" ? 6 : (base == "slice" ? 6 : (base == "string" ? 5 : (base == "view16" ? 6 : 7))))
            fillkind = (base == "array" || base == "slice") ? "int32" : kind
            txt = txt "    $while (k < " fillcount ") { " fillname "[k] <- (k * 10 + 3) as " fillkind "; k <- k + 1; }\n"
            if (base == "slice") txt = txt "    $var: &[int32] x <- a[1:5];\n"
            if (base == "string") txt = txt "    $var: str x <- $slice(a.ptr, 5);\n"
            txt = txt "    $var: uint64 i <- " idx ";\n    put_i64(7); put_nl();\n"
            if (form == "read") txt = txt "    put_i64(x[i] as int64); put_nl();\n"
            if (form == "store") txt = txt "    x[i] <- 9 as " kind ";\n    put_i64(x[i] as int64); put_nl();\n"
            if (form == "compound") txt = txt "    x[i] += 5;\n    put_i64(x[i] as int64); put_nl();\n"
            if (form == "address") txt = txt "    $var: &" kind " p <- &x[i];\n    put_i64((*p) as int64); put_nl();\n"
            txt = txt "    put_i64(8); put_nl();\n    $ret 0;\n}\n"
            put(name, txt)
            if (ok) {
                v = (idx + first) * 10 + 3
                if (form == "store") v = 9
                if (form == "compound") v += 5
                o = "7\n" v "\n8\n"
            } else o = "7\n"
            f = out "/generated_" name ".out"; printf "%s", o > f; close(f)
            if (!ok) {
                f = out "/generated_" name ".rc"; printf "1\n" > f; close(f)
                f = out "/generated_" name ".err"; printf "vetra: runtime trap (bounds)\n" > f; close(f)
            }
        }
    }
}' || exit 1
if [ -n "${REGEN_CHECK:-}" ]; then
    for f in "$OUT"/generated_*; do
        cmp -s "$f" "$HERE/cases/bounds_checks/$(basename "$f")" || { echo "gen/bounds_checks.sh: $(basename "$f") differs from the committed file"; exit 1; }
    done
    [ "$(ls "$OUT" | wc -l)" = "$(ls "$HERE"/cases/bounds_checks/generated_* | wc -l)" ] || { echo "gen/bounds_checks.sh: file count differs"; exit 1; }
fi
