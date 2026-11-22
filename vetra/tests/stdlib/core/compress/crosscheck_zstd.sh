#!/bin/sh
# crosscheck_zstd.sh : the compressing Zstandard encoder and the entropy dictionary path against the host zstd (decoder `zstd -dc`, trainer `zstd --train`, `zstd -D`).
# Our frames (every kind, sizes, levels, checksum, raw content dictionaries and trained entropy dictionaries) must decode to the generator bytes with the host tool; frames the host
# makes with a trained dictionary (and with a raw content dictionary) must decode with our decoder; the size of our level three frames of text like data stays within 25
# percent of the host level three frames (a sanity bound, not an oracle). Environment: BOOT_COMPILER (required); prints "crosscheck_zstd: N cases, M failures".
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
[ -x "${BOOT_COMPILER:-}" ] || { echo "crosscheck_zstd.sh: BOOT_COMPILER is not an executable" >&2; exit 2; }
command -v zstd > /dev/null 2>&1 || { echo "SKIP(tool) crosscheck_zstd: zstd missing"; exit 0; }
T=$(mktemp -d "${TMPDIR:-/tmp}/crosszstd.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
sh "$HERE/build_unit.sh" "$HERE/emit_zstd_tool.vtra" "$T/emit" || { echo "crosscheck_zstd: build failed"; exit 1; }
n=0; bad=0
gen() { awk -v kind="$1" -v n="$2" -f "$HERE/gendata.awk"; }
fail() { echo "crosscheck_zstd FAIL: $*"; bad=$((bad + 1)); }
# header, dictionary file, then optional frame file
run_tool() { # mode level sum kind len dictfile [frame]
    { printf '%s %s %s %s %s %s\n' "$1" "$2" "$3" "$4" "$5" "$(wc -c < "$6")"; cat "$6"; [ -n "${7:-}" ] && cat "$7"; true; } | "$T/emit"
}
: > "$T/none"
for k in z a s r t m w v; do
    for len in 0 1 13 1000 70000 140000; do
        gen $k $len > "$T/d"
        for lv in -5 1 3 9 19; do
            n=$((n + 1))
            run_tool e $lv 1 $k $len "$T/none" > "$T/c" || { fail "encode $k $len $lv"; continue; }
            zstd -dc -q < "$T/c" > "$T/o" 2> /dev/null && cmp -s "$T/o" "$T/d" || fail "host decode $k $len $lv"
            zstd -q -t < "$T/c" > /dev/null 2>&1 || fail "host test $k $len $lv"
        done
    done
done
# frame headers as the host reads them
gen t 70000 > "$T/d"; run_tool e 3 1 t 70000 "$T/none" > "$T/c"
n=$((n + 1)); zstd -lv "$T/c" 2> /dev/null > "$T/lv" || true
zstd -q -d -c < "$T/c" 2> /dev/null | cmp -s - "$T/d" || fail "listing frame"
# size sanity at level three
for k in t w; do
    gen $k 70000 > "$T/d"; hs=$(zstd -q -3 -c < "$T/d" | wc -c)
    run_tool e 3 0 $k 70000 "$T/none" > "$T/c"; os=$(wc -c < "$T/c")
    n=$((n + 1)); [ "$os" -le $((hs + hs / 4)) ] || fail "size bound $k ours $os host $hs"
done
# raw content dictionary
gen t 3000 > "$T/rawdict"
for k in t m; do for len in 1000 70000; do for lv in 1 3 12; do
    gen $k $len > "$T/d"; n=$((n + 1))
    run_tool e $lv 1 $k $len "$T/rawdict" > "$T/c" || { fail "raw dict encode $k $len $lv"; continue; }
    zstd -dc -q -D "$T/rawdict" < "$T/c" > "$T/o" 2> /dev/null && cmp -s "$T/o" "$T/d" || fail "raw dict host decode $k $len $lv"
    zstd -q -$lv -D "$T/rawdict" -c < "$T/d" > "$T/h" 2> /dev/null || { fail "host raw dict encode"; continue; }
    run_tool d 0 0 t 0 "$T/rawdict" "$T/h" > "$T/o" 2> /dev/null && cmp -s "$T/o" "$T/d" || fail "raw dict our decode $k $len $lv"
done; done; done
# trained entropy dictionaries: many small samples of text like data
mkdir "$T/s"; i=0
while [ $i -lt 60 ]; do
    gen t $((900 + i * 53)) | tail -c +$((i * 17 + 1)) > "$T/s/f$i"
    i=$((i + 1))
done
if zstd -q --train "$T"/s/f* --maxdict=4096 -o "$T/entdict" > /dev/null 2>&1 && [ -s "$T/entdict" ]; then
    for k in t w; do for len in 500 20000 100000; do for lv in 1 3 9; do
        gen $k $len > "$T/d"; n=$((n + 1))
        run_tool e $lv 1 $k $len "$T/entdict" > "$T/c" || { fail "entropy dict encode $k $len $lv"; continue; }
        zstd -dc -q -D "$T/entdict" < "$T/c" > "$T/o" 2> /dev/null && cmp -s "$T/o" "$T/d" || fail "entropy dict host decode $k $len $lv"
        zstd -q -$lv -D "$T/entdict" -c < "$T/d" > "$T/h" 2> /dev/null || { fail "host entropy dict encode"; continue; }
        run_tool d 0 0 t 0 "$T/entdict" "$T/h" > "$T/o" 2> /dev/null && cmp -s "$T/o" "$T/d" || fail "entropy dict our decode $k $len $lv"
    done; done; done
else
    echo "SKIP(tool) crosscheck_zstd: dictionary training failed"
fi
echo "crosscheck_zstd: $n cases, $bad failures"
[ "$bad" -eq 0 ]
