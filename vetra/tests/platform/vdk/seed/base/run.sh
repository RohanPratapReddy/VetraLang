#!/bin/sh
# tests/platform/vdk/seed/base/run.sh : layer "base" = modules 01..06 and 15 (start, sys, errors, arena, strings, hash, out file).
# Everything here works at every build stage: the success paths use the DEBUG-only test flags
#   --dump-source-len : print the source byte count, exit 0 (read_source + arena only)
#   --write-source    : copy the source bytes to the -o file through prim_out_file (open 0x241/0600, write, fchmod 0755, close), exit 0
# so prim_out_file / prim_read_source are tested without any later pipeline stage. Once the full pipeline exists, the same
# properties are re-checked end to end by the end_to_end layer (output mode under umask 000/077/777 via a real compile).
# Failure injection (EINTR, EIO, ENOMEM ...) uses `strace -e inject=` and is skipped when ptrace/inject is unavailable.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
t_init base
D=$T_DIR
R=$PRIMITIVE
B=$PRIMITIVE_DEBUG
S=$PRIMITIVE_SELFTEST

# ---------------------------------------------------------------- fixtures
printf 'hello\n' > "$D/hello.src"
: > "$D/empty.src"
# 256-byte file with every byte value (NUL, CR, LF, 0xFF included), built with printf octal escapes
: > "$D/allbytes.src"
i=0
while [ $i -lt 256 ]; do
    printf "$(printf '\\%03o' $i)" >> "$D/allbytes.src"
    i=$((i + 1))
done
head -c 3000000 /dev/urandom > "$D/rand3m.src"
head -c 4194304 /dev/zero | tr '\0' 'a' > "$D/exact4m.src"
head -c 4194305 /dev/zero | tr '\0' 'a' > "$D/over4m.src"
head -c 7897088 /dev/zero | tr '\0' 'b' > "$D/exact32.src"
head -c 7897089 /dev/zero | tr '\0' 'b' > "$D/over32.src"
head -c 15794176 /dev/zero | tr '\0' 'c' > "$D/exact64.src"
head -c 15794177 /dev/zero | tr '\0' 'c' > "$D/over64.src"
mkdir "$D/adir"

# ---------------------------------------------------------------- 1. in-binary selftest
t_exec "$S"
t_assert_rc selftest.rc 0
t_assert_out_re selftest.zero_failures '^SELFTEST 0+ failures$'
if grep -q '^FAIL ' "$D/out"; then t_fail selftest.no_fail_lines "$(grep '^FAIL ' "$D/out" | head -3 | tr '\n' '|')"; else t_pass selftest.no_fail_lines; fi
n=$(grep -c '^PASS ' "$D/out")
if [ "$n" -ge 100 ]; then t_pass selftest.pass_count; else t_fail selftest.pass_count "only $n PASS lines"; fi
t_exec "$S" garbage args
t_assert_out_re selftest.ignores_args '^SELFTEST 0+ failures$'

# ---------------------------------------------------------------- 2. usage errors (exit 2), release and debug
for bin in "$R" "$B"; do
    case $bin in "$R") v=rel ;; *) v=dbg ;; esac
    t_exec "$bin";                                             t_assert_rc "usage.$v.noargs" 2
    t_assert_err_re "usage.$v.noargs.text" '^usage: '
    t_exec "$bin" "$D/hello.src";                              t_assert_rc "usage.$v.src_only" 2
    t_exec "$bin" "$D/hello.src" -o;                           t_assert_rc "usage.$v.no_outname" 2
    t_exec "$bin" "$D/hello.src" "$D/o" -o;                    t_assert_rc "usage.$v.o_wrong_pos" 2
    t_exec "$bin" -o "$D/o" "$D/hello.src";                    t_assert_rc "usage.$v.o_first" 2
    t_exec "$bin" "$D/hello.src" -O "$D/o";                    t_assert_rc "usage.$v.o_capital" 2
    t_exec "$bin" "$D/hello.src" -oo "$D/o";                   t_assert_rc "usage.$v.o_longer" 2
    t_exec "$bin" "$D/hello.src" --output "$D/o";              t_assert_rc "usage.$v.o_long_form" 2
    t_exec "$bin" "$D/hello.src" -o "$D/o" --bogus;            t_assert_rc "usage.$v.unknown_option" 2
    t_exec "$bin" "$D/hello.src" -o "$D/o" extra;              t_assert_rc "usage.$v.stray_positional" 2
    t_exec "$bin" "$D/hello.src" -o "$D/o" --eol-semicolon;    t_assert_rc "usage.$v.option_prefix" 2
    t_exec "$bin" "$D/hello.src" -o "$D/o" --arena-mb;         t_assert_rc "usage.$v.arena_missing" 2
    t_exec "$bin" "$D/hello.src" -o "$D/o" --arena-mb 16;      t_assert_rc "usage.$v.arena_16" 2
    t_exec "$bin" "$D/hello.src" -o "$D/o" --arena-mb 0;       t_assert_rc "usage.$v.arena_0" 2
    t_exec "$bin" "$D/hello.src" -o "$D/o" --arena-mb 65;      t_assert_rc "usage.$v.arena_65" 2
    t_exec "$bin" "$D/hello.src" -o "$D/o" --arena-mb 1000;    t_assert_rc "usage.$v.arena_1000" 2
    t_exec "$bin" "$D/hello.src" -o "$D/o" --arena-mb abc;     t_assert_rc "usage.$v.arena_alpha" 2
    t_exec "$bin" "$D/hello.src" -o "$D/o" --arena-mb 17x;     t_assert_rc "usage.$v.arena_trailing" 2
    t_exec "$bin" "$D/hello.src" -o "$D/o" --arena-mb -20;     t_assert_rc "usage.$v.arena_negative" 2
    t_exec "$bin" "$D/hello.src" -o "$D/o" --arena-mb "";      t_assert_rc "usage.$v.arena_empty" 2
    t_exec "$bin" "$D/hello.src" -o "$D/o" --arena-mb 99999999999999999999999; t_assert_rc "usage.$v.arena_overflow" 2
    t_exec "$bin" "$D/hello.src" -o "$D/o" --arena-mb 17 --arena-mb 99; t_assert_rc "usage.$v.arena_last_wins_bad" 2
    [ ! -e "$D/o" ] && t_pass "usage.$v.no_output_created" || t_fail "usage.$v.no_output_created" "file $D/o exists"
