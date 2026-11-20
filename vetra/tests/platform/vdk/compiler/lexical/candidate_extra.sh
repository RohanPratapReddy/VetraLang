#!/bin/sh
# candidate_extra.sh : extra lexical checks of a CANDIDATE compiler against the primitive debug compiler as the oracle (POSIX sh +
# coreutils + awk). Not a replacement for run.sh (the goldens): it adds cases the goldens do not have.
#   1. hand-written cases for every token class and boundary: stdout, stderr and exit status of the candidate must equal the
#      primitive compiler's, byte for byte, with and without --eol-semicolons;
#   2. every accepted case again with CRLF line ends (the dump must not change) and with --dump-tokens-stored (same dump as the
#      streaming dump);
#   3. generated sources of 4 MiB - 1 and 4 MiB bytes (accepted by both at --arena-mb 64);
#   4. a seeded random differential (token soups and random bytes, with and without --eol-semicolons).
# Environment: CANDIDATE (required, built by candidate_build.sh), PRIMITIVE_DEBUG (default: built on demand), FUZZ_COUNT (default 300),
# FUZZ_SEED (default 1), TMPDIR. Output: one line per failure, a last line "candidate_extra: N passed, M failed".
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../../.." && pwd)
FUZZ=$ROOT/tests/platform/vdk/seed/fuzz
export LC_ALL=C
base_tmp=${TMPDIR:-/tmp}
T=$(mktemp -d "$base_tmp/lexextra.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
trap 'exit 130' INT TERM
[ -x "${CANDIDATE:-}" ] || { echo "FAIL candidate_extra: CANDIDATE is not an executable"; exit 99; }
PD=${PRIMITIVE_DEBUG:-}
if [ -z "$PD" ]; then PD=$(sh "$ROOT/platform/vdk/seed/build.sh" debug "$T/build") || { echo "FAIL build of the debug primitive compiler"; exit 99; }; fi
pass=0; fail=0
bad() { echo "FAIL $*"; fail=$((fail + 1)); }
good() { pass=$((pass + 1)); }

# run PROG DIR FILE FLAGS... -> $T/o.out $T/o.err $T/o.rc  (cwd = DIR, empty environment)
run() {
    rp=$1; rd=$2; rf=$3; shift 3
    ( cd "$rd" && env -i timeout 60 "$rp" "$rf" -o "$T/unused.bin" "$@" ) > "$T/o.out" 2> "$T/o.err" < /dev/null
    echo $? > "$T/o.rc"
}
# same NAME DIR FLAGS... : candidate versus oracle on DIR/NAME.vtra with --dump-tokens FLAGS
same() {
    n=$1; d=$2; shift 2
    run "$PD" "$d" "$n.vtra" --dump-tokens "$@"; cp "$T/o.out" "$T/p.out"; cp "$T/o.err" "$T/p.err"; cp "$T/o.rc" "$T/p.rc"
    run "$CANDIDATE" "$d" "$n.vtra" --dump-tokens "$@"
    for k in out err rc; do
        if ! cmp -s "$T/p.$k" "$T/o.$k"; then
            bad "$n $*: $k differs: oracle '$(head -c 120 "$T/p.$k" | tr '\n' '|')' candidate '$(head -c 120 "$T/o.$k" | tr '\n' '|')'"; return 1
        fi
    done
    good
    return 0
}

CASES=$T/cases
mkdir -p "$CASES"
NCASES=0
# tc NAME FORMAT : writes CASES/NAME.vtra from a printf format (octal escapes only; a literal percent is %%)
tc() { NCASES=$((NCASES + 1)); printf -- "$2" > "$CASES/$1.vtra"; }

# ---- white space, bytes, lines
tc empty ''
tc only-spaces '   \t  '
tc only-lf '\n\n\n'
tc only-cr '\r\r'
tc crlf-lines 'a\r\nb\r\n\r\nc'
tc lone-cr-between 'a\rb\rc\n'
tc tab-sep 'a\tb\t\tc'
tc formfeed 'a\014b'
tc vtab 'a\013b'
tc ctrl-01 '\001'
tc ctrl-1f 'x\037'
tc del 'x\177'
tc nul-first '\000abc'
tc nul-mid 'ab\000cd'
tc nul-last 'abc\000'
tc high-80 'a \200'
tc high-ff '\377'
tc bom '\357\273\277a'
tc high-after-ident 'abc\303\251'
tc lf-then-error 'a\nb\n\n@'
tc cr-only-line-count 'a\rb\r@'
# ---- comments
tc hash-eof '# only a comment'
tc hash-then-code '# c\nx # d\ny'
tc hash-nul '# a\000b\nx'
tc hash-nul-last '# a\000'
tc block-simple '/? c ?/ x'
tc block-multiline 'a /? l1\nl2\nl3 ?/ b\n@'
tc block-nested '/? a /? b ?/ c ?/'
tc block-overlap '/?/ x'
tc block-two-q '/??/ x'
tc block-empty '/??/'
tc block-unterminated 'x /? never'
tc block-unterminated-lines 'x\ny\n/? a\nb\nc'
tc block-open-only '/?'
tc block-open-one-byte '/?x'
tc block-closed-at-eof 'x /? c ?/'
tc block-nul '/? a\000b ?/'
tc block-nul-after-lf '/? a\nb\000 ?/'
tc block-nul-last '/? ab\000'
tc block-hides-quote '/? " ?/ x'
tc hash-hides-block '# /? \nx'
tc block-in-string '"/? a ?/" x'
tc block-high '/? \377\200 ?/ y'
tc block-q-slash-inside '/? a ? / b ?/ z'
tc slash-qmark-after-op 'a //? b'
# ---- identifiers
tc id-simple 'abc _x x_9 A1 _ __ ___ ____ _____'
tc id-len60 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
tc id-len61 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
tc id-len60-us '____________________________________________________________'
tc id-dunder '__x__'
tc id-dunder-digits '__0__'
tc id-dunder-long '__abcdefghij__'
tc id-dunder-line3 'a\nb\n__init__'
tc id-nodunder-4 '____ x'
tc id-nodunder-3us '___a__'
tc id-nodunder-trail '__ab_ ____x _____'
tc id-bool 'true false trueish falsey True FALSE'
tc id-types 'int64 uint64 uint8 bool ptr void load_u8 addr_of'
tc id-too-long-dunder '__aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa__'
# ---- $ keywords
tc kw-all '$struct $fn $var $buf $if $else $while $break $continue $ret $sys_open $sys_read $sys_write $sys_close $sys_mmap $sys_exit'
tc kw-adjacent '$if$else$while'
tc kw-upper '$IF'
tc kw-alone '$'
tc kw-alone-eof 'x $'
tc kw-digit '$1'
tc kw-underscore '$_if'
tc kw-unknown '$foo'
tc kw-sys-extra '$sys_open_'
tc kw-dunder '$__x__'
tc kw-dollar-dollar '$$if'
tc kw-prefix '$fnx'
tc kw-space '$ fn'
tc kw-len60 '$aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
tc kw-len61 '$aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
tc kw-len62 '$aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
# ---- integers
tc int-decimals '0 1 9 10 99 007 1_000 12_34_56 1_2'
tc int-max '18446744073709551615 0xFFFFFFFFFFFFFFFF 0b1111111111111111111111111111111111111111111111111111111111111111'
tc int-2pow63 '9223372036854775808 0x8000000000000000'
tc int-dec-overflow '18446744073709551616'
tc int-dec-overflow-20 '99999999999999999999'
tc int-dec-huge '184467440737095516150'
tc int-hex-17 '0x10000000000000000'
tc int-hex-leading-zeros '0x00000000000000000000000000000001 0x0000_0000_0000_0000_FF'
tc int-bin-65 '0b10000000000000000000000000000000000000000000000000000000000000000'
tc int-bin-leading-zeros '0b0000000000000000000000000000000000000000000000000000000000000000000001'
tc int-hex-overflow-then-g '0x10000000000000000g'
tc int-hex-mixed '0xdead_BEEF 0XAB'
tc int-hex-upper-x '0X1'
tc int-bin-upper-b '0B1'
tc int-hex-empty '0x'
tc int-bin-empty '0b'
tc int-hex-empty-eof-space '0x '
tc int-hex-g '0xg'
tc int-bin-2 '0b2'
tc int-bin-12 '0b12'
tc int-letters '12ab'
tc int-underscore-lead '0x_1'
tc int-underscore-lead-bin '0b_1'
tc int-underscore-trail '1_'
tc int-underscore-double '1__0'
tc int-underscore-letter '1_a'
tc int-underscore-ok-zero '0_1 0_0'
tc int-hex-underscore-trail '0x1_'
tc int-bin-underscore-ok '0b1_0 0b1_0_1'
tc int-bin-underscore-bad '0b1_2'
tc int-hex-underscore-g '0x0_g'
tc int-then-dot '1.5'
tc int-adjacent '1 2'
tc int-then-op '1+2 3<-4'
tc int-zero-x-eof '0x1f'
tc int-line '\n\n0x_1'
# ---- strings
tc str-simple '"hello" "" "a b"'
tc str-escapes '"a\\n\\t\\r\\\\\\"\\0b"'
tc str-hex '"\\x41\\xfF\\x00\\x7f\\xFF\\x0a\\x22\\x5c"'
tc str-hex-short '"\\x4"'
tc str-hex-bad '"\\xzz"'
tc str-hex-bad-second '"\\x4z"'
tc str-hex-eof '"\\x'
tc str-hex-eof-1 '"\\x4'
tc str-hex-eof-2 '"\\x41'
tc str-esc-q '"\\q"'
tc str-esc-quote '"\\'"'"'"'
tc str-esc-upper '"\\N"'
tc str-esc-nl '"a\\\nb"'
tc str-esc-eof '"a\\'
tc str-newline '"abc\ndef"'
tc str-cr '"abc\rdef"'
tc str-unterminated '"abc'
tc str-unterminated-line2 'x\n"abc'
tc str-high '"\303\251\377\200"'
tc str-control '"\001\037\177"'
tc str-nul '"a\000b"'
tc str-comment-markers '"# /? ?/" x'
tc str-hash-in-string '"#" "/?" "?/"'
tc str-quote-in-comment '# " \nx'
tc str-adjacent '"a""b"'
tc str-ident-after '"a"b'
tc str-in-eol 'x <- "a"\ny'
# ---- operators
tc op-all '+ - * // %% & | ^ ~ <&s >&s == != < <= > >= && || ! <- -> ( ) { } [ ] , ; : .'
tc op-glued '+-*//%%&|^~<&s>&s==!=<<=>>=&&||!<-->(){}[],;:.'
tc op-shift-b 'a <&sb'
tc op-shift-two '<< >>'
tc op-shift-upper '<&S'
tc op-shift-amp '<&x'
tc op-shift-eof '<&'
tc op-shift-eof-s '<&s'
tc op-assign-glued 'a<-b a< -1 a<-1'
tc op-triple-lt '<<<'
tc op-le-minus '<=-'
tc op-arrow-chain '-->'
tc op-slash-alone 'a / b'
tc op-slash-eof '/'
tc op-slash-eof-after '// /'
tc op-triple-slash '///'
tc op-eq-alone 'a = b'
tc op-eq-eof '='
tc op-eq3 '==='
tc op-bang-eq3 '!=='
tc op-and3 '&&&'
tc op-or3 '|||'
tc op-at '@'
tc op-backtick '`'
tc op-backslash '\\'
tc op-qmark '?'
tc op-quote "'"
tc op-qmark-slash '?/'
tc op-line-number 'a\n\n\n%%x\n@'
# ---- end-of-line rule
EOLC=
eolc() { tc "$1" "$2"; EOLC="$EOLC $1"; }
eolc eol-basic 'a <- 1\nb <- 2\n'
eolc eol-no-final-lf 'a <- 1\nb <- 2'
eolc eol-explicit-semi 'a <- 1;\nb <- 2;\n'
eolc eol-cont-plus 'a <- 1 +\n2\n'
eolc eol-cont-minus 'a <- 1 -\n2\n'
eolc eol-cont-star 'a <- 1 *\n2\n'
eolc eol-cont-assign 'a <-\n2\n'
eolc eol-cont-arrow '$fn:"f"() ->\nint64 {\n}\n'
eolc eol-cont-andand 'a &&\nb\n'
eolc eol-cont-oror 'a ||\nb\n'
eolc eol-cont-comma 'f(a,\nb)\n'
eolc eol-cont-dot 'a.\nb\n'
eolc eol-term-floordiv 'a //\nb\n'
eolc eol-term-percent 'a %%\nb\n'
eolc eol-term-eq 'a ==\nb\n'
eolc eol-term-ne 'a !=\nb\n'
eolc eol-term-lt 'a <\nb\n'
eolc eol-term-amp 'a &\nb\n'
eolc eol-term-pipe 'a |\nb\n'
eolc eol-term-bang 'a !\nb\n'
eolc eol-term-tilde 'a ~\nb\n'
eolc eol-term-shl 'a <&s\nb\n'
eolc eol-term-colon 'a:\nb\n'
eolc eol-term-ident-kw 'x\n$ret\ntrue\n'
eolc eol-term-str 'x <- "s"\n'
eolc eol-after-rparen 'f(a)\ng(b)\n'
eolc eol-after-rbrack 'a[1]\nb\n'
eolc eol-paren-span 'f(a,\nb\nc)\nd\n'
eolc eol-paren-span-2 '(\n(\na\n)\n)\nb\n'
eolc eol-bracket-span '[\n1\n2\n]\nx\n'
eolc eol-unbalanced-close ')\n]\nx\n'
eolc eol-unbalanced-open '(\nx\ny\n'
eolc eol-brace-line 'f {\nx\n}\ny\n'
eolc eol-brace-same-line '{ x }\ny\n'
eolc eol-semi-brace '$fn:"f"() {\n$ret 1;\n}\n'
eolc eol-blank-lines '\n\na\n\n\nb\n\n'
eolc eol-comment-lines '# c\na # d\n# e\nb\n'
eolc eol-comment-after-op 'a +  # c\nb\n'
eolc eol-block-with-lf 'a /? x\ny ?/ b\n'
eolc eol-block-without-lf 'a /? x ?/ b\n'
eolc eol-block-only-line '/? x\ny ?/\na\n'
eolc eol-block-after-cont 'a + /? x\ny ?/ b\n'
eolc eol-eof-after-op 'a +'
eolc eol-eof-after-op-lf 'a +\n'
eolc eol-eof-after-semi 'a;'
eolc eol-crlf 'a <- 1\r\nb <- 2\r\n'
eolc eol-cr-alone 'a\rb\n'
eolc eol-error-after 'a\n@\n'
eolc eol-lines 'a\n\nb +\n\nc\nd\n'
eolc eol-empty ''
eolc eol-only-lf '\n\n'
eolc eol-prog '$fn:"main"(int64 argc, ptr argv) -> int64 {\n    $var: int64 x <- 1\n    $if (x ==\n        1) {\n        x <- x +\n            2\n    }\n    $ret x\n}\n'

# ---- run the hand-written cases
for f in "$CASES"/*.vtra; do
    n=$(basename "$f" .vtra)
    same "$n" "$CASES"
    same "$n" "$CASES" --eol-semicolons
done

# ---- CRLF twins and stored dumps
mkdir -p "$T/crlf"
for f in "$CASES"/*.vtra; do
    n=$(basename "$f" .vtra)
    for fl in "" "--eol-semicolons"; do
        run "$CANDIDATE" "$CASES" "$n.vtra" --dump-tokens $fl; cp "$T/o.out" "$T/lf.out"; cp "$T/o.rc" "$T/lf.rc"; cp "$T/o.err" "$T/lf.err"
        # CRLF twin: a CR before every LF (same file name, other directory)
        sed 's/$/\r/' "$f" > "$T/crlf/$n.vtra"
        # the twin may differ from the LF source only through CR rules; the oracle decides (compare candidate with it)
        run "$PD" "$T/crlf" "$n.vtra" --dump-tokens $fl; cp "$T/o.out" "$T/pc.out"; cp "$T/o.err" "$T/pc.err"; cp "$T/o.rc" "$T/pc.rc"
        run "$CANDIDATE" "$T/crlf" "$n.vtra" --dump-tokens $fl
        if cmp -s "$T/pc.out" "$T/o.out" && cmp -s "$T/pc.err" "$T/o.err" && cmp -s "$T/pc.rc" "$T/o.rc"; then good; else bad "crlf twin of $n $fl differs from the oracle"; fi
        # stored dump equals the streaming dump for accepted sources; for rejected ones only stderr and status must agree
        run "$CANDIDATE" "$CASES" "$n.vtra" --dump-tokens-stored $fl
        if [ "$(cat "$T/lf.rc")" = 0 ]; then
            if cmp -s "$T/lf.out" "$T/o.out" && [ "$(cat "$T/o.rc")" = 0 ]; then good; else bad "stored dump of $n $fl differs from the streaming dump"; fi
        else
            if cmp -s "$T/lf.err" "$T/o.err" && [ "$(cat "$T/lf.rc")" = "$(cat "$T/o.rc")" ]; then good; else bad "stored scan of $n $fl: diagnostic differs from streaming"; fi
        fi
    done
done
# CRLF equivalence proper: for accepted sources the CRLF twin's dump equals the LF dump
for n in eol-basic eol-prog eol-paren-span eol-comment-lines; do
    sed 's/$/\r/' "$CASES/$n.vtra" > "$T/crlf/$n.vtra"
    run "$CANDIDATE" "$CASES" "$n.vtra" --dump-tokens --eol-semicolons; cp "$T/o.out" "$T/lf.out"
    run "$CANDIDATE" "$T/crlf" "$n.vtra" --dump-tokens --eol-semicolons
    if cmp -s "$T/lf.out" "$T/o.out"; then good; else bad "CRLF dump of $n differs from the LF dump"; fi
done

# ---- big sources (4 MiB - 1 and 4 MiB bytes), --arena-mb 64 for both compilers
BIG=$T/big; mkdir -p "$BIG"
big() { # name : source in BIG/name.vtra
    same "$1" "$BIG" --arena-mb 64
}
awk 'BEGIN { for (i = 0; i < 2097151; i++) printf "a "; printf "a" }' > "$BIG/idents-4mib-1.vtra"; big idents-4mib-1
awk 'BEGIN { for (i = 0; i < 2097152; i++) printf "a "; }' > "$BIG/idents-4mib.vtra"; big idents-4mib
{ printf '#'; head -c 4194301 /dev/zero | tr '\0' x; printf '\n'; } > "$BIG/hash-4mib-1.vtra"; big hash-4mib-1
{ printf '#'; head -c 4194302 /dev/zero | tr '\0' x; printf '\n'; } > "$BIG/hash-4mib.vtra"; big hash-4mib
{ printf '/?'; head -c 4194297 /dev/zero | tr '\0' y; printf '?/ z'; } > "$BIG/block-4mib-1.vtra"; big block-4mib-1
{ printf '/?'; head -c 4194298 /dev/zero | tr '\0' y; printf '?/ z'; } > "$BIG/block-4mib.vtra"; big block-4mib
{ head -c 4194302 /dev/zero | tr '\0' '\n'; printf 'x'; } > "$BIG/newlines-4mib-1.vtra"; big newlines-4mib-1
{ printf '"'; head -c 4194301 /dev/zero | tr '\0' s; printf '"'; } > "$BIG/string-4mib-2.vtra"; big string-4mib-2
{ printf '"'; head -c 4194302 /dev/zero | tr '\0' s; printf '"'; } > "$BIG/string-4mib.vtra"; big string-4mib
awk 'BEGIN { for (i = 0; i < 1398100; i++) printf "x\r\n"; printf "x" }' > "$BIG/crlf-4mib-1.vtra"; big crlf-4mib-1
awk 'BEGIN { for (i = 0; i < 349525; i++) printf "0x1F_FF+\"s\\n\";\n"; }' > "$BIG/mixed-big.vtra"; big mixed-big
{ head -c 4194303 /dev/zero | tr '\0' '1'; } > "$BIG/digits-4mib-1.vtra"; big digits-4mib-1
{ head -c 4194303 /dev/zero | tr '\0' '('; } > "$BIG/parens-4mib-1.vtra"
run "$CANDIDATE" "$BIG" parens-4mib-1.vtra --dump-tokens --arena-mb 64; if [ "$(cat "$T/o.rc")" = 0 ] && [ "$(wc -l < "$T/o.out")" -eq 4194304 ]; then good; else bad "parens-4mib-1 streaming dump"; fi
awk 'BEGIN { for (i = 0; i < 700000; i++) printf "a\n"; }' > "$BIG/eol-700k.vtra"; same eol-700k "$BIG" --arena-mb 64 --eol-semicolons
run "$CANDIDATE" "$BIG" eol-700k.vtra --dump-tokens-stored --arena-mb 64 --eol-semicolons; cp "$T/o.out" "$T/st.out"
run "$CANDIDATE" "$BIG" eol-700k.vtra --dump-tokens --arena-mb 64 --eol-semicolons
if cmp -s "$T/st.out" "$T/o.out"; then good; else bad "eol-700k stored dump differs"; fi

# ---- seeded random differential
FUZZ_COUNT=${FUZZ_COUNT:-300}
FUZZ_SEED=${FUZZ_SEED:-1}
FZ=$T/fz; mkdir -p "$FZ"
i=0
while [ "$i" -lt "$FUZZ_COUNT" ]; do
    s=$((FUZZ_SEED * 100000 + i))
    if [ $((i % 3)) -eq 2 ]; then
        awk -v SEED=$s -f "$FUZZ/prng.awk" -f "$FUZZ/gen_bytes.awk" /dev/null > "$FZ/esc"; printf "$(cat "$FZ/esc")" > "$FZ/f.vtra"
    else
        awk -v SEED=$s -f "$FUZZ/prng.awk" -f "$FUZZ/gen_soup.awk" /dev/null > "$FZ/f.vtra"
    fi
    if [ $((i % 2)) -eq 0 ]; then fl=--eol-semicolons; else fl=; fi
    # shellcheck disable=SC2086
    if same f "$FZ" $fl; then :; else cp "$FZ/f.vtra" "$T/fail-$s.vtra"; echo "  (seed $s)"; fi
    i=$((i + 1))
done

echo "candidate_extra: $pass passed, $fail failed ($NCASES hand-written cases)"
[ "$fail" -eq 0 ]
