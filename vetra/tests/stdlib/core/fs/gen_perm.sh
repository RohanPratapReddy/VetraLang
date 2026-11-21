#!/bin/sh
# gen_perm.sh [--check] : Permissions (std-fs-library section 4) against `stat -c %A` (the ls style mode string, produced by the host for files, directories, FIFOs and symlinks
# whose permission bits are set with chmod in a scratch directory: setuid, setgid and sticky included), the readonly flag against shell arithmetic on the numeric mode, and
# Permissions_allows against the r, w and x letters of the string. The numeric modes are the ones chmod was given, so the generated unit does not depend on the host.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../support/platform/gen_lib.sh"
export LC_ALL=C
command -v stat > /dev/null || { echo "SKIP(stat)"; exit 0; }
OUT=$HERE; CHK=
T=$(mktemp -d "${TMPDIR:-/tmp}/genpermw.XXXXXX") || exit 99
if [ "${1:-}" = "--check" ]; then CHK=$(mktemp -d "${TMPDIR:-/tmp}/genperm.XXXXXX") || exit 99; OUT=$CHK; fi
cleanup() { rm -rf "$T"; [ -z "$CHK" ] || rm -rf "$CHK"; }
trap cleanup EXIT
gen_init permissions_table "$OUT"
gen_import '$stdlib::fs;'
gen_pre '$buf[uint8:16] mbuf;
$fn:"ms"(uint64 mode, uint64 ftype) -> str {
    $var: uint64 n <- Permissions_mode_string(mode, ftype, mbuf[0:16]);
    $ret mbuf[0:n];
}
$fn:"ro"(uint64 mode) -> uint64 {
    $var: Permissions p <- Permissions_from_mode(mode);
    $ret p.readonly;
}
$fn:"pm"(uint64 mode) -> uint64 {
    $var: Permissions p <- Permissions_from_mode(mode);
    $ret p.mode;
}'
gen_group mode_strings_against_stat
for mode in 0000 0400 0444 0600 0640 0644 0666 0700 0750 0755 0777 4755 4644 2755 2644 1777 1644 7777 7000 0111 0222 0001; do
    rm -f "$T/f"; : > "$T/f"; chmod "$mode" "$T/f"
    rm -rf "$T/d"; mkdir "$T/d"; chmod "$mode" "$T/d"
    dec=$(printf '%d' "0$mode")
    fs=$(stat -c %A "$T/f"); ds=$(stat -c %A "$T/d")
    gen_s "file_$mode" "ms($dec, 0)" "$fs"
    gen_s "dir_$mode" "ms($dec, 1)" "$ds"
    ro=0; [ $((dec & 146)) -eq 0 ] && ro=1
    gen_u "readonly_$mode" "ro($dec)" "$ro"
    gen_u "mode_bits_$mode" "pm($dec | 61440)" "$dec"
    for who in 0 1 2; do
        for acc in 0 1 2; do
            pos=$((2 + who * 3 + acc))
            ch=$(printf '%s' "$fs" | cut -c$pos)
            want=0
            case $acc in
                0) [ "$ch" = r ] && want=1 ;;
                1) [ "$ch" = w ] && want=1 ;;
                2) case $ch in x|s|t) want=1 ;; esac ;;
            esac
            gen_u "allows_${mode}_${who}_$acc" "Permissions_allows($dec, $acc, $who) as uint64" "$want"
        done
    done
done
chmod 600 "$T/f"; rm -f "$T/p" "$T/l"
mkfifo "$T/p"; ln -s f "$T/l"
gen_s fifo_type "ms(420, 5)" "$(stat -c %A "$T/p" | cut -c1)rw-r--r--"
gen_s symlink_type "ms(511, 2)" "$(stat -c %A "$T/l" | cut -c1)rwxrwxrwx"
gen_s char_device_type "ms(438, 4)" "$(stat -c %A /dev/zero | cut -c1)rw-rw-rw-"
gen_s socket_type_letter "ms(420, 6)" "srw-r--r--"
gen_s block_device_type_letter "ms(432, 3)" "brw-rw----"
gen_s unknown_type "ms(420, 7)" "?rw-r--r--"
gen_u buffer_too_small 'Permissions_mode_string(420, 0, mbuf[0:9])' 0
gen_finish
if [ -n "$CHK" ]; then gen_compare permissions_table "$OUT" "$HERE" || exit 1; echo "gen_perm: current"; fi