done
# usage errors happen before the source is touched: a missing source with a bad option is still exit 2
t_exec "$R" "$D/nonexistent.src" -o "$D/o" --bogus;            t_assert_rc usage.checked_before_open 2
# release builds reject the debug-only options
for opt in --dump-source-len --write-source --dump-tokens --dump-symbols --dump-code; do
    t_exec "$R" "$D/hello.src" -o "$D/o" $opt;                 t_assert_rc "usage.rel.rejects$opt" 2
done
# accepted option forms (success path observed through the debug flag)
for mb in 17 18 32 33 64; do
    t_exec "$B" "$D/hello.src" -o "$D/o" --arena-mb $mb --dump-source-len
    t_assert_rc "args.arena_$mb" 0
done
t_exec "$B" "$D/hello.src" -o "$D/o" --dump-source-len --eol-semicolons --arena-mb 20 --dump-source-len
t_assert_rc args.options_any_order 0
t_exec "$B" "$D/hello.src" -o "$D/o" --arena-mb 40 --arena-mb 17 --dump-source-len
t_assert_rc args.arena_last_wins_good 0
t_exec "$B" "$D/hello.src" -o "$D/o" --arena-mb 017 --dump-source-len
t_assert_rc args.arena_leading_zero 0
t_exec "$R" "$D/hello.src" -o "$D/o" --eol-semicolons --arena-mb 17
if [ "$T_RC" = 0 ] || [ "$T_RC" = 1 ]; then t_pass args.rel.eol_semicolons_accepted; else t_fail args.rel.eol_semicolons_accepted "rc $T_RC"; fi

# ---------------------------------------------------------------- 3. source file errors (exit 1, ERR_BOOT_006)
for bin in "$R" "$B"; do
    case $bin in "$R") v=rel ;; *) v=dbg ;; esac
    t_exec "$bin" "$D/nonexistent.src" -o "$D/o"
    t_assert_rc "src.$v.missing.rc" 1
    t_assert_err_re "src.$v.missing.diag" '^\[ERR_BOOT_006\] cannot open source file: errno 2 \(.*nonexistent\.src:0\)$'
    [ ! -e "$D/o" ] && t_pass "src.$v.missing.no_output" || t_fail "src.$v.missing.no_output" "output created"
    t_exec "$bin" "$D/adir" -o "$D/o"
    t_assert_rc "src.$v.directory.rc" 1
    t_assert_err_re "src.$v.directory.diag" '^\[ERR_BOOT_006\] cannot read source file: errno 21 \('
    t_exec "$bin" "" -o "$D/o"
    t_assert_rc "src.$v.empty_name.rc" 1
    t_assert_err_re "src.$v.empty_name.diag" '^\[ERR_BOOT_006\] cannot open source file: errno 2 \(:0\)$'
