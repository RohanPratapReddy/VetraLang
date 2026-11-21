#!/bin/sh
# tests/platform/vdk/seed/diag/run.sh : layer "diag" = exact diagnostics . See docs/.vetra/tests/platform/vdk/seed/diag/FORMAT.md.
# For every row "<name> <TAG> <line>" of diag.tbl: compile <name>.vtra (cwd = this directory, so the reported source name is
# "<name>.vtra"), require exit status 1, no output file, exactly one stderr line of the form
#   [ERR_BOOT_nnn] <message> (<name>.vtra:<line>)
# with the table's tag and line (strict), and the message text equal to golden/<name>.msg when that file exists.
# Goldens are generated once after review with regen_golden.sh; until then the message check is reported as one SKIP line.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
t_init diag
D=$T_DIR
missing=0
checked=0
while read -r name tag line; do
    [ -n "$name" ] || continue
    checked=$((checked + 1))
    rm -f "$D/out.bin"
    ( cd "$HERE" && timeout 10 "$PRIMITIVE" "$name.vtra" -o "$D/out.bin" ) >"$D/out" 2>"$D/err" </dev/null
    rc=$?
    if [ "$rc" != 1 ]; then t_fail "$name" "exit status $rc, want 1 (stderr: $(head -c 150 "$D/err" | tr '\n' '|'))"; continue; fi
    if [ -e "$D/out.bin" ]; then t_fail "$name" "output file was created despite the error"; continue; fi
    nl=$(wc -l < "$D/err" | tr -d ' ')
    if [ "$nl" != 1 ]; then t_fail "$name" "stderr has $nl lines, want exactly 1: $(head -c 200 "$D/err" | tr '\n' '|')"; continue; fi
    parsed=$(sed -n 's/^\[\(ERR_BOOT_[0-9][0-9][0-9]\)\] \(.*\) (\([^()]*\):\([0-9][0-9]*\))$/\1|\3|\4|\2/p' "$D/err")
    if [ -z "$parsed" ]; then t_fail "$name" "stderr is not '[ERR_BOOT_nnn] <message> (<file>:<line>)': $(head -c 200 "$D/err")"; continue; fi
    gtag=${parsed%%|*}; rest=${parsed#*|}
    gfile=${rest%%|*}; rest=${rest#*|}
    gline=${rest%%|*}; gmsg=${rest#*|}
    if [ "$gtag" != "$tag" ]; then t_fail "$name" "tag $gtag, want $tag ($gmsg)"; continue; fi
    if [ "$gfile" != "$name.vtra" ]; then t_fail "$name" "source name '$gfile', want '$name.vtra'"; continue; fi
    case $line in
        '*') ;;
        *-*) lo=${line%-*}; hi=${line#*-}
             if [ "$gline" -lt "$lo" ] || [ "$gline" -gt "$hi" ]; then t_fail "$name" "line $gline, want $line ($gmsg)"; continue; fi ;;
        *)   if [ "$gline" != "$line" ]; then t_fail "$name" "line $gline, want $line ($gmsg)"; continue; fi ;;
    esac
    if [ -f "$HERE/golden/$name.msg" ]; then
        want=$(cat "$HERE/golden/$name.msg")
        if [ "$gmsg" != "$want" ]; then t_fail "$name.message" "message '$gmsg', golden '$want'"; continue; fi
    else
        missing=$((missing + 1))
    fi
    # determinism: the same diagnostic a second time, and under an empty environment
    ( cd "$HERE" && env -i timeout 10 "$PRIMITIVE" "$name.vtra" -o "$D/out.bin" ) >/dev/null 2>"$D/err2" </dev/null
    if ! cmp -s "$D/err" "$D/err2"; then t_fail "$name.determinism" "stderr differs between runs"; continue; fi
    t_pass "$name"
done < "$HERE/diag.tbl"
[ "$checked" -ge 100 ] || t_fail table.size "only $checked rows in diag.tbl"
if [ "$missing" -gt 0 ]; then t_skip messages "$missing message goldens not generated yet (review, then sh regen_golden.sh)"; fi

# ---- usage errors: exit 2, usage text on stderr, nothing created
U=$D/usage
mkdir -p "$U"
cp "$HERE/ok_min.vtra" "$U/ok.vtra"
usage_case() { # usage_case <name> <args...>
    _n=$1; shift
    rm -f "$U/o"
    ( cd "$U" && timeout 10 "$PRIMITIVE" "$@" ) >"$D/out" 2>"$D/err" </dev/null
    T_RC=$?
    if [ "$T_RC" != 2 ]; then t_fail "usage.$_n" "exit status $T_RC, want 2 (stderr: $(head -c 100 "$D/err" | tr '\n' '|'))"; return 0; fi
    if ! grep -q '^usage: ' "$D/err"; then t_fail "usage.$_n" "no 'usage: ' line on stderr"; return 0; fi
    if [ -e "$U/o" ]; then t_fail "usage.$_n" "output file created"; return 0; fi
    t_pass "usage.$_n"
}
usage_case noargs
usage_case src_only ok.vtra
usage_case missing_outname ok.vtra -o
usage_case no_dash_o ok.vtra o
usage_case wrong_flag ok.vtra -x o
usage_case unknown_option ok.vtra -o o --nonsense
usage_case extra_positional ok.vtra -o o stray
usage_case arena_low ok.vtra -o o --arena-mb 16
usage_case arena_high ok.vtra -o o --arena-mb 65
usage_case arena_text ok.vtra -o o --arena-mb many
usage_case arena_missing ok.vtra -o o --arena-mb
usage_case flag_first -o o ok.vtra
usage_case two_sources ok.vtra ok.vtra -o o

# ---- host/I-O failures: ERR_BOOT_006 (exit 1)
io_case() { # io_case <name> <regex-for-message> <args...>
    _n=$1; _re=$2; shift 2
    ( cd "$U" && timeout 10 "$PRIMITIVE" "$@" ) >"$D/out" 2>"$D/err" </dev/null
    T_RC=$?
    if [ "$T_RC" != 1 ]; then t_fail "io.$_n" "exit status $T_RC, want 1 (stderr: $(head -c 100 "$D/err" | tr '\n' '|'))"; return 0; fi
    if ! grep -Eq "^\[ERR_BOOT_006\] $_re" "$D/err"; then t_fail "io.$_n" "stderr is not ERR_BOOT_006 /$_re/: $(head -c 200 "$D/err" | tr '\n' '|')"; return 0; fi
    t_pass "io.$_n"
}
mkdir -p "$U/adir"
io_case missing_source 'cannot open source file' nonexistent.vtra -o o
io_case source_is_directory 'cannot read source file' adir -o o
io_case output_dir_missing 'cannot' ok.vtra -o no/such/dir/o
io_case output_is_directory 'cannot' ok.vtra -o adir
[ ! -e "$U/o" ] && t_pass io.no_output_on_failure || t_fail io.no_output_on_failure "o exists"
t_summary
