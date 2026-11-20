#!/bin/sh
# tests/platform/vdk/seed/lex/run.sh : lexer layer (L2 token goldens + diagnostics + generated big inputs).
# Environment (set by tests/platform/vdk/seed/run.sh): PRIMITIVE_DEBUG = debug binary (has --dump-tokens), PRIMITIVE_SELFTEST
# (optional) = selftest binary, TMPDIR.  Without PRIMITIVE_DEBUG the debug binary is built from this tree.
# One line per failure on stdout, a summary line at the end, exit 0 iff everything passed.
# POSIX sh + coreutils + binutils + awk only.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../../.." && pwd)                 # .../vetra
T=$(mktemp -d "${TMPDIR:-/tmp}/lexrun.XXXXXX")
trap 'rm -rf "$T"' EXIT INT TERM
BIN=${PRIMITIVE_DEBUG:-}
if [ -z "$BIN" ]; then
    BIN=$("$ROOT/platform/vdk/seed/build.sh" debug "$T/build") || { echo "FAIL build of the debug binary"; exit 1; }
fi
[ -x "$BIN" ] || { echo "FAIL no executable debug binary: $BIN"; exit 1; }

pass=0
fail=0
bad() { echo "FAIL $1"; fail=$((fail + 1)); }
good() { pass=$((pass + 1)); }

# run NAME-in-dir DIR SRC [flags...]: stdout -> $T/out, stderr -> $T/err, status in $rc
run() {
    d=$1; s=$2; shift 2
    ( cd "$d" && "$BIN" "$s" -o "$T/a.out" "$@" ) > "$T/out" 2> "$T/err"
    rc=$?
}