done
t_exec_in "$D" "$R" nonexistent.src -o o
t_assert_err_re src.diag_uses_argv_text '\(nonexistent\.src:0\)$'
if [ "$(id -u)" != 0 ]; then
    cp "$D/hello.src" "$D/noperm.src"; chmod 000 "$D/noperm.src"
    t_exec "$R" "$D/noperm.src" -o "$D/o"
    t_assert_rc src.unreadable.rc 1
    t_assert_err_re src.unreadable.diag '^\[ERR_BOOT_006\] cannot open source file: errno 13 \('
else
    t_skip src.unreadable "running as root (permission bits are not enforced)"
fi
# the message is exactly one line, deterministic across runs and environments
t_exec "$R" "$D/nonexistent.src" -o "$D/o"; cp "$D/err" "$D/err1"
env -i "$R" "$D/nonexistent.src" -o "$D/o" 2>"$D/err2" >/dev/null </dev/null
t_assert_cmp diag.same_under_env_i "$D/err1" "$D/err2"
t_assert_eq diag.one_line "$(wc -l < "$D/err1" | tr -d ' ')" 1

# ---------------------------------------------------------------- 4. source reading: sizes, exact bytes
dump_len() { t_exec "$B" "$1" -o "$D/o" --dump-source-len $2 $3; }
dump_len "$D/empty.src";  t_assert_rc src.empty.rc 0; t_assert_eq src.empty.len "$(cat "$D/out")" 0
dump_len "$D/hello.src";  t_assert_eq src.hello.len "$(cat "$D/out")" 6
dump_len "$D/allbytes.src"; t_assert_eq src.allbytes.len "$(cat "$D/out")" 256
dump_len "$D/rand3m.src"; t_assert_eq src.rand3m.len "$(cat "$D/out")" 3000000
dump_len "$D/exact4m.src"; t_assert_rc src.exact4m.rc 0; t_assert_eq src.exact4m.len "$(cat "$D/out")" 4194304
rm -f "$D/o"
for f in empty hello allbytes rand3m exact4m; do
    t_exec "$B" "$D/$f.src" -o "$D/copy.bin" --write-source
    t_assert_rc "src.copy.$f.rc" 0
    t_assert_cmp "src.copy.$f.bytes" "$D/$f.src" "$D/copy.bin"
done
# larger than the 4 MiB source region: ERR_BOOT_002 with the --arena-mb hint (exact hint: smallest --arena-mb whose source region holds the whole file; 18 for 4 MiB + 1)
for bin in "$R" "$B"; do
    case $bin in "$R") v=rel ;; *) v=dbg ;; esac
    t_exec "$bin" "$D/over4m.src" -o "$D/o"
    t_assert_rc "region.$v.over4m.rc" 1
    t_assert_err_re "region.$v.over4m.diag" '^\[ERR_BOOT_002\] source buffer full; --arena-mb 18 would suffice \('
    t_exec "$bin" "$D/over4m.src" -o "$D/o" --arena-mb 17
    t_assert_rc "region.$v.over4m_explicit17.rc" 1
done
t_exec "$B" "$D/over4m.src" -o "$D/o" --dump-source-len --arena-mb 32
t_assert_rc region.over4m_ok_with_32 0
t_assert_eq region.over4m_ok_with_32.len "$(cat "$D/out")" 4194305
t_exec "$B" "$D/over4m.src" -o "$D/o" --dump-source-len --arena-mb 18
t_assert_rc region.over4m_ok_with_18 0
t_exec "$B" "$D/over4m.src" -o "$D/copy.bin" --write-source --arena-mb 32
t_assert_cmp region.over4m_bytes_with_32 "$D/over4m.src" "$D/copy.bin"
# exact region boundaries at 32 MiB (7897088) and 64 MiB (15794176)
t_exec "$B" "$D/exact32.src" -o "$D/o" --dump-source-len --arena-mb 32
t_assert_rc region.exact32.rc 0
t_assert_eq region.exact32.len "$(cat "$D/out")" 7897088
t_exec "$B" "$D/over32.src" -o "$D/o" --dump-source-len --arena-mb 32
t_assert_rc region.over32.rc 1
t_assert_err_re region.over32.diag '^\[ERR_BOOT_002\] source buffer full; --arena-mb 33 would suffice \('
t_exec "$B" "$D/exact64.src" -o "$D/o" --dump-source-len --arena-mb 64
t_assert_rc region.exact64.rc 0
t_assert_eq region.exact64.len "$(cat "$D/out")" 15794176
t_exec "$B" "$D/over64.src" -o "$D/o" --dump-source-len --arena-mb 64
t_assert_rc region.over64.rc 1
t_assert_err_re region.over64.diag '^\[ERR_BOOT_002\] source is 15794177 bytes; --arena-mb 64 is the maximum and is not enough \('
rm -f "$D/over64.src" "$D/exact64.src" "$D/over32.src" "$D/exact32.src"


