#!/bin/sh
# Tests of mvc. Usage: sh run_tests.sh [mvc [pbc]]  (without an argument mvc is built with compl and pbc; pbc is the program of
# vcmd/build_compl.sh (it builds the whole pbc beside compl), by default $VETRA_ROOT/bin/pbc). mvc writes the VBF container only: programs are made from it by pbc.
# Runs only user space programs it builds itself; scratch lies under $TMPDIR, which must be set.
set -u
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
MVCDIR=$HERE/../../../../vetra/vdk/tools/vetrac/mvc
SCRATCH=${TMPDIR:?set TMPDIR to a scratch folder}
W=$(mktemp -d "$SCRATCH/mvc-tests.XXXXXX")
trap 'rm -rf "$W"' EXIT
export TMPDIR="$W"
passed=0
failed=0
. "$HERE/../../../progress.sh"
# the refusal cases are written out of cases.txt during the run
progress_start "mvc" $(($(ls "$HERE"/run/*.vtra "$HERE"/compare/*.vtra "$HERE"/link/*.sh 2>/dev/null | wc -l) + $(grep -c '^=== ' "$HERE/refuse/cases.txt")))
ok() { passed=$((passed + 1)); }
bad() { failed=$((failed + 1)); echo "FAIL $*"; }

if [ $# -ge 1 ]; then
    MVC=$1
else
    # the whole chain from the assembly seed
    sh "$HERE/../../../../.dmp/.scripts/vdk/tools/vetrac/mvc/build_mvc.sh" "$W/mvc" </dev/null || { echo "mvc does not bootstrap"; exit 1; }
    ok
    MVC=$W/mvc
fi

LOWER=${2:-${VETRA_ROOT:-$HERE/../../../..}/bin/pbc}
[ -x "$LOWER" ] || { echo "run_tests.sh: no pbc at $LOWER (vcmd/build_compl.sh builds it beside compl)"; exit 1; }
# of the words of a flags line, those that name the target of the program: the rest are for mvc
lower_flags() { for w in $1; do case $w in --target=*|--chip=*) printf '%s ' "$w" ;; esac; done; }
# the program of a source: mvc writes the container, pbc makes the program
make_program() { # source output flags [objects]
    _src=$1; _out=$2; _flags=$3; shift 3
    "$MVC" build $_flags "$_src" -o "$_out.vbf" || return 1
    "$LOWER" build "$_out.vbf" -o "$_out" $(lower_flags "$_flags") "$@"
}
header() { sed -n "s/^# $1: *//p" "$2" | head -1; }

# the tests that drive mvc themselves find it and their files the way the workflow gives them
mkdir -p "$W/root/bin"
cp "$MVC" "$W/root/bin/mvc"
ln -s "$(CDPATH= cd -- "$MVCDIR/../../../.." && pwd)" "$W/root/vetra"
export VETRA_ROOT="$W/root" VETRA_TEST_DIR="$HERE/run"

# programs: "# flags:" and "# status:" lines in the source, expected output in the .out file beside it
for src in "$HERE"/run/*.vtra; do
    progress_step "$(basename "$src")"
    name=$(basename "$src" .vtra)
    flags=$(header flags "$src")
    want=$(header status "$src")
    want=${want:-0}
    if ! make_program "$src" "$W/$name" "$flags" 2>"$W/$name.err"; then bad "$name does not build: $(head -3 "$W/$name.err")"; continue; fi
    (cd "$W" && timeout 60 "$W/$name") >"$W/$name.got" 2>"$W/$name.stderr"
    status=$?
    if [ "$status" != "$want" ]; then bad "$name: status $status, expected $want: $(head -3 "$W/$name.stderr")"; continue; fi
    expected=$HERE/run/$name.out
    if [ -f "$expected" ] && ! cmp -s "$W/$name.got" "$expected"; then bad "$name: output differs"; continue; fi
    message=$(header stderr "$src")
    if [ -n "$message" ] && ! grep -qF -- "$message" "$W/$name.stderr"; then bad "$name: missing message $message"; continue; fi
    ok
done

# refusals: each case must fail with the named error
awk -v dir="$W/refuse" 'BEGIN { system("mkdir -p " dir) }
    /^=== / { split(substr($0, 5), f, "|"); gsub(/ /, "", f[1]); gsub(/ /, "", f[2]); sub(/^ */, "", f[3]); n = f[1]; print f[2] > (dir "/" n ".expect"); print f[3] > (dir "/" n ".flags"); next }
    n { print > (dir "/" n ".vtra") }' "$HERE/refuse/cases.txt"
for src in "$W"/refuse/*.vtra; do
    progress_step "$(basename "$src")"
    name=$(basename "$src" .vtra)
    expect=$(cat "$W/refuse/$name.expect")
    flags=$(cat "$W/refuse/$name.flags")
    # a case that carries no tag of its own gets the tag that every unit needs, so that the refusal named is the one the case is about
    if ! grep -q '^# \[\$sync\]' "$src" && ! grep -q '^# \[\$async\]' "$src"; then
        { echo '# [$sync]: [$all]'; cat "$src"; } > "$src.tagged" && mv "$src.tagged" "$src"
    fi
    if "$MVC" build $flags "$src" -o "$W/refuse/$name.vbf" 2>"$W/refuse/$name.err"; then bad "refuse $name: accepted"; continue; fi
    if grep -qF -- "[$expect]" "$W/refuse/$name.err"; then ok; else bad "refuse $name: expected $expect, got: $(head -2 "$W/refuse/$name.err")"; fi
done

# comparisons with clang built C
if command -v clang >/dev/null 2>&1; then
    for src in "$HERE"/compare/*.vtra; do
        progress_step "$(basename "$src")"
        name=$(basename "$src" .vtra)
        flags=$(header flags "$src")
        case $flags in *--float=scalar*) units= ;; *) units=-mgeneral-regs-only ;; esac
        if ! clang $units -O1 -ffp-contract=off -ffreestanding -fno-pic -fno-stack-protector -w -c "$HERE/run/fixtures/$name.c" -o "$W/$name.c.o"; then bad "$name: clang failed"; continue; fi
        if ! make_program "$src" "$W/${name}_cmp" "$flags" "$W/$name.c.o" 2>"$W/$name.err"; then bad "$name does not build: $(head -3 "$W/$name.err")"; continue; fi
        if "$W/${name}_cmp" >"$W/$name.got"; then ok; else bad "$name: $(head -5 "$W/$name.got")"; fi
    done
else
    echo "SKIP comparisons: no clang"
fi

# scripts of the folders that need more than one command
for s in "$HERE"/link/*.sh; do
    progress_step "$(basename "$s")"
    [ -f "$s" ] || continue
    if sh "$s" "$MVC" "$W" "$LOWER" >"$W/script.log" 2>&1; then ok; else bad "$(basename "$s"): $(tail -5 "$W/script.log")"; fi
done

echo "passed $passed, failed $failed"
[ "$failed" = 0 ]
