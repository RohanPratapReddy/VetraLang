#!/bin/sh
# constants_check.sh : recomputes the SHA-2 constants from their definition with bc and compares them with the source of the hash module.
# K256: first 32 bits of the fractional parts of the cube roots of the first 64 primes; K512: first 64 bits, 80 primes; H512: square roots of
# the first 8 primes (64 bits); H384: square roots of primes 9..16 (64 bits); H256: first 32 bits of the square roots of the first 8 primes.
# Exit 0 when every constant matches, 1 otherwise, SKIP(bc) (exit 0) when bc is missing.
HERE=$(cd "$(dirname "$0")" && pwd)
SRC=$HERE/../../../../std/core/src/hash
command -v bc > /dev/null || { echo "SKIP(bc)"; exit 0; }
export LC_ALL=C BC_LINE_LENGTH=0
T=$(mktemp -d "${TMPDIR:-/tmp}/shaconst.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
primes() { n=2; c=0; while [ $c -lt $1 ]; do p=1; i=2; while [ $((i*i)) -le $n ]; do [ $((n%i)) -eq 0 ] && p=0 && break; i=$((i+1)); done; [ $p -eq 1 ] && echo $n && c=$((c+1)); n=$((n+1)); done; }
primes 80 > "$T/p"
cat > "$T/k.bc" <<'XX'
define t(x){ auto o; o=scale; scale=0; x=x/1; scale=o; return x }
define hexfrac(v,d){ auto f; f=v-t(v); return t(f*(16^d)) }
define cbrt(x){ auto r,i; r=x/3+1; for(i=0;i<300;i++){ r=(2*r+x/(r*r))/3 }; return r }
scale=90
obase=16
XX
pad() { awk -v d="$1" '{ s = tolower($1); while (length(s) < d) s = "0" s; print s }'; }
calc() { for p in $(sed -n "$1,$2p" "$T/p"); do echo "hexfrac($3($p),$4)"; done | cat "$T/k.bc" - | bc | pad "$4"; }
calc 1 64 cbrt 8 > "$T/k256"; calc 1 80 cbrt 16 > "$T/k512"; calc 1 8 sqrt 16 > "$T/h512"; calc 9 16 sqrt 16 > "$T/h384"; calc 1 8 sqrt 8 > "$T/h256"
lits() { grep -o '0x[0-9a-fA-F]\{8,16\}' "$1" | sed 's/^0x//' | tr 'A-F' 'a-f'; }
rc=0
# the K tables are the array literals; the initial states are the assignments to state[0..7] of the init functions
lits_in() { awk -v from="$2" -v to="$3" 'index($0, from) { on = 1 } on { print } on && index($0, to) { exit }' "$1" | grep -o '0x[0-9a-fA-F]\{8,16\}' | sed 's/^0x//' | tr 'A-F' 'a-f'; }
lits_in "$SRC/digest_sha256.vtra" 'hash_sha256_k <- [' '];' > "$T/s256k"
lits_in "$SRC/digest_sha512.vtra" 'hash_sha512_k <- [' '];' > "$T/s512k"
lits_in "$SRC/digest_sha512.vtra" '"hash_sha512_init"' 'hash_sha384_init' | head -8 > "$T/s512h"
lits_in "$SRC/digest_sha512.vtra" '"hash_sha384_init"' 'hash_sha512_compress' | head -8 > "$T/s384h"
lits_in "$SRC/digest_sha256.vtra" '"hash_sha256_init"' 'hash_sha256_compress' | head -8 > "$T/s256h"
for pair in k256:s256k k512:s512k h512:s512h h384:s384h h256:s256h; do
    a=${pair%%:*}; b=${pair##*:}
    if cmp -s "$T/$a" "$T/$b"; then echo "ok $a $(wc -l < "$T/$a")"; else echo "FAIL $a differs from the source"; rc=1; fi
done
exit $rc