# ---------------------------------------------------------------- 4b. exact --arena-mb hints (D3): the number printed always suffices, and one less does not
src_region() { awk -v m="$1" 'BEGIN { s = int(4194304 * m / 17); printf "%d", int((s + 4095) / 4096) * 4096 }'; }
for sz in 4194305 5000000 6000000 7897089 9000000 12000000 15000000 15794177; do
    head -c $sz /dev/zero | tr '\0' 'h' > "$D/h.src"
    t_exec "$B" "$D/h.src" -o "$D/o" --dump-source-len
    k=$(sed -n 's/^\[ERR_BOOT_002\] source buffer full; --arena-mb \([0-9]*\) would suffice.*/\1/p' "$D/err")
    if [ -n "$k" ]; then
        t_exec "$B" "$D/h.src" -o "$D/o" --dump-source-len --arena-mb "$k"
        t_assert_rc "hint.src.$sz.hint_suffices" 0
        if [ "$(src_region "$k")" -ge $sz ] && [ "$(src_region $((k - 1)))" -lt $sz ]; then t_pass "hint.src.$sz.minimal"; else t_fail "hint.src.$sz.minimal" "k=$k not minimal"; fi
    else
        t_assert_err_re "hint.src.$sz.max_not_enough" "^\[ERR_BOOT_002\] source is $sz bytes; --arena-mb 64 is the maximum and is not enough \\("
    fi
done
# a huge source (larger than the 8 MiB scratch/code region): total size is still measured exactly
head -c 40000000 /dev/zero | tr '\0' 'h' > "$D/h.src"
t_exec "$B" "$D/h.src" -o "$D/o" --dump-source-len
t_assert_err_re hint.src.40M.exact_size '^\[ERR_BOOT_002\] source is 40000000 bytes; --arena-mb 64 is the maximum and is not enough \('
t_exec "$R" "$D/h.src" -o "$D/o" --arena-mb 40
t_assert_err_re hint.src.40M.from_arena40 '^\[ERR_BOOT_002\] source is 40000000 bytes;'
head -c 20000000 /dev/zero | tr '\0' 'h' > "$D/h.src"
t_exec "$B" "$D/h.src" -o "$D/o" --dump-source-len --arena-mb 40
t_assert_err_re hint.src.20M.arena40 '^\[ERR_BOOT_002\] source is 20000000 bytes; --arena-mb 64 is the maximum and is not enough \('
head -c 9000000 /dev/zero | tr '\0' 'h' > "$D/h.src"
t_exec "$B" "$D/h.src" -o "$D/o" --dump-source-len --arena-mb 20
t_assert_err_re hint.src.9M.arena20 '^\[ERR_BOOT_002\] source buffer full; --arena-mb 37 would suffice \('
rm -f "$D/h.src"
if mkfifo "$D/fifo2" 2>/dev/null; then
    ( head -c 4194304 /dev/zero | tr '\0' z; sleep 0.2; head -c 100 /dev/zero | tr '\0' q; sleep 0.2; head -c 50 /dev/zero | tr '\0' q ) > "$D/fifo2" &
    t_exec "$B" "$D/fifo2" -o "$D/o" --dump-source-len
    wait
    t_assert_err_re hint.src.fifo_drain '^\[ERR_BOOT_002\] source buffer full; --arena-mb 18 would suffice \('
fi
if t_have_strace && t_have_inject; then
    head -c 4194305 /dev/zero | tr '\0' 'h' > "$D/h.src"
    strace -qq -o "$D/strace.log" -e inject=read:error=EINTR:when=1..6 "$B" "$D/h.src" -o "$D/o" --dump-source-len >"$D/out" 2>"$D/err" </dev/null
    T_RC=$?
    t_assert_rc hint.src.drain_eintr.rc 1
    t_assert_err_re hint.src.drain_eintr.diag '^\[ERR_BOOT_002\] source buffer full; --arena-mb 18 would suffice \('
    strace -qq -o "$D/strace.log" -e inject=read:error=EIO:when=3 "$B" "$D/h.src" -o "$D/o" --dump-source-len >"$D/out" 2>"$D/err" </dev/null
    T_RC=$?
    t_assert_rc hint.src.drain_eio.rc 1
    t_assert_err_re hint.src.drain_eio.diag '^\[ERR_BOOT_006\] cannot read source file: errno 5 \('
    rm -f "$D/h.src"
fi

