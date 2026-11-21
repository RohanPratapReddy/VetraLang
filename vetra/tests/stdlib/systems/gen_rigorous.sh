#!/bin/sh
# gen_rigorous.sh [--check] : writes the rigorous_*.vtra units of this suite (fixed seeds, deterministic); with --check compares them with the files on disk.
# Every call line has the shape  tk_u64(f(args)); tk_nl();  (a bool result is wrapped in b2u). The expectations are written by an independent oracle, not by this script.
# Spec line: NAME RESULT(u|i|b) COUNT ARGKIND...   ARGKIND: u8 u16 u32 u64 s:MAX r:LO:HI c:v1,v2,...   (edge values are mixed into the random ones)
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../tools/nest_name.sh"
OUT=$(mktemp -d "${TMPDIR:-/tmp}/genrig.XXXXXX") || exit 99; trap 'rm -rf "$OUT"' EXIT
[ "$1" = "--check" ] && CHECK=1
spec() { # case module seed
awk -v seed="$3" -v mod="$2" '
function nxt() { x = (x * 48271) % 2147483647; return x }
function r16() { return nxt() % 65536 }
function hexn(n,   s, i) { s = "0x"; for (i = 0; i < n; i++) s = s sprintf("%04x", r16()); return s }
function pick(k,   e, n, a, c, v) {
    c = nxt() % 4
    if (k == "u8") { if (c == 0) { split("0 1 127 128 254 255", a, " "); return a[1 + nxt() % 6] } return nxt() % 256 }
    if (k == "u16") { if (c == 0) { split("0 1 255 256 32767 32768 65535", a, " "); return a[1 + nxt() % 7] } return r16() }
    if (k == "u32") { if (c == 0) { split("0x0 0x1 0xFFFF 0x10000 0x7FFFFFFF 0x80000000 0xFFFFFFFF", a, " "); return a[1 + nxt() % 7] } return hexn(2) }
    if (k == "u64") { if (c == 0) { split("0x0 0x1 0xFFF 0x1000 0x7FFFFFFFFFFFFFFF 0x8000000000000000 0xFFFFFFFFFFFFFFFF 0xFFFFFFFFFFFFFFFE 0xFFFFFFFFFFFFF000", a, " "); return a[1 + nxt() % 9] } return hexn(4) }
    if (substr(k, 1, 2) == "s:") { return nxt() % (substr(k, 3) + 1) }
    if (substr(k, 1, 2) == "r:") { split(substr(k, 3), a, ":"); return a[1] + nxt() % (a[2] - a[1] + 1) }
    if (substr(k, 1, 2) == "c:") { n = split(substr(k, 3), a, ","); return a[1 + nxt() % n] }
}
BEGIN { x = seed; print "$lang: 9;"; print "$import: $tk::testkit;"; print "$import: $stdlib::" mod ";"
  print "$fn:\"b2u\"(bool b) -> uint64 { $if (b) { $ret 1; } $ret 0; }"; print "$fn:\"main\"() -> int64 {"; print "    tk_init();" }
$1 == "@raw" { sub(/^@raw /, ""); pro = pro $0 "\n"; next }
{ name = $1; res = $2; cnt = $3
  for (n = 0; n < cnt; n++) { args = ""
    for (i = 4; i <= NF; i++) args = args (i > 4 ? ", " : "") pick($i)
    call = name "(" args ")"
    if (res == "b") printf "    tk_u64(b2u(%s)); tk_nl();\n", call
    else if (res == "i") printf "    tk_i64(%s); tk_nl();\n", call
    else printf "    tk_u64(%s); tk_nl();\n", call }
}
END { print "    $ret tk_finish();"; print "}" }'
}
emit() { # case module seed ; spec on stdin
    t=$(mktemp "${TMPDIR:-/tmp}/genspec.XXXXXX"); cat > "$t"
    # raw lines go before main: split them out
    grep '^@raw ' "$t" | sed 's/^@raw //' > "$t.raw"
    grep -v '^@raw ' "$t" > "$t.body"
    { spec "$1" "$2" "$3" < "$t.body" | sed -n '1,4p'; cat "$t.raw"; spec "$1" "$2" "$3" < "$t.body" | sed -n '5,$p'; } > "$OUT/$1.vtra"
    rm -f "$t" "$t.raw" "$t.body"
}
errcase() { # module first_code last_code : every code of the band and one past each end, plus 0 and a negative
    { echo '$lang: 9;'; echo '$import: $tk::testkit;'; echo "\$import: \$stdlib::$1;"
      echo '$fn:"b2u"(bool b) -> uint64 { $if (b) { $ret 1; } $ret 0; }'; echo '$fn:"main"() -> int64 {'; echo '    tk_init();'
      for c in -1 0 $(awk -v a="$2" -v b="$3" 'BEGIN { for (i = a - 1; i <= b + 1; i++) print i }'); do
          echo "    tk_str($1_error_message($c)); tk_str(\" \"); tk_u64(b2u($1_error_known($c))); tk_nl();"
      done
      echo '    $ret tk_finish();'; echo '}'; } > "$OUT/rigorous_$1_errors.vtra"
}
. "$HERE/gen_rigorous.specs"
if [ -n "${CHECK:-}" ]; then
    nest_install "$OUT" "$HERE" check || { echo "gen_rigorous: differs"; exit 1; }
    echo "gen_rigorous: ok"
else
    nest_install "$OUT" "$HERE"
fi
