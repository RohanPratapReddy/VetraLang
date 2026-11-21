# common.sh : shared settings of the dictionary harness (sourced, POSIX sh)
LLVM=${LLVM:-/usr/lib/llvm-21/bin}
CLANG=${CLANG:-clang}
HERE=$(cd "$(dirname "$0")" && pwd)
DICT=$(cd "$HERE/../../dictionary" 2>/dev/null && pwd || echo "$HERE/../../dictionary")
TARGETS=${TARGETS:-$DICT/targets.table}
[ -f "$HERE/target_path.sh" ] && . "$HERE/target_path.sh"
export LC_ALL=C

# new_work : private temporary directory (removed by clean_work, files only)
new_work() { WORK=$(mktemp -d "${TMPDIR:-/tmp}/vdkdict.XXXXXX"); }
clean_work() { [ -n "$WORK" ] && { find "$WORK" -type f -exec rm -f {} + 2>/dev/null; find "$WORK" -depth -type d -exec rmdir {} + 2>/dev/null; }; }

# target_field <target_id> <column number> : value from targets.table
target_field() { awk -F'|' -v t="$1" -v c="$2" '$1==t{print $c}' "$TARGETS"; }
# feature_value <features string> <key> : value of key=value in a ';' list
feature_value() { printf '%s\n' "$1" | tr ';' '\n' | awk -F= -v k="$2" '$1==k{sub(/^[^=]*=/,"");print;exit}'; }
# comment_chars <arch> : line comment introducer for the arch family
comment_chars() {
  case "$1" in
    aarch64|hexagon|nvptx|nvptx64) echo '//';;
    arm|arm32|thumb) echo '@';;
    avr|msp430|m68k|amdgcn) echo ';';;
    sparc|sparcv9) echo '!';;
    *) echo '#';;
  esac
}