# ---------------------------------------------------------------- 4c. diagnostic hygiene (D6): control characters -> '?', long names truncated with "..."
nm=$(printf 'bad\nname\033[31m\177x\001')
t_exec "$B" "$D/$nm" -o "$D/o"
t_assert_rc diag.ctrl.rc 1
t_assert_eq diag.ctrl.one_line "$(wc -l < "$D/err" | tr -d ' ')" 1
if grep -q 'bad?name?\[31m?x?:0)$' "$D/err"; then t_pass diag.ctrl.replaced; else t_fail diag.ctrl.replaced "$(cat -v "$D/err")"; fi
if LC_ALL=C grep -q '[^ -~]' "$D/err"; then t_fail diag.ctrl.no_raw_control "$(cat -v "$D/err")"; else t_pass diag.ctrl.no_raw_control; fi
long=$(awk 'BEGIN { for (i = 0; i < 700; i++) printf "n" }')
t_exec "$B" "$long" -o "$D/o"
t_assert_rc diag.longname.rc 1
if grep -q '^\[ERR_BOOT_006\] cannot open source file: errno 36 (n\{400\}\.\.\.:0)$' "$D/err"; then t_pass diag.longname.truncated_with_marker; else t_fail diag.longname.truncated_with_marker "$(head -c 300 "$D/err")"; fi
short=$(awk 'BEGIN { for (i = 0; i < 400; i++) printf "m" }')
t_exec "$B" "$short" -o "$D/o"
if grep -q '(m\{400\}:0)$' "$D/err"; then t_pass diag.name400.not_truncated; else t_fail diag.name400.not_truncated "$(head -c 200 "$D/err")"; fi

# ---------------------------------------------------------------- 5. short reads (FIFO delivering the source in pieces)
if mkfifo "$D/fifo" 2>/dev/null; then
    ( printf 'part-one,'; sleep 0.3; printf 'part-two,'; sleep 0.3; printf 'part-three\n' ) > "$D/fifo" &
    t_exec "$B" "$D/fifo" -o "$D/copy.bin" --write-source
    wait
    printf 'part-one,part-two,part-three\n' > "$D/fifo.want"
    t_assert_rc fifo.pieces.rc 0
    t_assert_cmp fifo.pieces.bytes "$D/fifo.want" "$D/copy.bin"
    ( head -c 300000 /dev/zero | tr '\0' x; sleep 0.2; head -c 300000 /dev/zero | tr '\0' y ) > "$D/fifo" &
    t_exec "$B" "$D/fifo" -o "$D/copy.bin" --write-source
    wait
    t_assert_eq fifo.large.size "$(wc -c < "$D/copy.bin" | tr -d ' ')" 600000
    ( head -c 4194304 /dev/zero | tr '\0' z; sleep 0.2 ) > "$D/fifo" &
    t_exec "$B" "$D/fifo" -o "$D/o" --dump-source-len
    wait
    t_assert_eq fifo.exact_cap_then_eof.len "$(cat "$D/out")" 4194304
    ( head -c 4194304 /dev/zero | tr '\0' z; sleep 0.3; printf 'q' ) > "$D/fifo" &
    t_exec "$B" "$D/fifo" -o "$D/o" --dump-source-len
    wait
    t_assert_rc fifo.late_overflow_byte.rc 1
    t_assert_err_re fifo.late_overflow_byte.diag '^\[ERR_BOOT_002\] source buffer full'
    # stdin-style device input
    t_exec "$B" /dev/null -o "$D/o" --dump-source-len
    t_assert_eq devnull.len "$(cat "$D/out")" 0
else
    t_skip fifo.* "mkfifo unavailable"
fi

