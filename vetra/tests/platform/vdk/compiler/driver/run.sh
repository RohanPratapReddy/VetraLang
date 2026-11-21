#!/bin/sh
# tests/platform/vdk/compiler/driver/run.sh : the command line and the pipeline of the finished bootstrap compiler. Format: docs/.vetra/tests/platform/vdk/compiler/driver/FORMAT.md.
# Usage: sh run.sh      Environment: CANDIDATE (a ready compiler; default: the committed unit built by the primitive compiler),
#   PRIMITIVE (reference, release), PRIMITIVE_DEBUG (reference with the dump options; dump checks are skipped without it), QUICK=1 (fewer dump
#   programs), TMPDIR. POSIX sh + coreutils + awk only. One line FAIL driver/<name>: <detail> per failure and a last line with the counts.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../seed" && pwd)
ROOT=$(cd "$HERE/../../../../.." && pwd)
: "${PRIMITIVE_SELFTEST:=unused}"
export PRIMITIVE_SELFTEST
. "$PRIM/lib.sh"
t_init driver
REF=$PRIMITIVE
DBG=${PRIMITIVE_DEBUG:-unused}
[ -x "$REF" ] || { echo "FAIL driver: no executable reference compiler: $REF"; exit 99; }

if [ -z "${CANDIDATE:-}" ]; then
    "$REF" "$ROOT/platform/vdk/compiler/unit/compiler.vtra" -o "$T_DIR/candidate" --arena-mb 64 > "$T_DIR/build.out" 2>&1 \
        || { t_fail build "the primitive compiler rejected the committed unit: $(head -c 300 "$T_DIR/build.out")"; t_summary; exit 1; }
    CANDIDATE=$T_DIR/candidate
fi
[ -x "$CANDIDATE" ] || { echo "FAIL driver: no executable candidate: $CANDIDATE"; exit 99; }

W=$T_DIR/w
mkdir -p "$W"
cd "$W" || exit 99
printf '$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 42; }\n' > ok.vtra
printf '$fn:"main"(int64 argc, ptr argv) -> int64 { $ret zz; }\n' > bad.vtra
printf '$fn:"main"(int64 argc, ptr argv) -> int64\n{\n    $ret argc\n}\n' > eol.vtra

# same <name> <compiler-independent args...> : both compilers run with the same arguments in $W; exit status, stdout, stderr and the
# existence of the output file `o` must agree exactly (the usage text, the argument errors and the host errors are identical text)
same() {
    sn=$1; shift
    rm -f o; env -i "$REF" "$@" > r.out 2> r.err </dev/null; r1=$?; r2=-; [ -f o ] && r2=made
    rm -f o; env -i "$CANDIDATE" "$@" > c.out 2> c.err </dev/null; c1=$?; c2=-; [ -f o ] && c2=made
    if [ "$r1 $r2" != "$c1 $c2" ]; then t_fail "$sn" "reference '$r1 $r2', candidate '$c1 $c2' ($(head -c 150 c.err | tr '\n' '|'))"; return; fi
    if ! cmp -s r.out c.out; then t_fail "$sn" "stdout differs"; return; fi
    if ! cmp -s r.err c.err; then t_fail "$sn" "stderr differs: reference '$(head -c 150 r.err | tr '\n' '|')', candidate '$(head -c 150 c.err | tr '\n' '|')'"; return; fi
    if [ "$r2" = made ]; then
        env -i "$REF" "$@" > /dev/null 2>&1 </dev/null; cp o ref.bin; env -i "$CANDIDATE" "$@" > /dev/null 2>&1 </dev/null
        cmp -s ref.bin o || { t_fail "$sn" "output differs"; return; }
    fi
    t_pass "$sn"
}

