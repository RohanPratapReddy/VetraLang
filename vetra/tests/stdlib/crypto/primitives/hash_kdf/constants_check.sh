#!/bin/sh
# constants_check.sh : recomputes the tabulated constants of keccak.vtra and blake2.vtra from their definitions in awk and compares them with the source.
#   Keccak round constants: FIPS 202 algorithm 5 (the degree 8 LFSR rc(t)); rho offsets (t+1)(t+2)/2 mod 64 and the lane order of pi: algorithms 2 and 3
#   (the walk (x, y) -> (y, 2x + 3y mod 5) from (1, 0)); SHA-224 initial state: the low halves of the SHA-384 initial state (FIPS 180-4 5.3.2);
#   BLAKE2b initial vectors equal the SHA-512 initial state, BLAKE2s the SHA-256 one (RFC 7693 2.6), compared with the std/core hash module.
# Exit 0 when all match, 1 otherwise.
HERE=$(cd "$(dirname "$0")" && pwd)
SRC=$HERE/../../../../../std/crypto/primitives
CORE=$HERE/../../../../../std/core/hash
export LC_ALL=C
T=$(mktemp -d "${TMPDIR:-/tmp}/hkconst.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
# round constants by the LFSR; lane bit j of RC[round] = rc(j + 7 * round) at bit position 2^j - 1
gawk -M 'function rc(t,   r, i, b, k) { if (t % 255 == 0) return 1
        r = 1; for (i = 1; i <= t % 255; i++) { r = r * 2; if (r >= 256) { r = r - 256; r = xor(r, 0x71) } } return and(r, 1) }
    BEGIN { for (ir = 0; ir < 24; ir++) { v = 0; for (j = 0; j <= 6; j++) if (rc(j + 7 * ir)) v += 2 ^ (2 ^ j - 1)
        printf "%016x\n", v } }' > "$T/rc"
command -v gawk > /dev/null || { echo "SKIP(gawk)"; exit 0; }
awk '/keccak_rc <- \[/ { on = 1 } on { print } on && /\];/ { exit }' "$SRC/hash/keccak.vtra" | grep -o '0x[0-9a-f]\{16\}' | sed 's/^0x//' > "$T/rc_src"
cmp -s "$T/rc" "$T/rc_src" || { echo "constants_check: Keccak round constants differ"; diff "$T/rc" "$T/rc_src" | head -5; exit 1; }
# rho offsets and pi lanes
awk 'BEGIN { x = 1; y = 0; for (t = 0; t < 24; t++) { rot = ((t + 1) * (t + 2) / 2) % 64; nx = y; ny = (2 * x + 3 * y) % 5; x = nx; y = ny; printf "%d %d\n", rot, x + 5 * y } }' > "$T/rp"
awk '/keccak_rotc <- \[/ { gsub(/.*\[/, ""); gsub(/\].*/, ""); gsub(/,/, " "); print }' "$SRC/hash/keccak.vtra" | tr -s ' ' '\n' | grep . > "$T/rot_src"
awk '/keccak_piln <- \[/ { gsub(/.*\[/, ""); gsub(/\].*/, ""); gsub(/,/, " "); print }' "$SRC/hash/keccak.vtra" | tr -s ' ' '\n' | grep . > "$T/pi_src"
paste -d' ' "$T/rot_src" "$T/pi_src" | cmp -s - "$T/rp" || { echo "constants_check: Keccak rho or pi tables differ"; exit 1; }
# SHA-224 initial state = low halves of the SHA-384 initial state
awk '/"hash_sha384_init"/ { on = 1 } on && /s.state\[/ { print; n++ } n == 8 { exit }' "$CORE/digest/sha512.vtra" | grep -o '0x[0-9a-f]\{16\}' | sed 's/^0x.\{8\}//' > "$T/s224"
awk '/"sha224_init"/ { on = 1 } on && /s.state\[/ { print; n++ } n == 8 { exit }' "$SRC/hash/sha_ext.vtra" | grep -o '0x[0-9a-f]\{8\}' | sed 's/^0x//' > "$T/s224_src"
cmp -s "$T/s224" "$T/s224_src" || { echo "constants_check: SHA-224 initial state differs"; exit 1; }
# BLAKE2 initial vectors
awk '/"hash_sha512_init"/ { on = 1 } on && /s.state\[/ { print; n++ } n == 8 { exit }' "$CORE/digest/sha512.vtra" | grep -o '0x[0-9a-f]\{16\}' > "$T/b2b"
awk '/blake2b_iv <- \[/ { on = 1 } on { print } on && /\];/ { exit }' "$SRC/hash/blake2.vtra" | grep -o '0x[0-9a-f]\{16\}' > "$T/b2b_src"
cmp -s "$T/b2b" "$T/b2b_src" || { echo "constants_check: BLAKE2b initial vectors differ"; exit 1; }
awk '/"hash_sha256_init"/ { on = 1 } on && /s.state\[/ { print; n++ } n == 8 { exit }' "$CORE/digest/sha256.vtra" | grep -o '0x[0-9a-f]\{8\}' > "$T/b2s"
awk '/blake2s_iv <- \[/' "$SRC/hash/blake2.vtra" | grep -o '0x[0-9a-f]\{8\}' > "$T/b2s_src"
cmp -s "$T/b2s" "$T/b2s_src" || { echo "constants_check: BLAKE2s initial vectors differ"; exit 1; }
echo "constants_check: ok"