# ---------------------------------------------------------------- 6. EINTR and host-failure paths via strace fault injection
if t_have_strace && t_have_inject; then
    inj() { # inj <spec> <cmd...>
        _spec=$1; shift
        strace -qq -o "$D/strace.log" -e "inject=$_spec" "$@" >"$D/out" 2>"$D/err" </dev/null
        T_RC=$?
    }
    # EINTR: the first three calls of each syscall are interrupted; the retry loops must absorb them
    inj read:error=EINTR:when=1..3 "$B" "$D/rand3m.src" -o "$D/copy.bin" --write-source
    t_assert_rc eintr.read.rc 0
    t_assert_cmp eintr.read.bytes "$D/rand3m.src" "$D/copy.bin"
    n=$(grep -c 'EINTR.*INJECTED' "$D/strace.log")
    t_assert_eq eintr.read.injected_3 "$n" 3
    inj openat:error=EINTR:when=1..2 "$B" "$D/hello.src" -o "$D/copy.bin" --write-source
    t_assert_rc eintr.openat.rc 0
    t_assert_cmp eintr.openat.bytes "$D/hello.src" "$D/copy.bin"
    n=$(grep -c 'EINTR.*INJECTED' "$D/strace.log")
    t_assert_eq eintr.openat.injected_2 "$n" 2
    inj write:error=EINTR:when=1..3 "$B" "$D/rand3m.src" -o "$D/copy.bin" --write-source
    t_assert_rc eintr.write.rc 0
    t_assert_cmp eintr.write.bytes "$D/rand3m.src" "$D/copy.bin"
    inj write:error=EINTR:when=1..3 "$B" "$D/nonexistent.src" -o "$D/o"
    t_assert_rc eintr.write_stderr_diag.rc 1
    t_assert_err_re eintr.write_stderr_diag.diag '^\[ERR_BOOT_006\] cannot open source file: errno 2 \('
    # host failures are ERR_BOOT_006 with the errno in the message
    inj read:error=EIO:when=1 "$B" "$D/hello.src" -o "$D/o" --dump-source-len
    t_assert_rc hostfail.read_eio.rc 1
    t_assert_err_re hostfail.read_eio.diag '^\[ERR_BOOT_006\] cannot read source file: errno 5 \('
    inj openat:error=EACCES:when=1 "$B" "$D/hello.src" -o "$D/o" --dump-source-len
    t_assert_rc hostfail.open_eacces.rc 1
    t_assert_err_re hostfail.open_eacces.diag '^\[ERR_BOOT_006\] cannot open source file: errno 13 \('
    inj openat:error=EACCES:when=2 "$B" "$D/hello.src" -o "$D/o" --write-source
    t_assert_rc hostfail.out_open.rc 1
    t_assert_err_re hostfail.out_open.diag '^\[ERR_BOOT_006\] cannot create output file: errno 13 \('
    inj write:error=ENOSPC:when=1 "$B" "$D/hello.src" -o "$D/o" --write-source
    t_assert_rc hostfail.out_write.rc 1
    t_assert_err_re hostfail.out_write.diag '^\[ERR_BOOT_006\] cannot write output file: errno 28 \('
    inj fchmod:error=EPERM "$B" "$D/hello.src" -o "$D/o" --write-source
    t_assert_rc hostfail.out_chmod.rc 1
    t_assert_err_re hostfail.out_chmod.diag '^\[ERR_BOOT_006\] cannot chmod output file: errno 1 \('
    inj close:error=EIO:when=2 "$B" "$D/hello.src" -o "$D/o" --write-source
    t_assert_rc hostfail.out_close.rc 1
    t_assert_err_re hostfail.out_close.diag '^\[ERR_BOOT_006\] cannot close output file: errno 5 \('
    inj mmap:error=EACCES "$B" "$D/hello.src" -o "$D/o" --dump-source-len
    t_assert_rc hostfail.mmap_eacces.rc 1
    t_assert_err_re hostfail.mmap_eacces.diag '^\[ERR_BOOT_006\] cannot map arena: errno 13 \('
    inj mmap:error=ENOMEM "$R" "$D/hello.src" -o "$D/o"
    t_assert_rc hostfail.mmap_enomem.rc 1
    t_assert_err_re hostfail.mmap_enomem.diag '^\[ERR_BOOT_002\] cannot map arena: errno 12 \('
    # a write that returns 0 (no progress) must not spin: reported as EIO (5)
    inj write:retval=0:when=1 "$B" "$D/hello.src" -o "$D/o" --write-source
    t_assert_rc hostfail.write_zero.rc 1
    t_assert_err_re hostfail.write_zero.diag '^\[ERR_BOOT_006\] cannot write output file: errno 5 \('
else
    t_skip eintr.* "strace fault injection unavailable (needs ptrace and strace >= 4.22)"
fi
# address-space limit: arena cannot be mapped -> ERR_BOOT_002 (host out of memory), exit 1
( ulimit -v 12000 2>/dev/null && "$R" "$D/hello.src" -o "$D/o" ) >"$D/out" 2>"$D/err" </dev/null; T_RC=$?
if grep -q 'ERR_BOOT_002' "$D/err"; then
    t_assert_rc limit.ulimit_v.rc 1
    t_assert_err_re limit.ulimit_v.diag '^\[ERR_BOOT_002\] cannot map arena: errno 12 \('
else
    t_skip limit.ulimit_v "ulimit -v not enforced here"
fi

