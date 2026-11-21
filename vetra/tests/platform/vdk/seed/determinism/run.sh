#!/bin/sh
# tests/platform/vdk/seed/determinism/run.sh : layer "determinism" = the output file is a pure function of the source text .
# 25 programs from ../end_to_end are compiled once as the reference; every scenario below must produce byte-identical output (cmp)
# and a file mode of exactly 0755. See docs/.vetra/tests/platform/vdk/seed/determinism/FORMAT.md for the scenario list.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
t_init determinism
. "$HERE/../end_to_end/common.sh"
D=$T_DIR
E=$HERE/../end_to_end
PROGS="hello fnv_stdin fib_rec factorial ackermann sieve_small sort_quick sort_bubble struct_list struct_fields_forty str_cmp mutual_rec expr_deep sys_errors mem_endian shift_arith cmp_unsigned sc_and_or ctl_nested_break_continue call_six_args trap_div_zero ops_floordiv misc_many_strings misc_locals_sixty misc_comments"
[ "${DETERMINISM_QUICK:-}" ] && PROGS="hello fib_rec struct_list misc_comments"
n_progs=0
for p in $PROGS; do n_progs=$((n_progs + 1)); done
[ -n "${DETERMINISM_QUICK:-}" ] || [ "$n_progs" -ge 25 ] || t_fail corpus "only $n_progs programs"

WORK=$D/work
mkdir -p "$WORK/abs dir with spaces" "$WORK/other" "$WORK/tmpA"

# same <name> <scenario> <file> : compare with the reference, check mode
same() {
    if ! cmp -s "$REF" "$3"; then t_fail "$1.$2" "output differs from the reference ($(cmp "$REF" "$3" 2>&1 | head -1 | sed 's/^cmp: //'))"; return 1; fi
    m=$(stat -c %a "$3" 2>/dev/null)
    if [ "$m" != 755 ]; then t_fail "$1.$2.mode" "file mode $m, want 755"; return 1; fi
    t_pass "$1.$2"; return 0
}
# run <scenario-name> <program> [env/prefix command words...] -- <primitive args...> is done by the caller; helper compiles to a named file
for p in $PROGS; do
    SRC=$E/$p.vtra
    [ -f "$SRC" ] || { t_fail "$p" "end_to_end source missing"; continue; }
    REF=$WORK/$p.ref
    rm -f "$REF"
    vt_compile "$SRC" "$REF"
    if [ "$C_RC" != 0 ]; then t_fail "$p.reference" "compile failed ($C_RC): $(head -c 150 "$D/cerr" | tr '\n' '|')"; continue; fi
    m=$(stat -c %a "$REF"); [ "$m" = 755 ] || t_fail "$p.reference.mode" "mode $m"
    vt_elf_ok "$REF" || t_fail "$p.reference.elf" "not an ELF"

    # 1. repeated runs (3x), second and third compile into the same path (O_TRUNC over an existing file)
    for i in 1 2 3; do
        O=$WORK/$p.rep$i; timeout 20 "$PRIMITIVE" "$SRC" -o "$O" >/dev/null 2>&1; same "$p" "repeat$i" "$O"
    done
    O=$WORK/$p.over; head -c 1048576 /dev/zero > "$O"; chmod 600 "$O"
    timeout 20 "$PRIMITIVE" "$SRC" -o "$O" >/dev/null 2>&1; same "$p" overwrite_existing_big_file "$O"
    # 2. empty environment
    O=$WORK/$p.envi; env -i timeout 20 "$PRIMITIVE" "$SRC" -o "$O" >/dev/null 2>&1; same "$p" env_i "$O"
    # 3. huge, hostile environment (moves the initial stack)
    O=$WORK/$p.bigenv; ( i=0; while [ $i -lt 300 ]; do eval "export VETRA_PAD_$i=$(printf '%0400d' $i)"; i=$((i+1)); done; LC_ALL=tr_TR.UTF-8 LANG=C TZ=Asia/Tokyo timeout 20 "$PRIMITIVE" "$SRC" -o "$O" >/dev/null 2>&1 ); same "$p" big_env "$O"
    # 4. different working directory (absolute paths)
    O=$WORK/$p.cwd; ( cd "$WORK/other" && timeout 20 "$PRIMITIVE" "$SRC" -o "$O" >/dev/null 2>&1 ); same "$p" other_cwd "$O"
    # 5. relative source and relative output
    cp "$SRC" "$WORK/other/rel_$p.vtra"
    ( cd "$WORK/other" && timeout 20 "$PRIMITIVE" "rel_$p.vtra" -o "rel_$p.out" >/dev/null 2>&1 ); same "$p" relative_paths "$WORK/other/rel_$p.out"
    ( cd "$WORK/other" && timeout 20 "$PRIMITIVE" "./rel_$p.vtra" -o "../other/./rel2_$p.out" >/dev/null 2>&1 ); same "$p" dotted_paths "$WORK/other/rel2_$p.out"
    # 6. a different source file name must not matter (no path or name in the image)
    cp "$SRC" "$WORK/other/completely_different_name.txt"
    O=$WORK/$p.name; timeout 20 "$PRIMITIVE" "$WORK/other/completely_different_name.txt" -o "$O" >/dev/null 2>&1; same "$p" source_name "$O"
    # 7. output path with spaces
    O="$WORK/abs dir with spaces/out file $p"; timeout 20 "$PRIMITIVE" "$SRC" -o "$O" >/dev/null 2>&1; same "$p" output_path_spaces "$O"
    # 8. umask 000 / 077 / 777 (mode must be 0755 regardless)
    for um in 000 077 777; do
        O=$WORK/$p.um$um; ( umask $um; timeout 20 "$PRIMITIVE" "$SRC" -o "$O" >/dev/null 2>&1 ); same "$p" "umask$um" "$O"
    done
    # 9. different TMPDIR (existing, missing, unwritable path)
    O=$WORK/$p.tmpa; TMPDIR=$WORK/tmpA timeout 20 "$PRIMITIVE" "$SRC" -o "$O" >/dev/null 2>&1; same "$p" tmpdir_other "$O"
    O=$WORK/$p.tmpb; TMPDIR=/nonexistent/tmp timeout 20 "$PRIMITIVE" "$SRC" -o "$O" >/dev/null 2>&1; same "$p" tmpdir_missing "$O"
    # 10. address-space layout randomisation off
    if setarch "$(uname -m)" -R true >/dev/null 2>&1; then
        O=$WORK/$p.noaslr; setarch "$(uname -m)" -R timeout 20 "$PRIMITIVE" "$SRC" -o "$O" >/dev/null 2>&1; same "$p" setarch_R "$O"
    else
        t_skip "$p.setarch_R" "setarch -R not permitted here"
    fi
    # 11. one CPU versus all CPUs
    if taskset -c 0 true >/dev/null 2>&1; then
        O=$WORK/$p.cpu0; taskset -c 0 timeout 20 "$PRIMITIVE" "$SRC" -o "$O" >/dev/null 2>&1; same "$p" taskset_cpu0 "$O"
    else
        t_skip "$p.taskset" "taskset not permitted"
    fi
    # 12. CRLF versus LF line endings
    case $p in misc_comments|trap_div_zero) : ;; esac
    if ! grep -q "$(printf '\r')" "$SRC"; then
        sed 's/$/\r/' "$SRC" > "$WORK/$p.crlf.vtra"
        O=$WORK/$p.crlf; timeout 20 "$PRIMITIVE" "$WORK/$p.crlf.vtra" -o "$O" >/dev/null 2>&1; same "$p" crlf_source "$O"
    fi
    # 13. extra leading comment lines and blank lines change line numbers, never the image
    { printf '# leading comment\n\n\n/? block\n comment ?/\n'; cat "$SRC"; } > "$WORK/$p.pre.vtra"
    O=$WORK/$p.pre; timeout 20 "$PRIMITIVE" "$WORK/$p.pre.vtra" -o "$O" >/dev/null 2>&1; same "$p" leading_comments "$O"
    # 14. --arena-mb scaling does not change the image
    for mb in 17 33 64; do
        O=$WORK/$p.mb$mb; timeout 20 "$PRIMITIVE" "$SRC" -o "$O" --arena-mb "$mb" >/dev/null 2>&1; same "$p" "arena_mb_$mb" "$O"
    done
    # 15. closed standard descriptors and a different stdin
    O=$WORK/$p.fds; timeout 20 "$PRIMITIVE" "$SRC" -o "$O" <&- >/dev/null 2>&1; same "$p" stdin_closed "$O"
    O=$WORK/$p.rnd; timeout 20 "$PRIMITIVE" "$SRC" -o "$O" </dev/urandom >/dev/null 2>&1; same "$p" stdin_urandom "$O"
    # 16. a copy of the source with a different mtime/permissions
    cp "$SRC" "$WORK/other/old_$p.vtra"; touch -d '2001-02-03 04:05:06' "$WORK/other/old_$p.vtra"; chmod 444 "$WORK/other/old_$p.vtra"
    O=$WORK/$p.old; timeout 20 "$PRIMITIVE" "$WORK/other/old_$p.vtra" -o "$O" >/dev/null 2>&1; same "$p" source_mtime_mode "$O"
    # 17. the program built from every variant behaves identically (spot check: the reference is what end_to_end runs)
    rm -f "$WORK/$p".* 2>/dev/null
