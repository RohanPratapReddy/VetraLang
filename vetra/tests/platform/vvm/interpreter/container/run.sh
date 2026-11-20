#!/bin/sh
# tests/platform/vvm/interpreter/container/run.sh : layer "container" = hashes against independent oracles (sha256sum, the published CRC-32C check values), and the
# container writer/reader against the awk assembler: for every assembled case in the other layers, vmtool canon (reader -> writer) must reproduce the
# file byte for byte, vmtool rehash must leave it unchanged, and the stored section checksums must equal CRC-32C values computed from the section bytes
# cut out with dd. Header and table fields are cross-checked with od.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
t_init container
D=$T_DIR
# --- SHA-256 against sha256sum
printf '' > "$D/empty"; printf 'abc' > "$D/abc"; head -c 100000 /dev/zero | tr '\0' 'a' > "$D/many_a"
awk 'BEGIN { for (i = 0; i < 70000; i++) printf "%c", (i * 7 + 3) % 256 }' > "$D/pattern"
for f in empty abc many_a pattern; do
    t_exec "$VMTOOL" sha256 "$D/$f"; got=$(cat "$D/out"); want=$(sha256sum < "$D/$f" | cut -c1-64)
    t_assert_eq "sha256.$f" "$got" "$want"
done
for n in 55 56 57 63 64 65 119 120 128; do
    head -c $n /dev/zero | tr '\0' 'x' > "$D/len$n"
    t_exec "$VMTOOL" sha256 "$D/len$n"; t_assert_eq "sha256.length$n" "$(cat "$D/out")" "$(sha256sum < "$D/len$n" | cut -c1-64)"
done
# --- CRC-32C: the published check values (RFC 3720 appendix B.4 and the standard "123456789" test)
printf '123456789' > "$D/c1"; head -c 32 /dev/zero > "$D/c2"; head -c 32 /dev/zero | tr '\0' '\377' > "$D/c3"
awk 'BEGIN { for (i = 0; i < 32; i++) printf "%c", i }' > "$D/c4"; awk 'BEGIN { for (i = 31; i >= 0; i--) printf "%c", i }' > "$D/c5"
for spec in "c1 e3069283" "c2 8a9136aa" "c3 62a8ab43" "c4 46dd794e" "c5 113fdb5c"; do
    set -- $spec; t_exec "$VMTOOL" crc32c "$D/$1"; t_assert_eq "crc32c.$1" "$(cat "$D/out")" "$2"
done
# --- writer versus assembler, section checksums versus independent computation
n=0
for src in "$HERE"/../machine/*.vasm "$HERE"/../verifier/accept/*.vasm; do
    name=$(basename "$src" .vasm)
    t_asm "$src" "$D/x.vmar" || { t_fail "$name.assemble"; continue; }
    n=$((n + 1))
    "$VMTOOL" canon "$D/x.vmar" "$D/y.vmar" 2>/dev/null; t_assert_cmp "canon.$name" "$D/x.vmar" "$D/y.vmar"
    "$VMTOOL" rehash "$D/x.vmar" "$D/z.vmar" 2>/dev/null; t_assert_cmp "rehash.$name" "$D/x.vmar" "$D/z.vmar"
    nsec=$(od -An -tu4 -j20 -N4 "$D/x.vmar" | tr -d ' ')
    i=0; bad=
    while [ "$i" -lt "$nsec" ]; do
        e=$((128 + 32 * i))
        off=$(od -An -tu8 -j$((e + 8)) -N8 "$D/x.vmar" | tr -d ' '); size=$(od -An -tu8 -j$((e + 16)) -N8 "$D/x.vmar" | tr -d ' ')
        stored=$(od -An -tx4 -j$((e + 24)) -N4 "$D/x.vmar" | tr -d ' ')
        dd if="$D/x.vmar" of="$D/sec" bs=1 skip="$off" count="$size" 2>/dev/null
        calc=$("$VMTOOL" crc32c "$D/sec")
        [ "$calc" = "$stored" ] || bad="$bad kind$(od -An -tu4 -j$e -N4 "$D/x.vmar" | tr -d ' ')"
        i=$((i + 1))
    done
    t_assert_eq "sectioncrc.$name" "$bad" ""
    # code_sha256 against sha256sum of the CODE section (the first table entry, kind 1)
    coff=$(od -An -tu8 -j136 -N8 "$D/x.vmar" | tr -d ' '); csz=$(od -An -tu8 -j144 -N8 "$D/x.vmar" | tr -d ' ')
    dd if="$D/x.vmar" of="$D/code" bs=1 skip="$coff" count="$csz" 2>/dev/null
    t_assert_eq "codesha.$name" "$(od -An -tx1 -j32 -N32 "$D/x.vmar" | tr -d ' \n')" "$(sha256sum < "$D/code" | cut -c1-64)"
    t_assert_eq "filesize.$name" "$(od -An -tu8 -j24 -N8 "$D/x.vmar" | tr -d ' ')" "$(wc -c < "$D/x.vmar" | tr -d ' ')"
done
# --- fixed header bytes: magic, header_size, isa revision
t_asm "$HERE/../machine/hello.vasm" "$D/h.vmar"
t_assert_eq magic "$(od -An -tx1 -N8 "$D/h.vmar" | tr -d ' \n')" 564d41520d0a1a00
t_assert_eq header_size "$(od -An -tu4 -j16 -N4 "$D/h.vmar" | tr -d ' ')" 128
t_assert_eq isa_rev "$(od -An -tu2 -j8 -N2 "$D/h.vmar" | tr -d ' ')" 1
echo "container: $n assembled containers cross-checked"
t_summary