# ---------------------------------------------------------------- 7. syscall audit of the release binary 
if t_have_strace; then
    allowed=" execve mmap openat read write close fstat fchmod exit_group "
    audit() { # audit <label> <expect_mmap_count> <cmd...>
        _label=$1; _mm=$2; shift 2
        strace -f -qq -o "$D/audit.log" "$@" >/dev/null 2>&1 </dev/null
        sed -e 's/^[0-9][0-9]* *//' "$D/audit.log" | grep -v '^+++\|^---' | sed -e 's/(.*//' > "$D/audit.names"
        bad=""
        for sc in $(sort -u "$D/audit.names"); do
            case $allowed in *" $sc "*) ;; *) bad="$bad $sc" ;; esac
        done
        if [ -z "$bad" ]; then t_pass "audit.$_label.allowed_only"; else t_fail "audit.$_label.allowed_only" "forbidden syscalls:$bad"; fi
        n=$(grep -c '^mmap$' "$D/audit.names")
        t_assert_eq "audit.$_label.mmap_count" "$n" "$_mm"
        n=$(grep -c '^execve$' "$D/audit.names")
        t_assert_eq "audit.$_label.execve_once" "$n" 1
        if [ "$(tail -1 "$D/audit.names")" = exit_group ]; then t_pass "audit.$_label.ends_in_exit_group"; else t_fail "audit.$_label.ends_in_exit_group" "last: $(tail -1 "$D/audit.names")"; fi
    }
    audit usage 0 "$R"
    audit bad_option 0 "$R" "$D/hello.src" -o "$D/o" --bogus
    audit missing_source 1 "$R" "$D/nonexistent.src" -o "$D/o"
    audit hello 1 "$R" "$D/hello.src" -o "$D/audit.out"
    audit empty 1 "$R" "$D/empty.src" -o "$D/audit.out"
    audit over4m 1 "$R" "$D/over4m.src" -o "$D/audit.out"
    audit arena64 1 "$R" "$D/hello.src" -o "$D/audit.out" --arena-mb 64
    audit eol_flag 1 "$R" "$D/hello.src" -o "$D/audit.out" --eol-semicolons
    # the debug binary may add mprotect only; the base layer issues none
    strace -f -qq -o "$D/audit.log" "$B" "$D/hello.src" -o "$D/audit.out" --write-source >/dev/null 2>&1 </dev/null
    if grep -q '^[0-9 ]*fchmod(' "$D/audit.log"; then t_pass audit.write_path_uses_fchmod; else t_fail audit.write_path_uses_fchmod "no fchmod in the write path"; fi
    if grep -q 'openat(AT_FDCWD, ".*audit.out", O_WRONLY|O_CREAT|O_TRUNC, 0600)' "$D/audit.log"; then t_pass audit.out_open_flags_0x241_0600; else t_fail audit.out_open_flags_0x241_0600 "open flags differ: $(grep audit.out "$D/audit.log")"; fi
    if grep -q 'fchmod(3, 0755)' "$D/audit.log"; then t_pass audit.fchmod_0755; else t_fail audit.fchmod_0755 "$(grep fchmod "$D/audit.log")"; fi
    if grep -q 'mmap(NULL, 17825792, PROT_READ|PROT_WRITE, MAP_PRIVATE|MAP_ANONYMOUS, -1, 0)' "$D/audit.log"; then t_pass audit.mmap_17mib_rw_private_anon; else t_fail audit.mmap_17mib_rw_private_anon "$(grep mmap "$D/audit.log")"; fi
    if grep -q 'PROT_EXEC' "$D/audit.log"; then t_fail audit.never_prot_exec "PROT_EXEC requested"; else t_pass audit.never_prot_exec; fi
else
    t_skip audit.* "strace unavailable"
fi

