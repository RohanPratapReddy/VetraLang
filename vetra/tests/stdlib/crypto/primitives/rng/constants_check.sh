#!/bin/sh
# constants_check.sh : recomputes the six moduli of field.vtra from their definitions with bc and compares them with the limbs of the source.
#   2^255 - 19, 2^252 + 27742317777372353535851937790883648493 (RFC 7748, RFC 8032), 2^256 - 2^32 - 977 and the group order of secp256k1 (SEC 2),
#   2^256 - 2^224 + 2^192 + 2^96 - 1 and the group order of P-256 (FIPS 186-5 D.1.2.3), the orders as decimal numbers of the standards.
# Exit 0 when every constant matches, 1 otherwise, SKIP(bc) (exit 0) when bc is missing.
HERE=$(cd "$(dirname "$0")" && pwd)
SRC=$HERE/../../../../../std/crypto/primitives/number/field.vtra
command -v bc > /dev/null || { echo "SKIP(bc)"; exit 0; }
export LC_ALL=C BC_LINE_LENGTH=0
rc=0
chk() { # NAME BC-EXPRESSION
    want=$(printf 'obase=16\n%s\n' "$2" | bc | tr 'A-F' 'a-f' | awk '{ s = $0; while (length(s) < 64) s = "0" s; print s }')
    got=$(awk -v n="$1" '$0 ~ "MR_" n " <- \\[" { gsub(/.*\[/, ""); gsub(/\].*/, ""); gsub(/[ ,]/, " "); c = split($0, l, " "); s = ""; for (i = c; i >= 1; i--) { h = tolower(l[i]); sub(/^0x/, "", h); s = s h } print s }' "$SRC")
    [ "$want" = "$got" ] || { echo "constants_check: $1 differs: $want vs $got"; rc=1; }
}
chk P25519 "2^255-19"
chk L25519 "2^252+27742317777372353535851937790883648493"
chk P256K1 "2^256-2^32-977"
chk N256K1 "115792089237316195423570985008687907852837564279074904382605163141518161494337"
chk P256 "2^256-2^224+2^192+2^96-1"
chk N256 "115792089210356248762697446949407573529996955224135760342422259061068512044369"
[ $rc -eq 0 ] && echo "constants_check: ok"
exit $rc