# ---- golden files ---------------------------------------------------------------------------------------
for src in "$HERE"/*.vtra; do
    n=$(basename "$src" .vtra)
    flags=
    [ -f "$HERE/$n.flags" ] && flags=$(cat "$HERE/$n.flags")
    if [ -f "$HERE/$n.tok" ]; then
        # shellcheck disable=SC2086
        run "$HERE" "$n.vtra" --dump-tokens $flags
        if [ $rc -ne 0 ]; then bad "$n: exit status $rc, expected 0 (stderr: $(head -c 200 "$T/err"))"; continue; fi
        if [ -s "$T/err" ]; then bad "$n: unexpected stderr: $(head -c 200 "$T/err")"; continue; fi
        if ! cmp -s "$T/out" "$HERE/$n.tok"; then
            bad "$n: token stream differs: $(diff "$HERE/$n.tok" "$T/out" | head -n 4 | tr '\n' '|' | head -c 300)"
            continue
        fi
        cp "$T/out" "$T/out.first"
        # shellcheck disable=SC2086
        run "$HERE" "$n.vtra" --dump-tokens $flags
        if ! cmp -s "$T/out" "$T/out.first"; then bad "$n: second run differs (not deterministic)"; continue; fi
        good
    elif [ -f "$HERE/$n.err" ]; then
        # shellcheck disable=SC2086
        run "$HERE" "$n.vtra" --dump-tokens $flags
        if [ $rc -ne 1 ]; then bad "$n: exit status $rc, expected 1"; continue; fi
        if ! cmp -s "$T/err" "$HERE/$n.err"; then
            bad "$n: diagnostic differs: want '$(head -c 200 "$HERE/$n.err")' got '$(head -c 200 "$T/err")'"
            continue
        fi
        good
    else
        bad "$n: no .tok or .err golden"
    fi
done

# ---- CRLF == LF: the *_crlf / *_lf pairs must give identical dumps ----------------------------------------
for lf in "$HERE"/crlf_lf_*_lf.vtra; do
    b=$(basename "$lf" _lf.vtra)
    run "$HERE" "${b}_lf.vtra" --dump-tokens; cp "$T/out" "$T/lf.out"
    run "$HERE" "${b}_crlf.vtra" --dump-tokens
    if cmp -s "$T/out" "$T/lf.out"; then good; else bad "$b: CRLF and LF dumps differ"; fi
done

# ---- generated inputs (sizes up to 4 MiB - 1) ---------------------------------------------------------------
gen_check() { # name; uses $T/g.vtra and the expectation computed by the caller in $T/exp
    run "$T" g.vtra --dump-tokens
    if [ $rc -ne 0 ]; then bad "$1: exit status $rc (stderr: $(head -c 200 "$T/err"))"; return; fi
    if cmp -s "$T/out" "$T/exp"; then good; else bad "$1: token stream differs"; fi
}
# 4 MiB - 1 bytes of identifiers ("a " x 2097151 + "a")
awk 'BEGIN { for (i = 0; i < 2097151; i++) printf "a "; printf "a" }' > "$T/g.vtra"
sz=$(wc -c < "$T/g.vtra")
[ "$sz" -eq 4194303 ] || bad "big-idents: generator made $sz bytes"
run "$T" g.vtra --dump-tokens
if [ $rc -ne 0 ]; then bad "big-idents-4mib-1: exit status $rc"; else
    first=$(head -n 1 "$T/out"); last=$(tail -n 1 "$T/out"); cnt=$(wc -l < "$T/out")
    uq=$(cut -d' ' -f1-4 "$T/out" | uniq -c | wc -l)
    if [ "$first" = "IDENT 1 0xaf63dc4c8601ec8c a" ] && [ "$last" = "EOF 1" ] && [ "$cnt" -eq 2097153 ] && [ "$uq" -eq 2 ]; then good
    else bad "big-idents-4mib-1: first='$first' last='$last' lines=$cnt groups=$uq"; fi
fi
# 4 MiB - 1 bytes: one '#' comment
{ printf '#'; head -c 4194301 /dev/zero | tr '\0' x; printf '\n'; } > "$T/g.vtra"
printf 'EOF 2\n' > "$T/exp"
gen_check big-hash-comment-4mib-1
# 4 MiB - 1 bytes: one block comment, then an identifier
{ printf '/?'; head -c 4194297 /dev/zero | tr '\0' y; printf '?/ z'; } > "$T/g.vtra"
printf 'IDENT 1 0x%s z\nEOF 1\n' af63f74c86021a6d > "$T/exp"
sz=$(wc -c < "$T/g.vtra"); [ "$sz" -eq 4194303 ] || bad "big-block: generator made $sz bytes"
gen_check big-block-comment-4mib-1
# 4 MiB - 1 bytes of newlines + one identifier: line number 4194303
{ head -c 4194302 /dev/zero | tr '\0' '\n'; printf 'x'; } > "$T/g.vtra"
printf 'IDENT 4194303 0x%s x\nEOF 4194303\n' af63f54c86021707 > "$T/exp"
gen_check big-newlines-4mib-1
# 4 MiB - 1 bytes: CRLF lines "x\r\n" (1398101 lines) -> identifiers on lines 1..1398101
awk 'BEGIN { for (i = 0; i < 1398100; i++) printf "x\r\n"; printf "x" }' > "$T/g.vtra"
awk 'BEGIN { for (i = 1; i <= 1398100; i++) printf "IDENT %d 0xaf63f54c86021707 x\n", i; printf "IDENT 1398101 0xaf63f54c86021707 x\nEOF 1398101\n" }' > "$T/exp"
gen_check big-crlf-lines
# many strings: 100000 x 10 bytes, 11 pool bytes each
awk 'BEGIN { for (i = 1; i <= 100000; i++) printf "\"0123456789\"\n" }' > "$T/g.vtra"
awk 'BEGIN { for (i = 1; i <= 100000; i++) printf "STR %d 10 \"0123456789\"\n", i; printf "EOF 100001\n" }' > "$T/exp"
gen_check strpool-100k-strings
# string pool exhaustion: three 900000-byte strings overflow the 2 MiB data region at the third
S9=$(head -c 900000 /dev/zero | tr '\0' s)
printf '"%s"\n"%s"\n"%s"\n' "$S9" "$S9" "$S9" > "$T/strpool.vtra"
run "$T" strpool.vtra --dump-tokens
if [ $rc -eq 1 ] && grep -q '^\[ERR_BOOT_002\] .* (strpool.vtra:3)$' "$T/err"; then good; else bad "strpool-full: rc=$rc err='$(head -c 200 "$T/err")'"; fi
# the same two strings alone fit
printf '"%s"\n"%s"\n' "$S9" "$S9" > "$T/strpool2.vtra"
run "$T" strpool2.vtra --dump-tokens
if [ $rc -eq 0 ] && [ "$(wc -l < "$T/out")" -eq 3 ]; then good; else bad "strpool-two-big-strings: rc=$rc"; fi
# a 100000-byte string (long escape-free text) round-trips
S1=$(head -c 100000 /dev/zero | tr '\0' q)
printf '"%s"\n' "$S1" > "$T/g.vtra"
printf 'STR 1 100000 "%s"\nEOF 2\n' "$S1" > "$T/exp"
gen_check str-100000-bytes

# ---- in-binary selftest of the lexer ---------------------------------------------------------------------------
if [ -n "${PRIMITIVE_SELFTEST:-}" ] && [ -x "${PRIMITIVE_SELFTEST}" ]; then
    "$PRIMITIVE_SELFTEST" "$HERE/prog_hello.vtra" -o "$T/a.out" > "$T/st.out" 2> "$T/st.err"
    np=$(grep -c '^PASS lex-' "$T/st.out")
    nf=$(grep -c '^FAIL lex-' "$T/st.out")
    if [ "$nf" -eq 0 ] && [ "$np" -ge 20 ]; then pass=$((pass + np)); else bad "selftest: lex PASS=$np FAIL=$nf"; grep '^FAIL lex-' "$T/st.out"; fi
fi

echo "lex: $pass passed, $fail failed"
[ $fail -eq 0 ]
