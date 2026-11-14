#!/bin/sh
# build_chain.sh : the bootstrap chain, from the assembly-written primitive compiler to a reproducible bootstrap compiler (POSIX sh).
#
# Usage: sh build_chain.sh [--out DIR] [--arena-mb N] [--keep] [--verify-only FIRST SECOND THIRD]
#   (no mode)      build everything and verify; prints one block per step and the sha256 of every compiler
#   --out DIR      directory that receives the build products (default: a private temporary directory, removed on exit
#                  unless --keep is given; a given DIR is always kept)
#   --arena-mb N   the --arena-mb handed to every compiler of the chain (17 .. 64, default 24)
#   --keep         keep the temporary directory and print its path
#   --verify-only  skip the builds of the bootstrap compilers: build the primitive compiler and the gate programs, then verify the three
#                  given executables (this is how the tests check that a tampered copy is detected)
#
# Steps, in order:
#   1. primitive compiler    built by primitive/build.sh (needs only GNU as and ld)
#   2. gate programs         sha256sum, compare_files, verify_reproducibility, built by the primitive compiler only
#   3. committed unit        tools/amalgam.sh --check: src/bootstrap_compiler.vtra equals the part files
#   4. first generation      the bootstrap compiler built by the primitive compiler
#   5. second generation     the bootstrap compiler built by the first generation
#   6. third generation      the bootstrap compiler built by the second generation
#   7. verification          the gate programs compare the three: identical bytes, or the chain fails
#
# Exit status: 0 verified, 7 reproducibility mismatch (the generations differ), 2 usage error, 1 any other failure.

HERE=$(cd "$(dirname "$0")" && pwd)
LC_ALL=C
export LC_ALL
OUT=
KEEP=
ARENA=24
VERIFY_ONLY=
V_FIRST=
V_SECOND=
V_THIRD=

usage() { echo "usage: build_chain.sh [--out DIR] [--arena-mb N] [--keep] [--verify-only FIRST SECOND THIRD]" >&2; exit 2; }
while [ "$#" -gt 0 ]; do
    case $1 in
        --out) [ "$#" -ge 2 ] || usage; OUT=$2; shift ;;
        --arena-mb) [ "$#" -ge 2 ] || usage; ARENA=$2; shift ;;
        --keep) KEEP=1 ;;
        --verify-only) [ "$#" -ge 4 ] || usage; VERIFY_ONLY=1; V_FIRST=$2; V_SECOND=$3; V_THIRD=$4; shift 3 ;;
        *) usage ;;
    esac
    shift
done
case $ARENA in ''|*[!0-9]*) echo "build_chain: --arena-mb needs a number" >&2; exit 2 ;; esac
[ "$ARENA" -ge 17 ] && [ "$ARENA" -le 64 ] || { echo "build_chain: --arena-mb must be in 17..64" >&2; exit 2; }

if [ -z "$OUT" ]; then
    OUT=$(mktemp -d "${TMPDIR:-/tmp}/bootstrap-chain.XXXXXX") || exit 1
    if [ -n "$KEEP" ]; then echo "build products kept in $OUT"; else trap 'rm -rf "$OUT"' EXIT; fi
else
    mkdir -p "$OUT" || exit 1
fi
trap 'exit 130' INT TERM

step() { printf '\n== %s\n' "$*"; }
die() { echo "build_chain: $*" >&2; exit 1; }

step "primitive compiler (assembly source, built by primitive/build.sh)"
PRIMITIVE=$(sh "$HERE/primitive/build.sh" release "$OUT/primitive") || die "the primitive compiler did not build"
echo "built $PRIMITIVE"

step "gate programs (sha256sum, compare_files, verify_reproducibility; built by the primitive compiler only)"
sh "$HERE/gate/build_gate.sh" "$PRIMITIVE" "$OUT/gate" || die "the gate programs did not build"
SUM=$OUT/gate/sha256sum
CMPF=$OUT/gate/compare_files
VERIFY=$OUT/gate/verify_reproducibility
for g in "$SUM" "$CMPF" "$VERIFY"; do [ -x "$g" ] || die "gate program missing: $g"; done

if [ -n "$VERIFY_ONLY" ]; then
    FIRST=$V_FIRST; SECOND=$V_SECOND; THIRD=$V_THIRD
else
    UNIT=$HERE/src/bootstrap_compiler.vtra
    step "committed unit (src/bootstrap_compiler.vtra equals the part files)"
    sh "$HERE/tools/amalgam.sh" --check || die "the committed unit is not current: run sh tools/amalgam.sh"

    FIRST=$OUT/first_generation
    SECOND=$OUT/second_generation
    THIRD=$OUT/third_generation
    step "first generation (bootstrap compiler built by the primitive compiler)"
    "$PRIMITIVE" "$UNIT" -o "$FIRST" --arena-mb "$ARENA" || die "the primitive compiler rejected the bootstrap compiler"
    echo "built $FIRST"
    step "second generation (bootstrap compiler built by the first generation)"
    "$FIRST" "$UNIT" -o "$SECOND" --arena-mb "$ARENA" || die "the first generation rejected the bootstrap compiler"
    echo "built $SECOND"
    step "third generation (bootstrap compiler built by the second generation)"
    "$SECOND" "$UNIT" -o "$THIRD" --arena-mb "$ARENA" || die "the second generation rejected the bootstrap compiler"
    echo "built $THIRD"
fi

step "verification (sha256 and byte comparison by the gate programs)"
for f in "$FIRST" "$SECOND" "$THIRD"; do
    [ -f "$f" ] || die "not a file: $f"
done
"$SUM" "$FIRST" "$SECOND" "$THIRD" || die "sha256sum failed"
STATUS=0
for pair in "$FIRST:$SECOND" "$SECOND:$THIRD"; do
    a=${pair%%:*}
    b=${pair#*:}
    "$VERIFY" "$a" "$b"
    rc=$?
    if [ "$rc" != 0 ]; then
        echo "mismatch: $a and $b" >&2
        "$CMPF" "$a" "$b" >&2
        STATUS=$rc
    fi
done
if [ "$STATUS" != 0 ]; then
    echo "FAIL: the generations are not byte-identical (reproducibility mismatch)" >&2
    if [ "$STATUS" = 7 ]; then exit 7; fi
    exit 1
fi
echo
echo "OK: first, second and third generation are byte-identical"
exit 0