done

# ---- scenarios that need all programs at once: two different programs must give two different images (the comparison is not vacuous)
if [ -z "${DETERMINISM_QUICK:-}" ]; then
    vt_compile "$E/hello.vtra" "$WORK/h1"; vt_compile "$E/fib_rec.vtra" "$WORK/h2"
    if cmp -s "$WORK/h1" "$WORK/h2"; then t_fail sanity.different_programs "hello and fib_rec produced identical images"; else t_pass sanity.different_programs; fi
fi
# ---- the failure path is deterministic too: no output file, same diagnostic under a different environment
printf '$fn:"main"() -> int64 { $ret 1 }\n' > "$WORK/bad.vtra"
( cd "$WORK" && timeout 20 "$PRIMITIVE" bad.vtra -o bad.out ) >/dev/null 2>"$D/e1"; r1=$?
( cd "$WORK/other" && env -i timeout 20 "$PRIMITIVE" ../bad.vtra -o ../bad2.out ) >/dev/null 2>"$D/e2"; r2=$?
if [ "$r1" = 1 ] && [ "$r2" = 1 ] && [ ! -e "$WORK/bad.out" ] && [ ! -e "$WORK/bad2.out" ]; then t_pass failure.exit_and_no_output; else t_fail failure.exit_and_no_output "exit $r1/$r2 or output file created"; fi
if [ "$(sed 's/ (.*//' "$D/e1")" = "$(sed 's/ (.*//' "$D/e2")" ] && [ -s "$D/e1" ]; then t_pass failure.same_message; else t_fail failure.same_message "'$(cat "$D/e1")' vs '$(cat "$D/e2")'"; fi
t_summary
