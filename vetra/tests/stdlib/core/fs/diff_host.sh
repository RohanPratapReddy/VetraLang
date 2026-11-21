#!/bin/sh
# diff_host.sh : differential layer of the fs suite against host tools (POSIX sh, gawk -M, od, cmp, stat, find, ls, printf). Compares:
#   fs_stat_decode with `stat -c` on a regular file, a directory, a FIFO, a symlink (lstat) and /dev/zero: the 144 byte image is packed by gawk from the stat fields;
#   fs_parse_dirents64 with the listing of a real directory (names and types from find -printf, packed as linux_dirent64 records);
#   the file operations of diff_files.vtra with cmp, stat and od (modes, sizes, contents, the temporary file name pattern).
# Prints one "ok <name>" or "FAIL <name>" line per check and "diff_host: n checks, m failures". SKIP(tool) when a tool is missing.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
for t in gawk od cmp stat find mkfifo gzip bzip2 xz zstd iconv; do command -v $t > /dev/null || { echo "SKIP($t)"; exit 0; }; done
gawk -M 'BEGIN { exit (2 ^ 70 == 1180591620717411303424 ? 0 : 1) }' 2> /dev/null || { echo "SKIP(gawk -M)"; exit 0; }
T=$(mktemp -d "${TMPDIR:-/tmp}/fsdiff.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
fail=0; total=0
check() { total=$((total + 1)); if [ "$2" = ok ]; then echo "ok $1"; else echo "FAIL $1"; fail=$((fail + 1)); fi; }
for u in diff_stat_decode diff_dirents diff_files diff_native diff_input; do
    sh "$HERE/../../support/runtime/build_unit.sh" "$HERE/$u.vtra" "$T/$u" > "$T/build.out" 2>&1 || { echo "FAIL build $u"; cat "$T/build.out"; exit 1; }
done
mkdir "$T/run" && cd "$T/run" || exit 99

# ---- struct stat -------------------------------------------------------------------------------------------------------------------------------
# pack: little endian image of the fields of `stat -c '%d %i %h %f %u %g %t %T %s %o %b %.9X %.9Y %.9Z'`
pack() {
    gawk -M -v line="$1" 'function le(v, n,    i, b, out) { out = ""; for (i = 0; i < n; i++) { b = v % 256; out = out sprintf("%c", b); v = (v - b) / 256 } return out }
        function hex(s,    i, v, d) { v = 0; for (i = 1; i <= length(s); i++) { d = index("0123456789abcdef", substr(s, i, 1)) - 1; v = v * 16 + d } return v }
        function sec(s) { split(s, p, "."); return p[1] + 0 }
        function nsec(s) { split(s, p, "."); return p[2] + 0 }
        BEGIN { split(line, f, " "); ORS = ""
            printf "%s%s%s", le(f[1] + 0, 8), le(f[2] + 0, 8), le(f[3] + 0, 8)
            printf "%s%s%s%s", le(hex(f[4]), 4), le(f[5] + 0, 4), le(f[6] + 0, 4), le(0, 4)
            printf "%s%s%s%s", le(hex(f[7]) * 256 + hex(f[8]), 8), le(f[9] + 0, 8), le(f[10] + 0, 8), le(f[11] + 0, 8)
            printf "%s%s%s%s%s%s", le(sec(f[12]), 8), le(nsec(f[12]), 8), le(sec(f[13]), 8), le(nsec(f[13]), 8), le(sec(f[14]), 8), le(nsec(f[14]), 8)
            printf "%s", le(0, 24) }' > "$2"
}
expect_line() {
    gawk -M -v line="$1" 'function hex(s,    i, v, d) { v = 0; for (i = 1; i <= length(s); i++) { d = index("0123456789abcdef", substr(s, i, 1)) - 1; v = v * 16 + d } return v }
        function ns(s,    p) { split(s, p, "."); return p[1] * 1000000000 + p[2] }
        BEGIN { split(line, f, " "); m = hex(f[4]); fmt = m - (m % 4096)
            t = 7; if (fmt == 32768) t = 0; else if (fmt == 16384) t = 1; else if (fmt == 40960) t = 2; else if (fmt == 24576) t = 3; else if (fmt == 8192) t = 4; else if (fmt == 4096) t = 5; else if (fmt == 49152) t = 6
            printf "%d %d %d %d %d %d %d %d %d %d %d %d %d\n", t, m, f[5], f[6], f[9], f[2], f[1], f[3], f[11], f[10], ns(f[12]), ns(f[13]), ns(f[14]) }'
}
printf 'hello decode\n' > samp.txt; chmod 640 samp.txt; touch -d '2020-02-03 04:05:06.789' samp.txt
mkdir sampdir; chmod 755 sampdir; mkfifo sampfifo; ln -s samp.txt samplink
for s in samp.txt sampdir sampfifo samplink /dev/zero; do
    line=$(stat -c '%d %i %h %f %u %g %t %T %s %o %b %.9X %.9Y %.9Z' "$s")
    pack "$line" img.bin
    [ "$(wc -c < img.bin | tr -d ' ')" = 144 ] || { check "pack_$s" fail; continue; }
    "$T/diff_stat_decode" < img.bin > got.txt
    expect_line "$line" > want.txt
    cmp -s got.txt want.txt && check "stat_decode_$s" ok || { check "stat_decode_$s" fail; cat got.txt want.txt; }
done
printf '%s' "short" | "$T/diff_stat_decode" > got.txt; [ "$(cat got.txt)" = "-22" ] && check stat_decode_short_buffer ok || check stat_decode_short_buffer fail

# ---- getdents64 --------------------------------------------------------------------------------------------------------------------------------
mkdir ld; ( cd ld && : > plain; : > "with space"; : > ".hidden"; mkdir subdir; mkfifo pipe0; ln -s plain link0; : > a_much_longer_file_name_to_force_padding_0123456789 )
find ld -mindepth 1 -maxdepth 1 -printf '%y|%f\n' > ents.txt
gawk -M -F'|' 'function le(v, n,    i, b, out) { out = ""; for (i = 0; i < n; i++) { b = v % 256; out = out sprintf("%c", b); v = (v - b) / 256 } return out }
    BEGIN { ORS = ""; ino = 1000
        # ".", ".." first as the kernel lists them
        names[1] = "."; types[1] = 4; names[2] = ".."; types[2] = 4; n = 2
    }
    { n++; names[n] = $2; t = $1; types[n] = (t == "f") ? 8 : (t == "d") ? 4 : (t == "l") ? 10 : (t == "p") ? 1 : (t == "s") ? 12 : (t == "c") ? 2 : (t == "b") ? 6 : 0 }
    END { for (i = 1; i <= n; i++) {
            len = 19 + length(names[i]) + 1; rec = int((len + 7) / 8) * 8
            printf "%s%s%s%s%s", le(ino + i, 8), le(i * 4096, 8), le(rec, 2), le(types[i], 1), names[i]
            printf "%s", le(0, rec - 19 - length(names[i]))
        } }' ents.txt > dents.bin
"$T/diff_dirents" < dents.bin > got_d.txt
gawk -F'|' '{ t = $1; k = (t == "f") ? 0 : (t == "d") ? 1 : (t == "l") ? 2 : (t == "p") ? 5 : (t == "s") ? 6 : (t == "c") ? 4 : (t == "b") ? 3 : 7; print k " " $2 }' ents.txt > want_d.txt
cmp -s got_d.txt want_d.txt && check dirents64_listing ok || { check dirents64_listing fail; cat got_d.txt want_d.txt; }
printf '123' | "$T/diff_dirents" > got_e.txt; [ "$(cat got_e.txt)" = "-22" ] && check dirents64_truncated_record ok || check dirents64_truncated_record fail
: | "$T/diff_dirents" > got_f.txt; [ ! -s got_f.txt ] && check dirents64_empty ok || check dirents64_empty fail

# ---- file operations ---------------------------------------------------------------------------------------------------------------------------
mkdir ops && cd ops || exit 99
"$T/diff_files" > out.txt
head -n 49 out.txt | grep -v '^\./vt-' > got_o.txt
cat > want_o.txt <<'XX'
write_bytes 10
write_string 8
append_once 5
append_twice 4
copy 0
copied 10
copy_no_overwrite -17
write_other 3
copy_overwrite 0
copied_after_overwrite 3
create_new_existing -17
open_bad_mode -22
open_two_bases -22
open_missing -2
open_dir_for_write -21
options_create_new_existing -17
options_nothing -22
options_truncate_without_write -22
options_append_create 0
write_5000 5000
read_too_big -27
read_n_when_too_big 64
read_all 0
read_all_n 5000
read_exact_fit 0
read_string_invalid -22
read_string_valid 0
read_string_valid_n 17
meta_file 0
meta_file_kind 0
meta_dir 0
meta_dir_kind 1
meta_missing -2
meta_not_a_dir_component -20
exists_file 1
exists_missing 0
is_file 1
is_dir_of_file 0
is_dir 1
mkstemp 0
mkstemp_length 17
mkstemp_second 0
XX
cmp -s got_o.txt want_o.txt && check ops_output ok || { check ops_output fail; diff got_o.txt want_o.txt; }
printf 'abc' > ref_w1; cmp -s w1.bin ref_w1 && check write_bytes_file ok || check write_bytes_file fail
cmp -s c1.bin ref_w1 && check copy_file_overwritten ok || check copy_file_overwritten fail
printf 'text \303\251\nmore\nend\n' > ref_w2; cmp -s w2.txt ref_w2 && check append_file ok || check append_file fail
printf 'x' > ref_a1; cmp -s a1.bin ref_a1 && check options_append_create_file ok || check options_append_create_file fail
gawk 'BEGIN { ORS = ""; for (i = 0; i < 5000; i++) printf "%c", (i * 3) % 128 }' > ref_big; cmp -s big.bin ref_big && check big_file ok || check big_file fail
[ "$(stat -c '%s' big.bin)" = 5000 ] && check big_size ok || check big_size fail
count=$(ls vt-*.tmp 2> /dev/null | wc -l | tr -d ' ')
[ "$count" = 2 ] && check mkstemp_two_distinct_files ok || check mkstemp_two_distinct_files fail
modes=$(stat -c '%a' vt-*.tmp | sort -u | tr '\n' ' ')
[ "$modes" = "600 " ] && check mkstemp_mode_0600 ok || check mkstemp_mode_0600 fail
grep '^\./vt-' out.txt | grep -Eq '^\./vt-[a-z2-7]{8}\.tmp$' && check mkstemp_name_pattern ok || check mkstemp_name_pattern fail

# ---- native backend against stat, find, df, realpath --------------------------------------------------------------------------------------------
# stat -c %.9X rounds through a double: the full nanoseconds come from the %x text (YYYY-MM-DD HH:MM:SS.NNNNNNNNN +ZZZZ)
fullstat() {
    base=$(stat $1 -c '%d %i %h %f %u %g %t %T %s %o %b' "$2")
    for c in x y z; do
        s=$(stat $1 -c "%$(echo $c | tr a-z A-Z)" "$2"); f=$(stat $1 -c "%$c" "$2" | sed 's/.*\.\([0-9]*\) .*/\1/')
        base="$base $s.$f"
    done
    echo "$base"
}
cd "$T/run" || exit 99
"$T/diff_native" > nat.txt
for s in samp.txt sampdir sampfifo samplink /dev/zero; do
    line=$(fullstat -L "$s")
    { printf 'stat %s: ' "$s"; expect_line "$line"; } > want_n.txt
    grep "^stat $s: " nat.txt | cmp -s - want_n.txt && check "native_stat_$s" ok || { check "native_stat_$s" fail; grep "^stat $s: " nat.txt; cat want_n.txt; }
done
line=$(fullstat "" samplink)
{ printf 'lstat samplink: '; expect_line "$line"; } > want_n.txt
grep '^lstat samplink: ' nat.txt | cmp -s - want_n.txt && check native_lstat_symlink ok || check native_lstat_symlink fail
[ "$(grep '^stat missing_entry: ' nat.txt)" = 'stat missing_entry: -2' ] && check native_stat_missing ok || check native_stat_missing fail
gawk -F'|' '{ t = $1; k = (t == "f") ? 0 : (t == "d") ? 1 : (t == "l") ? 2 : (t == "p") ? 5 : (t == "s") ? 6 : (t == "c") ? 4 : (t == "b") ? 3 : 7; print "list ld: " k " " $2 }' ents.txt | LC_ALL=C sort -k4 > want_l.txt
grep '^list ld: ' nat.txt > got_l.txt
cmp -s got_l.txt want_l.txt && check native_readdir_vs_find ok || { check native_readdir_vs_find fail; diff got_l.txt want_l.txt; }
dfs=$(df -B1 --output=size,avail . | tail -n 1)
echo "$(grep '^space \.: ' nat.txt | sed 's/^space \.: //') $dfs" | gawk -M '{ d = $2 - $4; if (d < 0) d = -d; exit !($1 == $3 && d < $1 / 20) }' && check native_space_vs_df ok || check native_space_vs_df fail
[ "$(grep '^real samplink: ' nat.txt)" = "real samplink: $(realpath samplink)" ] && check native_realpath ok || check native_realpath fail
# a big directory: more entries than one getdents64 chunk
mkdir bigdir && ( cd bigdir && gawk 'BEGIN { for (i = 0; i < 1500; i++) printf "file_with_a_rather_long_name_to_fill_the_chunks_%05d\n", i }' | while read -r f; do : > "$f"; done )
"$T/diff_native" > nat2.txt
[ "$(grep '^count bigdir: ' nat2.txt)" = "count bigdir: $(ls -A bigdir | wc -l | tr -d ' ')" ] && check native_readdir_many_chunks ok || { check native_readdir_many_chunks fail; grep '^count' nat2.txt; }

# ---- fileinput against awk and the decompressors ----------------------------------------------------------------------------------------------
mkdir fin && cd fin || exit 99
printf 'alpha\nbeta\r\ngamma\rdelta' > f1.txt; printf 'one\ntwo\n' > f2.txt; : > f3.txt
printf 'zip me\nline two\nlast' | gzip -c > c1.txt.gz
printf 'bz me\nline two\n' | bzip2 -c > c2.txt.bz2
printf "zst me\nline two\n" | zstd -q -c > c4.txt.zst
printf 'xz me\nline two\n' | xz -c > c3.txt.xz
printf 'f1.txt f3.txt f2.txt\nplain\n' > names
"$T/diff_input" > got_i.txt
printf '%s\n' "1 1 f1.txt: alpha" "2 2 f1.txt: beta" "3 3 f1.txt: gamma" "4 4 f1.txt: delta" "5 1 f2.txt: one" "6 2 f2.txt: two" > want_i.txt
cmp -s got_i.txt want_i.txt && check fileinput_files_vs_awk ok || { check fileinput_files_vs_awk fail; diff got_i.txt want_i.txt; }
for pair in "c1.txt.gz:gzip -dc" "c2.txt.bz2:bzip2 -dc" "c3.txt.xz:xz -dc" "c4.txt.zst:zstd -dc"; do
    f=${pair%%:*}; tool=${pair#*:}
    printf '%s\ncompressed\n' "$f" > names
    "$T/diff_input" > got_c.txt
    $tool "$f" | gawk -v f="$f" '{ printf "%d %d %s: %s\n", NR, NR, f, $0 }' > want_c.txt
    cmp -s got_c.txt want_c.txt && check "fileinput_compressed_$f" ok || { check "fileinput_compressed_$f" fail; diff got_c.txt want_c.txt; }
done
printf 'caf\351\nna\357ve\n' > l1.txt
printf 'l1.txt\nlatin-1\n' > names
"$T/diff_input" > got_e.txt
iconv -f latin1 -t utf8 l1.txt | gawk '{ printf "%d %d l1.txt: %s\n", NR, NR, $0 }' > want_e.txt
cmp -s got_e.txt want_e.txt && check fileinput_encoded_vs_iconv ok || { check fileinput_encoded_vs_iconv fail; diff got_e.txt want_e.txt; }
printf -- '- f2.txt\nplain\n' > names
printf 'in1\nin2' | "$T/diff_input" > got_s.txt
printf '1 1 -: in1\n2 2 -: in2\n3 1 f2.txt: one\n4 2 f2.txt: two\n' > want_s.txt
cmp -s got_s.txt want_s.txt && check fileinput_stdin_then_file ok || { check fileinput_stdin_then_file fail; diff got_s.txt want_s.txt; }
printf '\nplain\n' > names
printf 'only\nstdin\n' | "$T/diff_input" > got_t.txt
printf '1 1 -: only\n2 2 -: stdin\n' > want_t.txt
cmp -s got_t.txt want_t.txt && check fileinput_empty_list_is_stdin ok || { check fileinput_empty_list_is_stdin fail; diff got_t.txt want_t.txt; }
cd ..
echo "diff_host: $total checks, $fail failures"
[ "$fail" -eq 0 ]