# ---- command line: usage and argument errors, one case each
same usage.no_arguments
same usage.source_only ok.vtra
same usage.dash_o_missing_output ok.vtra -o
same usage.wrong_second_argument ok.vtra -x o
same usage.dash_o_not_second ok.vtra --arena-mb 20 -o o
same usage.unknown_option ok.vtra -o o --bogus
same usage.arena_missing_value ok.vtra -o o --arena-mb
same usage.arena_below_range ok.vtra -o o --arena-mb 16
same usage.arena_above_range ok.vtra -o o --arena-mb 65
same usage.arena_not_a_number ok.vtra -o o --arena-mb 2x
same usage.arena_empty ok.vtra -o o --arena-mb ""
same usage.arena_negative ok.vtra -o o --arena-mb -20
same usage.arena_plus_sign ok.vtra -o o --arena-mb +20
same usage.arena_leading_zeros ok.vtra -o o --arena-mb 0020
same usage.arena_huge ok.vtra -o o --arena-mb 99999999999999999999
same usage.too_many_positional ok.vtra -o o extra
same usage.option_value_looks_like_option ok.vtra -o o --arena-mb --eol-semicolons
same usage.dash_o_twice ok.vtra -o o -o p
same usage.option_case_matters ok.vtra -o o --ARENA-MB 20
same usage.empty_option ok.vtra -o o ""
same options.arena_17 ok.vtra -o o --arena-mb 17
same options.arena_64 ok.vtra -o o --arena-mb 64
same options.arena_last_wins ok.vtra -o o --arena-mb 17 --arena-mb 30
same options.eol_semicolons eol.vtra -o o --eol-semicolons
same options.eol_semicolons_repeated eol.vtra -o o --eol-semicolons --eol-semicolons
same options.eol_rejected_without_flag eol.vtra -o o
same options.accepts_ok ok.vtra -o o
same host.source_missing nonexistent.vtra -o o
same host.source_is_directory . -o o
same host.output_unwritable ok.vtra -o /nonexistent_directory/o
same host.output_is_directory ok.vtra -o .
same host.empty_source_name "" -o o
printf '' > empty.vtra
same source.empty empty.vtra -o o
printf '\0' > nul.vtra
same source.nul_byte nul.vtra -o o
same diagnostics.rejected_program bad.vtra -o o

# ---- check-only run: no output file, same acceptance
rm -f o; "$CANDIDATE" ok.vtra -o o --no-emit > /dev/null 2>&1; rc=$?
if [ "$rc" = 0 ] && [ ! -f o ]; then t_pass no_emit.accepted_program_writes_nothing; else t_fail no_emit.accepted_program_writes_nothing "exit $rc, file $([ -f o ] && echo exists || echo absent)"; fi
rm -f o; "$CANDIDATE" bad.vtra -o o --no-emit > /dev/null 2> c.err; rc=$?
env -i "$REF" bad.vtra -o o > /dev/null 2> r.err
if [ "$rc" = 1 ] && [ ! -f o ] && cmp -s r.err c.err; then t_pass no_emit.rejected_program_same_diagnostic; else t_fail no_emit.rejected_program_same_diagnostic "exit $rc"; fi
rm -f o; "$CANDIDATE" ok.vtra -o o --no-emit --dump-code > c.out 2> /dev/null
if [ -s c.out ] && [ ! -f o ]; then t_pass no_emit.dump_code_still_prints; else t_fail no_emit.dump_code_still_prints; fi

# ---- the output is written only after a fully successful compile, and replaces a pre-existing file only then
printf 'precious' > keep.bin
"$CANDIDATE" bad.vtra -o keep.bin > /dev/null 2>&1; rc=$?
if [ "$rc" = 1 ] && [ "$(cat keep.bin)" = precious ]; then t_pass output.untouched_after_diagnostic; else t_fail output.untouched_after_diagnostic "exit $rc, content '$(head -c 20 keep.bin)'"; fi
printf 'precious' > keep.bin
"$CANDIDATE" nonexistent.vtra -o keep.bin > /dev/null 2>&1
if [ "$(cat keep.bin)" = precious ]; then t_pass output.untouched_after_host_error; else t_fail output.untouched_after_host_error; fi
printf 'precious' > keep.bin
"$CANDIDATE" ok.vtra -o keep.bin > /dev/null 2>&1; rc=$?
env -i "$REF" ok.vtra -o ref_ok.bin > /dev/null 2>&1
if [ "$rc" = 0 ] && cmp -s keep.bin ref_ok.bin; then t_pass output.replaced_after_success; else t_fail output.replaced_after_success "exit $rc"; fi

