#!/bin/sh
# gen/overload_heads.sh : the head grid of the category overloaded_functions. For every set size from two to six members and every starting position in a table
# of fifteen head kinds (integer widths, bool, references to two pointees, two slices, two arrays, two structs, a fieldless enum, a payload enum), a program
# declares the members f of the kinds start, start + 4, start + 8, ... (the step 4 and the 15 kinds are coprime, so the members of one set are distinct),
# each returning its own power of two, and calls f once with an argument of the kind of every member, once with an integer literal when an int64 member exists
# and once with a string literal when a byte slice member exists. The member that each call must reach is computed here by awk from the head table of
# level_two_semantics.md section 5.1 (the head label of the argument against the head label of each member), and so are the exit status (the sum of the
# weights of the reached members modulo 256) and the written-out twin (NAME.same: the members renamed f_0, f_1, ..., every call naming the member awk chose);
# the harness requires the two binaries to be identical. No compiler is involved in any expected value.
# Usage: sh gen/overload_heads.sh      REGEN_CHECK=1 sh gen/overload_heads.sh   writes nothing and fails when a committed file differs.
HERE=$(cd "$(dirname "$0")/.." && pwd)
export LC_ALL=C
OUT=$HERE/cases/overloaded_functions
W=$(mktemp -d "${TMPDIR:-/tmp}/ovheads.XXXXXX") || exit 99
trap 'rm -rf "$W"' EXIT

awk -v dir="$W" '
BEGIN {
    nk = 15
    # kind: parameter type, argument expression, head label (semantics 5.1: scalar and aggregate kinds are flat, &U adds ref, &[U] slice, Arr array)
    ptype[0] = "int64";        arg[0] = "a_i64";  head[0] = "int64"
    ptype[1] = "uint8";        arg[1] = "a_u8";   head[1] = "uint8"
    ptype[2] = "int32";        arg[2] = "a_i32";  head[2] = "int32"
    ptype[3] = "uint16";       arg[3] = "a_u16";  head[3] = "uint16"
    ptype[4] = "bool";         arg[4] = "a_bool"; head[4] = "bool"
    ptype[5] = "&int64";       arg[5] = "p_i64";  head[5] = "ref(int64)"
    ptype[6] = "&int32";       arg[6] = "p_i32";  head[6] = "ref(int32)"
    ptype[7] = "&[int64]";     arg[7] = "s64";    head[7] = "slice(int64)"
    ptype[8] = "&[uint8]";     arg[8] = "s8";     head[8] = "slice(uint8)"
    ptype[9] = "Arr[int64:3]"; arg[9] = "ar64";   head[9] = "array(int64)"
    ptype[10] = "Arr[int32:2]"; arg[10] = "ar32"; head[10] = "array(int32)"
    ptype[11] = "S";           arg[11] = "sv";    head[11] = "S"
    ptype[12] = "T";           arg[12] = "tv";    head[12] = "T"
    ptype[13] = "Col";         arg[13] = "col";   head[13] = "Col"
    ptype[14] = "Pe";          arg[14] = "pe";    head[14] = "Pe"
    word[2] = "two"; word[3] = "three"; word[4] = "four"; word[5] = "five"; word[6] = "six"
    letters = "abcdefghijklmno"
    for (n = 2; n <= 6; n++) {
        for (start = 0; start < nk; start++) {
            name = "generated_" word[n] "_members_from_" substr(letters, start + 1, 1)
            ov = dir "/" name ".vtra"; sm = dir "/" name ".same"; rc = dir "/" name ".rc"; fl = dir "/" name ".same.flags"
            pre = "$struct:S { int64 a; }\n$struct:T { int64 a; }\n$enum: Col { Red, Green }\n$enum: Pe { A(int64), B }\n"
            printf "%s", pre > ov; printf "%s", pre > sm
            for (j = 0; j < n; j++) {
                k = (start + 4 * j) % nk
                weight = 2 ^ j
                printf "$fn:\"f\"(%s x) -> int64 { $ret %d; }\n", ptype[k], weight > ov
                printf "$fn:\"f_%d\"(%s x) -> int64 { $ret %d; }\n", j, ptype[k], weight > sm
                mh[j] = head[k]; mk[j] = k
            }
            body = "$fn:\"main\"() -> int64 {\n"
            body = body "    $var: int64 a_i64 <- 1;\n    $var: uint8 a_u8 <- 1;\n    $var: int32 a_i32 <- 1;\n    $var: uint16 a_u16 <- 1;\n    $var: bool a_bool <- true;\n"
            body = body "    $var: Arr[int64:3] ar64;\n    $var: Arr[int32:2] ar32;\n    $var: &int64 p_i64 <- ar64.ptr;\n    $var: &int32 p_i32 <- ar32.ptr;\n"
            body = body "    $var: &[int64] s64 <- ar64[0:2];\n    $var: &[uint8] s8 <- \"ab\";\n"
            body = body "    $var: S sv <- S { a: 1 };\n    $var: T tv <- T { a: 2 };\n    $var: Col col <- Col::Green;\n    $var: Pe pe <- Pe::A(3);\n    $var: int64 r <- 0;\n"
            printf "%s", body > ov; printf "%s", body > sm
            total = 0
            ncalls = n
            for (j = 0; j < n; j++) { call[j] = arg[mk[j]]; ch[j] = head[mk[j]] }
            # an integer literal has the head of int64, a string literal the head of a byte slice
            for (j = 0; j < n; j++) {
                if (mh[j] == "int64") { call[ncalls] = "5"; ch[ncalls] = "int64"; ncalls++ }
                if (mh[j] == "slice(uint8)") { call[ncalls] = "\"xy\""; ch[ncalls] = "slice(uint8)"; ncalls++ }
            }
            for (c = 0; c < ncalls; c++) {
                chosen = -1
                for (j = 0; j < n; j++) if (mh[j] == ch[c]) chosen = j
                total += 2 ^ chosen
                printf "    r <- r + f(%s);\n", call[c] > ov
                printf "    r <- r + f_%d(%s);\n", chosen, call[c] > sm
            }
            printf "    $ret r;\n}\n" > ov; printf "    $ret r;\n}\n" > sm
            printf "%d\n", total % 256 > rc
            printf "--lang 2\n" > fl; close(ov); close(sm); close(rc); close(fl)
        }
    }
}'

bad=0
for f in "$W"/*; do
    n=$(basename "$f")
    if [ -n "${REGEN_CHECK:-}" ]; then
        cmp -s "$f" "$OUT/$n" || { echo "FAIL overload_heads: $n differs from the generator"; bad=1; }
    else
        cp "$f" "$OUT/$n"
    fi
done
[ "$bad" = 0 ] && echo "overload_heads: ok"
exit "$bad"
