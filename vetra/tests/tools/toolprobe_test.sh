#!/bin/sh
# toolprobe_test.sh : toolprobe.sh with a controlled PATH holding fake tools.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
t_init toolprobe
B=$T_DIR/bin; mkdir -p "$B"
for t in sha256sum awk od; do printf '#!/bin/sh\nexit 0\n' > "$B/$t"; chmod +x "$B/$t"; done
ln -s "$(command -v sort)" "$B/sort"
SH=$(command -v sh)
t_exec env PATH="$B" "$SH" "$TOOLS/toolprobe.sh"
t_assert_rc listing 0
t_assert_out_re present_sha '^sha256sum present$'
t_assert_out_re absent_jq '^jq absent$'
t_assert_eq tool_count "$(wc -l < "$T_DIR/out" | tr -d ' ')" 18
sort -c "$T_DIR/out" 2> /dev/null && t_pass sorted || t_fail sorted "output not sorted"
t_exec env PATH="$B" "$SH" "$TOOLS/toolprobe.sh" need sha256sum awk
t_assert_rc need_present 0
t_exec env PATH="$B" "$SH" "$TOOLS/toolprobe.sh" need sha256sum jq sqlite3
t_assert_rc need_absent_status 3
printf 'SKIP(jq)\nSKIP(sqlite3)\n' > "$T_DIR/skip.want"
t_assert_out_file need_absent_lines "$T_DIR/skip.want"
t_summary