# ---------------------------------------------------------------- 8. the binaries are static (no dynamic linker involved)
for pair in "rel:$R" "dbg:$B" "st:$S"; do
    v=${pair%%:*}; bin=${pair#*:}
    readelf -lW "$bin" > "$D/ph.txt" 2>&1
    if grep -q 'INTERP' "$D/ph.txt"; then t_fail "static.$v.no_interp" "PT_INTERP present"; else t_pass "static.$v.no_interp"; fi
    if grep -q 'DYNAMIC' "$D/ph.txt"; then t_fail "static.$v.no_dynamic" "PT_DYNAMIC present"; else t_pass "static.$v.no_dynamic"; fi
    if readelf -hW "$bin" | grep -q 'Type:.*EXEC'; then t_pass "static.$v.et_exec"; else t_fail "static.$v.et_exec" "$(readelf -hW "$bin" | grep Type)"; fi
    if grep -E '(LOAD|GNU_STACK) .* RWE ' "$D/ph.txt" >/dev/null; then t_fail "static.$v.no_wx_segment" "writable+executable segment"; else t_pass "static.$v.no_wx_segment"; fi
    if grep 'GNU_STACK' "$D/ph.txt" | grep -q 'RWE'; then t_fail "static.$v.nx_stack" "executable stack"; else t_pass "static.$v.nx_stack"; fi
    if ldd "$bin" 2>&1 | grep -q 'not a dynamic executable'; then t_pass "static.$v.ldd"; else t_fail "static.$v.ldd" "$(ldd "$bin" 2>&1 | head -2 | tr '\n' '|')"; fi
    if readelf -dW "$bin" 2>&1 | grep -q 'There is no dynamic section'; then t_pass "static.$v.no_dynamic_section"; else t_fail "static.$v.no_dynamic_section"; fi
done
# release carries no debug-only code: the test strings of --dump-source-len must not be in the release binary
if grep -aq 'dump-source-len' "$R"; then t_fail release.no_debug_options "option text found in the release binary"; else t_pass release.no_debug_options; fi
if grep -aq 'dump-source-len' "$B"; then t_pass debug.has_debug_options; else t_fail debug.has_debug_options; fi
if grep -aq 'SELFTEST' "$R"; then t_fail release.no_selftest "selftest text found in the release binary"; else t_pass release.no_selftest; fi

# ---------------------------------------------------------------- 9. output file mode is 0755 whatever the umask (prim_out_file via --write-source)
for um in 000 022 077 277 377 577 777; do
    rm -f "$D/mode.out"
    ( umask $um; "$B" "$D/hello.src" -o "$D/mode.out" --write-source ) >/dev/null 2>"$D/err" </dev/null
    t_assert_mode "mode.new_file.umask$um" "$D/mode.out" 755
    t_assert_cmp "mode.new_file.umask$um.bytes" "$D/hello.src" "$D/mode.out"
done
# an existing file keeps its inode but ends with mode 0755 and the new (shorter) content, truncated
for pre in 644 000 600 777 400; do
    head -c 100000 /dev/zero > "$D/mode.out"; chmod $pre "$D/mode.out"
    ( umask 077; "$B" "$D/hello.src" -o "$D/mode.out" --write-source ) >/dev/null 2>"$D/err" </dev/null
    t_assert_mode "mode.existing_$pre" "$D/mode.out" 755
    t_assert_cmp "mode.existing_$pre.truncated" "$D/hello.src" "$D/mode.out"
done
# an empty source still creates an empty 0755 file
rm -f "$D/mode.out"
( umask 777; "$B" "$D/empty.src" -o "$D/mode.out" --write-source ) >/dev/null 2>&1 </dev/null
t_assert_mode mode.empty_file "$D/mode.out" 755
t_assert_eq mode.empty_file.size "$(wc -c < "$D/mode.out" | tr -d ' ')" 0
# output through a symlink path, relative and absolute names
rm -f "$D/rel.out"
t_exec_in "$D" "$B" hello.src -o rel.out --write-source
t_assert_mode mode.relative_names "$D/rel.out" 755
# failures of the output path: ERR_BOOT_006, exit 1
t_exec "$B" "$D/hello.src" -o "$D/nodir/x" --write-source
t_assert_rc out.nodir.rc 1
t_assert_err_re out.nodir.diag '^\[ERR_BOOT_006\] cannot create output file: errno 2 \('
t_exec "$B" "$D/hello.src" -o "$D/adir" --write-source
t_assert_rc out.is_dir.rc 1
t_assert_err_re out.is_dir.diag '^\[ERR_BOOT_006\] cannot create output file: errno 21 \('
if [ -w /dev/full ]; then
    t_exec "$B" "$D/hello.src" -o /dev/full --write-source
    t_assert_rc out.dev_full.rc 1
    t_assert_err_re out.dev_full.diag '^\[ERR_BOOT_006\] cannot write output file: errno 28 \('
fi

# ---------------------------------------------------------------- 10. determinism of the diagnostics and of the debug dump
t_exec "$B" "$D/rand3m.src" -o "$D/o" --dump-source-len; cp "$D/out" "$D/out1"
t_exec_in / "$B" "$D/rand3m.src" -o "$D/o" --dump-source-len
t_assert_cmp det.same_other_cwd "$D/out1" "$D/out"
env -i "$B" "$D/rand3m.src" -o "$D/o" --dump-source-len > "$D/out2" 2>/dev/null </dev/null
t_assert_cmp det.same_env_i "$D/out1" "$D/out2"
setarch "$(uname -m)" -R "$B" "$D/rand3m.src" -o "$D/o" --dump-source-len > "$D/out3" 2>/dev/null </dev/null && t_assert_cmp det.same_no_aslr "$D/out1" "$D/out3"
rm -f "$D/o"
# ---------------------------------------------------------------- 11. output to a device node must not change its mode (review D1)
printf '$fn:"main"() -> int64 { $ret 0; }\n' > "$D/okmain.vtra"
if mknod "$D/devnull" c 1 3 2>/dev/null && chmod 666 "$D/devnull" 2>/dev/null; then
    "${PRIMITIVE:?}" "$D/okmain.vtra" -o "$D/devnull" >/dev/null 2>&1 </dev/null
    m=$(stat -c %a "$D/devnull")
    if [ "$m" = 666 ]; then t_pass out.device_mode_untouched; else t_fail out.device_mode_untouched "mode became $m"; fi
else
    t_skip out.device_mode_untouched "cannot create a device node here"
fi
rm -f "$D/devnull"

t_summary