# ---- output mode: 0755 reduced by the umask (waiver W1), the file is executable and runs
for um in 022 002 000 077; do
    rm -f m.bin
    ( umask $um; "$CANDIDATE" ok.vtra -o m.bin > /dev/null 2>&1 )
    want=$(printf '%o' $((0755 & ~0$um)))
    t_assert_mode "mode.umask_$um" m.bin "$want"
done
rm -f m.bin; "$CANDIDATE" ok.vtra -o m.bin; ./m.bin; rc=$?
[ "$rc" = 42 ] && t_pass mode.output_runs || t_fail mode.output_runs "exit $rc"
"$CANDIDATE" ok.vtra -o /dev/null > /dev/null 2>&1; rc=$?
[ "$rc" = 0 ] && t_pass output.dev_null_accepted || t_fail output.dev_null_accepted "exit $rc"

# ---- source size cap with the truthful arena hint
head -c 5000000 /dev/zero | tr '\0' ' ' > big.vtra
printf '$fn:"main"(int64 argc, ptr argv) -> int64 { $ret 1; }\n' >> big.vtra
cap_ok=0
for mb in 17 64; do
    "$CANDIDATE" big.vtra -o o --arena-mb $mb > /dev/null 2> c.err; rc=$?
    if [ "$rc" = 0 ]; then cap_ok=$((cap_ok + 1)); continue; fi
    hint=$(sed -n 's/.*--arena-mb \([0-9][0-9]*\) would suffice.*/\1/p' c.err)
    if [ -n "$hint" ] && "$CANDIDATE" big.vtra -o o --arena-mb "$hint" > /dev/null 2>&1 && ! "$CANDIDATE" big.vtra -o o --arena-mb "$((hint - 1))" > /dev/null 2>&1; then cap_ok=$((cap_ok + 1)); fi
done
[ "$cap_ok" = 2 ] && t_pass source.arena_hint_is_exact || t_fail source.arena_hint_is_exact "hint wrong or the file was rejected without a hint"
head -c 60000000 /dev/zero | tr '\0' ' ' > huge.vtra
"$CANDIDATE" huge.vtra -o o --arena-mb 64 > /dev/null 2> c.err; rc=$?
if [ "$rc" = 1 ] && grep -q 'source is 60000000 bytes; --arena-mb 64 is the maximum and is not enough' c.err; then t_pass source.too_big_for_any_arena; else t_fail source.too_big_for_any_arena "exit $rc: $(head -c 150 c.err)"; fi
rm -f big.vtra huge.vtra

# ---- dump options against the primitive compiler's debug build (token dump and code dump of the corpus)
if [ -x "$DBG" ]; then
    files=$(cd "$PRIM" && for l in codegen lex end_to_end parse diag selfhost; do for f in $l/*.vtra; do echo "$f"; done; done)
    n=0; bad=0
    for f in $files; do
        n=$((n + 1))
        if [ -n "${QUICK:-}" ] && [ $((n % 8)) != 1 ]; then continue; fi
        d=$PRIM/$(dirname "$f"); b=$(basename "$f"); flags=
        [ -f "$d/${b%.vtra}.flags" ] && flags=$(cat "$d/${b%.vtra}.flags")
        for opt in --dump-tokens --dump-code; do
            # shellcheck disable=SC2086
            ( cd "$d" && "$DBG" "$b" -o "$W/dr.bin" $opt $flags > "$W/dr.out" 2> "$W/dr.err" </dev/null; echo $? >> "$W/dr.out" )
            # shellcheck disable=SC2086
            ( cd "$d" && "$CANDIDATE" "$b" -o "$W/dc.bin" $opt $flags > "$W/dc.out" 2> "$W/dc.err" </dev/null; echo $? >> "$W/dc.out" )
            if ! cmp -s "$W/dr.out" "$W/dc.out" || { [ "$(sed -n '$p' "$W/dr.out")" != 2 ] && ! cmp -s "$W/dr.err" "$W/dc.err" && ! grep -q 'ERR_BOOT_002' "$W/dr.err"; }; then
                bad=$((bad + 1)); t_fail "dump.$opt.$f" "output differs from the primitive debug build"
            fi
        done
    done
    [ "$bad" = 0 ] && t_pass "dump.all_match.$n"
else
    t_skip dump "no primitive debug build (PRIMITIVE_DEBUG)"
fi

t_summary
