#!/bin/sh
# tests/platform/vdk/seed/limits/run.sh : layer "limits" = region/table/nesting limits and hostile environments . See docs/.vetra/tests/platform/vdk/seed/limits/FORMAT.md.
# Every program is generated here (sh + awk) into the private temp dir; nothing large is committed.
# Env: LIMITS_QUICK=1 skips the multi-megabyte cases (source 4 MiB, code overflow, 100,000 strings, 64 MiB buffers).
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
t_init limits
. "$HERE/../end_to_end/common.sh"
D=$T_DIR
LIB=$HERE/../end_to_end/lib
G=$D/g
mkdir -p "$G"
HINT_K=

# ---------------------------------------------------------------- helpers
# lim_ok <name> <src> <want-stdout-file> <want-rc> [primitive options...] : must compile (rc 0, valid ELF), run, match
lim_skipped() { case " ${LIMITS_SKIP:-} " in *" ${1%%.*} "*) t_skip "$1" "LIMITS_SKIP"; return 0 ;; esac; return 1; }
lim_ok() {
    lo_n=$1; lo_s=$2; lo_w=$3; lo_r=$4; shift 4
    lim_skipped "$lo_n" && return 0
    vt_compile "$lo_s" "$D/lim.exe" "$@"
    if [ "$C_RC" != 0 ]; then t_fail "$lo_n" "compile failed with exit $C_RC: $(head -c 200 "$D/cerr" | tr '\n' '|')"; return 1; fi
    vt_elf_ok "$D/lim.exe" || { t_fail "$lo_n" "output is not an ELF64"; return 1; }
    vt_run "$D/lim.exe"
    if [ "$R_RC" != "$lo_r" ]; then t_fail "$lo_n" "program exit $R_RC, want $lo_r (stderr: $(head -c 100 "$D/rerr" | tr '\n' '|'))"; return 1; fi
    if ! cmp -s "$D/rout" "$lo_w"; then t_fail "$lo_n" "program output differs (got '$(head -c 60 "$D/rout" | tr '\n' '|')')"; return 1; fi
    t_pass "$lo_n"; return 0
}
# lim_fail <name> <src> <TAG> <message-regex-or-empty> [options...] : exit 1, one-line diagnostic with the tag, no output file
lim_fail() {
    lf_n=$1; lf_s=$2; lf_t=$3; lf_re=$4; shift 4
    lim_skipped "$lf_n" && return 1
    rm -f "${D:?}/lim.exe"
    vt_compile "$lf_s" "$D/lim.exe" "$@"
    HINT_K=
    if [ "$C_RC" != 1 ]; then t_fail "$lf_n" "compile exit $C_RC, want 1 (stderr: $(head -c 200 "$D/cerr" | tr '\n' '|'))"; return 1; fi
    if ! grep -Eq "^\[$lf_t\] .*$lf_re" "$D/cerr"; then t_fail "$lf_n" "stderr is not [$lf_t] /$lf_re/: $(head -c 250 "$D/cerr" | tr '\n' '|')"; return 1; fi
    if [ -e "$D/lim.exe" ]; then t_fail "$lf_n" "an output file was created"; return 1; fi
    HINT_K=$(sed -n 's/.*--arena-mb \([0-9][0-9]*\).*/\1/p' "$D/cerr" | head -1)
    t_pass "$lf_n"; return 0
}
# lim_hint <name> <src> <want-stdout-file> <want-rc> : the --arena-mb value the last failure suggested must really suffice
lim_hint() {
    if [ -z "$HINT_K" ]; then t_fail "$1.hint" "the previous diagnostic carries no '--arena-mb <k>' hint"; return 1; fi
    if [ "$HINT_K" -lt 17 ] || [ "$HINT_K" -gt 64 ]; then t_fail "$1.hint" "suggested --arena-mb $HINT_K is outside 17..64"; return 1; fi
    lim_ok "$1.hint" "$2" "$3" "$4" --arena-mb "$HINT_K"
}
# compile under a virtual-memory ulimit (kilobytes); sets C_RC
vt_compile_ulimit() {
    _kb=$1; _s=$2; _o=$3; shift 3
    timeout 20 sh -c 'ulimit -v "$1"; shift; exec "$@"' sh "$_kb" "$PRIMITIVE" "$_s" -o "$_o" "$@" >"$D/cout" 2>"$D/cerr" </dev/null
    C_RC=$?
}
rep() { awk -v n="$1" -v c="$2" 'BEGIN{ for (i = 0; i < n; i++) printf "%s", c }'; }
: > "$D/zero.out"
: > "$D/empty.out"

# ---------------------------------------------------------------- 1. source size: 4 MiB - 1, 4 MiB, 4 MiB + 1
mk_padded() { # mk_padded <file> <total-bytes> : valid program (exit status 7) padded with a trailing comment to exactly N bytes
    _p='$fn:"main"() -> int64 { $ret 7; }
#'
    _len=$(printf '%s' "$_p" | wc -c | tr -d ' ')
    { printf '%s' "$_p"; head -c $(($2 - _len)) /dev/zero | tr '\0' 'x'; } > "$1"
}
mk_padded "$G/src_small.vtra" 100; lim_ok src.small_padded "$G/src_small.vtra" "$D/empty.out" 7
if [ -z "${LIMITS_QUICK:-}" ]; then
    mk_padded "$G/src_4m_minus1.vtra" 4194303; lim_ok src.4MiB_minus1 "$G/src_4m_minus1.vtra" "$D/zero.out" 7
    mk_padded "$G/src_4m.vtra" 4194304;        lim_ok src.4MiB "$G/src_4m.vtra" "$D/zero.out" 7
    mk_padded "$G/src_4m_plus1.vtra" 4194305
    if lim_fail src.4MiB_plus1 "$G/src_4m_plus1.vtra" ERR_BOOT_002 '--arena-mb'; then
        lim_hint src.4MiB_plus1 "$G/src_4m_plus1.vtra" "$D/zero.out" 7
    fi
    lim_ok src.4MiB_plus1.arena32 "$G/src_4m_plus1.vtra" "$D/zero.out" 7 --arena-mb 32
    mk_padded "$G/src_8m.vtra" 8388608
    lim_fail src.8MiB_over_arena32 "$G/src_8m.vtra" ERR_BOOT_002 '--arena-mb' --arena-mb 32
    lim_ok src.8MiB.arena64 "$G/src_8m.vtra" "$D/zero.out" 7 --arena-mb 64
else
    t_skip src.4MiB "LIMITS_QUICK"
fi
rm -f "${G:?}"/src_*.vtra

# ---------------------------------------------------------------- 2. symbol table: 16,384 vs 16,385 live symbols
# every named entity counts: main, functions, structs, buffers, fields, parameters, locals (all alive at once in these programs)
mk_syms_fns() { # <file> <total symbols>   main + (N-1) tiny functions
    awk -v n="$2" 'BEGIN{ print "$fn:\"main\"() -> int64 { $ret 3; }"; for (i = 1; i < n; i++) printf "$fn:\"f%d\"() -> int64 { $ret %d; }\n", i, i % 200 }' > "$1"
}
mk_syms_locals() { # <file> <total symbols>   one function: main + (N-1) locals, all live at the same time
    awk -v n="$2" 'BEGIN{ print "$fn:\"main\"() -> int64 {"; for (i = 1; i < n; i++) printf "    $var: int64 v%d <- %d;\n", i, i % 100; print "    $ret v1 + v2;\n}" }' > "$1"
}
mk_syms_bufs() { # <file> <total symbols>  main + bufs
    awk -v n="$2" 'BEGIN{ for (i = 1; i < n; i++) printf "$buf[uint8:1] b%d;\n", i; print "$fn:\"main\"() -> int64 { store_u8(b1, 5); $ret load_u8(b1); }" }' > "$1"
}
for kind in fns locals bufs; do
    case $kind in fns) rc=3 ;; locals) rc=3 ;; bufs) rc=5 ;; esac
    "mk_syms_$kind" "$G/sym.vtra" 16384
    lim_ok "sym.$kind.16384" "$G/sym.vtra" "$D/zero.out" $rc
    "mk_syms_$kind" "$G/sym.vtra" 16385
    if lim_fail "sym.$kind.16385" "$G/sym.vtra" ERR_BOOT_002 '--arena-mb'; then
        lim_hint "sym.$kind.16385" "$G/sym.vtra" "$D/zero.out" $rc
    fi
    lim_ok "sym.$kind.16385.arena64" "$G/sym.vtra" "$D/zero.out" $rc --arena-mb 64
done
# more symbols than any arena can hold (ST_sym_cap is a power of two: 65536 slots, 32768 live symbols, at every arena >= 34):
# the hint is only "enlarges it" (never "would suffice"), and from 34 on the maximum is stated instead of a number
mk_syms_bufs "$G/sym.vtra" 40000
if lim_fail sym.bufs.40000 "$G/sym.vtra" ERR_BOOT_002 '--arena-mb'; then
    if grep -q 'symbol table full; --arena-mb 34 enlarges it' "$D/cerr"; then t_pass sym.bufs.40000.hint_wording; else t_fail sym.bufs.40000.hint_wording "$(head -c 200 "$D/cerr")"; fi
    if grep -q 'would suffice' "$D/cerr"; then t_fail sym.bufs.40000.no_false_claim "claims it would suffice"; else t_pass sym.bufs.40000.no_false_claim; fi
fi
for mb in 34 64; do
    if lim_fail "sym.bufs.40000.arena$mb" "$G/sym.vtra" ERR_BOOT_002 'symbol table full \(maximum 32768 live symbols\)' --arena-mb $mb; then :; fi
done
rm -f "${G:?}/sym.vtra"

# ---------------------------------------------------------------- 3. patch table: 65,536 vs 65,537 pending forward-call fix-ups
# main is a void function ending in $sys_exit (no $ret fix-up); `f` is defined after main, so every `f();` stays pending
# until the end of main. 65,535 is the largest count the compiler under test accepted at the time of writing; 65,536 is the spec boundary
# (1 MiB / 16-byte records) and is reported as a compiler off-by-one until fixed (or until the constant is changed on purpose:
# see docs/.vetra/tests/platform/vdk/seed/limits/FORMAT.md before blaming either side.)
mk_fixups() { # <file> <n>   (no string literals, no $buf references: those are rodata/bss fix-ups and would share the table)
    {
        echo '$fn:"main"() -> void {'
        awk -v n="$2" 'BEGIN{ for (i = 0; i < n; i++) print "    f();" }'
        echo '    $sys_exit(7);'
        echo '}'
        echo '$fn:"f"() -> int64 { $ret 0; }'
    } > "$1"
}
# the _start stub holds one pending record (the call to main, LABEL_MAIN) until main is complete, so the table of 65,536 records
# accepts 65,535 forward calls (decision recorded in docs/.vetra/platform/vdk/seed/README.md)
for n in 1000 65000 65535; do
    mk_fixups "$G/fix.vtra" $n
    lim_ok "fixups.$n" "$G/fix.vtra" "$D/zero.out" 7
done
mk_fixups "$G/fix.vtra" 65536
lim_fail fixups.65536 "$G/fix.vtra" ERR_BOOT_002 '--arena-mb'
mk_fixups "$G/fix.vtra" 65537
if lim_fail fixups.65537 "$G/fix.vtra" ERR_BOOT_002 '--arena-mb'; then lim_hint fixups.65537 "$G/fix.vtra" "$D/zero.out" 7; fi
lim_ok fixups.65537.arena32 "$G/fix.vtra" "$D/zero.out" 7 --arena-mb 32
mk_fixups "$G/fix.vtra" 70000
lim_fail fixups.70000 "$G/fix.vtra" ERR_BOOT_002 '--arena-mb'
lim_ok fixups.70000.arena64 "$G/fix.vtra" "$D/zero.out" 7 --arena-mb 64
rm -f "${G:?}/fix.vtra"

# ---------------------------------------------------------------- 4. loop nesting depth: 64 ok, 65 rejected (ERR_BOOT_002)
mk_nest() { # <file> <depth>
    awk -v n="$2" 'BEGIN{
        print "$fn:\"main\"() -> int64 {"; print "    $var: int64 x <- 0;"
        for (k = 0; k < n; k++) { printf "    $var: int64 c%d <- 0;\n    $while (c%d < 1) {\n        c%d <- c%d + 1;\n        $if (c%d == 1) {\n", k, k, k, k, k }
        print "        x <- x + 1;"
        for (k = 0; k < n; k++) print "    } }"
        print "    $ret x + 40;\n}" }' > "$1"
}
mk_nest "$G/nest.vtra" 64; lim_ok nest.64 "$G/nest.vtra" "$D/zero.out" 41
mk_nest "$G/nest.vtra" 65; lim_fail nest.65 "$G/nest.vtra" ERR_BOOT_002 ''
mk_nest "$G/nest.vtra" 63; lim_ok nest.63 "$G/nest.vtra" "$D/zero.out" 41
mk_nest "$G/nest.vtra" 200; lim_fail nest.200 "$G/nest.vtra" ERR_BOOT_002 ''
# sibling loops do not accumulate depth
awk 'BEGIN{ print "$fn:\"main\"() -> int64 {"; print "    $var: int64 n <- 0;"; for (k = 0; k < 500; k++) printf "    $var: int64 i%d <- 0;\n    $while (i%d < 2) { i%d <- i%d + 1; $while (i%d < 2) { n <- n + 1; i%d <- i%d + 1; } }\n", k, k, k, k, k, k, k; print "    $ret n % 256;\n}" }' > "$G/sib.vtra"
# each outer pass runs: i=1 -> inner runs once (i 1->2, n+1); outer i=2 -> done. so n grows by 1 per block: 500 -> 500 % 256 = 244
lim_ok nest.siblings_500 "$G/sib.vtra" "$D/zero.out" 244
rm -f "${G:?}/nest.vtra" "${G:?}/sib.vtra"

# ---------------------------------------------------------------- 5. identifier length 60 / 61 in every position
mk_ident() { # <file> <len> <position>
    _i=$(rep "$2" q)
    case $3 in
      var)    printf '$fn:"main"() -> int64 {\n    $var: int64 %s <- 5;\n    $ret %s;\n}\n' "$_i" "$_i" ;;
      fn)     printf '$fn:"%s"(int64 a) -> int64 { $ret a; }\n$fn:"main"() -> int64 { $ret %s(5); }\n' "$_i" "$_i" ;;
      param)  printf '$fn:"f"(int64 %s) -> int64 { $ret %s; }\n$fn:"main"() -> int64 { $ret f(5); }\n' "$_i" "$_i" ;;
      struct) printf '$struct: %s { int64 a; }\n$fn:"main"() -> int64 {\n    $var: %s p <- $sys_mmap(4096);\n    p.a <- 5;\n    $ret p.a;\n}\n' "$_i" "$_i" ;;
      field)  printf '$struct: S { int64 %s; }\n$fn:"main"() -> int64 {\n    $var: S p <- $sys_mmap(4096);\n    p.%s <- 5;\n    $ret p.%s;\n}\n' "$_i" "$_i" "$_i" ;;
      buf)    printf '$buf[uint8:8] %s;\n$fn:"main"() -> int64 {\n    store_u8(%s, 5);\n    $ret load_u8(%s);\n}\n' "$_i" "$_i" "$_i" ;;
    esac > "$1"
}
for pos in var fn param struct field buf; do
    mk_ident "$G/id.vtra" 60 $pos; lim_ok "ident.60.$pos" "$G/id.vtra" "$D/zero.out" 5
    mk_ident "$G/id.vtra" 61 $pos; lim_fail "ident.61.$pos" "$G/id.vtra" ERR_BOOT_001 'identifier'
done
mk_ident "$G/id.vtra" 59 var; lim_ok ident.59.var "$G/id.vtra" "$D/zero.out" 5
rm -f "${G:?}/id.vtra"

# ---------------------------------------------------------------- 6. functions with > 1000 locals (frame disp32) and exact results
mk_locals() { # <file> <n> <expected-out-file>
    awk -v n="$2" 'BEGIN{
        print "#@LIB"; print "$fn:\"main\"() -> int64 {"
        for (k = 0; k < n; k++) printf "    $var: int64 v%d <- %d * 3 + 1;\n", k, k
        printf "    $var: int64 s <- 0"; for (k = 0; k < n; k++) printf " + v%d", k; print ";"
        for (k = 0; k < n; k += 7) printf "    v%d <- v%d + s;\n", k, k
        printf "    $var: int64 t <- 0"; for (k = 0; k < n; k += 3) printf " + v%d", k; print ";"
        print "    put_i64(s); put_nl();"; print "    put_i64(t); put_nl();"; printf "    put_i64(v%d); put_nl();\n", n - 1; printf "    put_i64(v0); put_nl();\n"
        print "    $ret 0;\n}" }' | awk -v L="$LIB/itoa.vt" '/^#@LIB/{ while ((getline l < L) > 0) print l; next } { print }' > "$1"
    awk -v n="$2" 'BEGIN{ s = 0; for (k = 0; k < n; k++) { v[k] = k * 3 + 1; s += v[k] } for (k = 0; k < n; k += 7) v[k] += s; t = 0; for (k = 0; k < n; k += 3) t += v[k]; printf "%d\n%d\n%d\n%d\n", s, t, v[n - 1], v[0] }' > "$3"
}
for n in 17 1001 1100 5000 16000; do
    mk_locals "$G/loc.vtra" $n "$D/loc.out"
    lim_ok "locals.$n" "$G/loc.vtra" "$D/loc.out" 0
done
rm -f "${G:?}/loc.vtra"
# 6 parameters and 1200 locals together
awk 'BEGIN{ print "$fn:\"f\"(int64 a, int64 b, int64 c, int64 d, int64 e, int64 g) -> int64 {"
    for (k = 0; k < 1200; k++) printf "    $var: int64 l%d <- a + %d;\n", k, k
    print "    $ret l0 + l1199 + b + c + d + e + g;\n}"
    print "$fn:\"main\"() -> int64 { $ret f(1, 2, 3, 4, 5, 6) % 256; }" }' > "$G/p6.vtra"
# l0 = 1, l1199 = 1200 -> 1 + 1200 + (2+3+4+5+6) = 1221 ; 1221 % 256 = 197
lim_ok locals.1200_with_6_params "$G/p6.vtra" "$D/zero.out" 197
rm -f "${G:?}/p6.vtra"

# ---------------------------------------------------------------- 7. big $buf declarations (checked under ulimit -v 1 GiB)
mk_bigbuf() { # <file> <bytes>
    printf '$buf[uint8:%s] big;\n$fn:"main"() -> int64 {\n    store_u8(big, 3);\n    store_u8(big + %s - 1, 4);\n    store_i64(big + %s - 16, 65536);\n    $ret load_u8(big) * 16 + load_u8(big + %s - 1) + load_u8(big + %s - 14) + load_u8(big + 12345);\n}\n' "$2" "$2" "$2" "$2" "$2" > "$1"
}
# 3*16 + 4 + 1 (byte 2 of the little-endian 65536 stored at N-16) + 0 = 53
mk_bigbuf "$G/bb.vtra" 1048576; lim_ok buf.1MiB "$G/bb.vtra" "$D/zero.out" 53
if [ -z "${LIMITS_QUICK:-}" ]; then
    mk_bigbuf "$G/bb.vtra" 67108864; lim_ok buf.64MiB "$G/bb.vtra" "$D/zero.out" 53
    awk 'BEGIN{ for (i = 0; i < 8; i++) printf "$buf[uint8:67108864] m%d;\n", i
        print "$fn:\"main\"() -> int64 {"
        for (i = 0; i < 8; i++) printf "    store_u8(m%d, %d);\n    store_u8(m%d + 67108863, %d);\n", i, i + 1, i, i + 10
        printf "    $ret"; for (i = 0; i < 8; i++) printf " %s load_u8(m%d) + load_u8(m%d + 67108863)", (i ? "+" : ""), i, i; print ";\n}" }' > "$G/bb8.vtra"
    # sum(1..8) + sum(10..17) = 36 + 108 = 144
    lim_ok buf.8x64MiB "$G/bb8.vtra" "$D/zero.out" 144
    rm -f "${G:?}/bb8.vtra"
else
    t_skip buf.64MiB "LIMITS_QUICK"
fi
rm -f "${G:?}/bb.vtra"

# ---------------------------------------------------------------- 8. 100,000 string literals
# String references are patched at the end (rodata fix-ups). With the default arena the patch table may legitimately overflow
# (ERR_BOOT_002 + hint) or the compiler may resolve them differently (success): both are accepted, success must run correctly.
# With --arena-mb 64 it must succeed.
if [ -z "${LIMITS_QUICK:-}" ]; then
    {
        cat "$LIB/io.vt" "$LIB/itoa.vt"
        echo '$fn:"main"() -> int64 {'
        echo '    $var: int64 n <- 0;'
        awk 'BEGIN{ for (i = 0; i < 100000; i++) printf "    n <- n + slen(\"s%06d\");\n", i }'
        echo '    put_i64(n); put_nl();'
        echo '    $ret 0;'
        echo '}'
    } > "$G/str.vtra"
    printf '700000\n' > "$D/str.out"
    vt_compile "$G/str.vtra" "$D/lim.exe"
    if [ "$C_RC" = 0 ]; then
        vt_run "$D/lim.exe"
        if [ "$R_RC" = 0 ] && cmp -s "$D/rout" "$D/str.out"; then t_pass strings.100000.default; else t_fail strings.100000.default "compiled but ran wrong (exit $R_RC, out '$(head -c 40 "$D/rout" | tr '\n' '|')')"; fi
    elif [ "$C_RC" = 1 ] && grep -q '^\[ERR_BOOT_002\] .*--arena-mb' "$D/cerr"; then
        t_pass strings.100000.default_rejected_cleanly
    else
        t_fail strings.100000.default "exit $C_RC: $(head -c 200 "$D/cerr" | tr '\n' '|')"
    fi
    lim_ok strings.100000.arena64 "$G/str.vtra" "$D/str.out" 0 --arena-mb 64
    rm -f "${G:?}/str.vtra"
else
    t_skip strings.100000 "LIMITS_QUICK"
fi

# ---------------------------------------------------------------- 9. code buffer (8 MiB) overflow and --arena-mb scaling
# ~3.5 MB of source of the form  x<-x+1+1+1...;  (each "+1" is about 13 bytes of code) = far more than 8 MiB of code but
# less than the 30 MiB of --arena-mb 64.
if [ -z "${LIMITS_QUICK:-}" ]; then
    awk 'BEGIN{ print "$buf[uint8:32] nb;"; print "$fn:\"main\"() -> int64 {"; print "    $var: int64 x <- 0;"
        line = "    x<-x"; for (j = 0; j < 100; j++) line = line "+1"; line = line ";"
        for (i = 0; i < 17000; i++) print line
        print "    store_i64(nb, x);"; print "    $ret x % 256;\n}" }' > "$G/code.vtra"
    sz=$(wc -c < "$G/code.vtra" | tr -d ' ')
    if [ "$sz" -lt 4194304 ]; then
        # 17000 statements * 100 = 1,700,000 additions: 1700000 % 256 = 160
        lim_fail code.overflow_default "$G/code.vtra" ERR_BOOT_002 '--arena-mb'
        lim_fail code.overflow_arena32 "$G/code.vtra" ERR_BOOT_002 '--arena-mb' --arena-mb 32
        lim_ok code.fits_arena64 "$G/code.vtra" "$D/zero.out" 160 --arena-mb 64
    else
        t_fail code.generator "generated source is $sz bytes, over the 4 MiB source limit (test bug)"
    fi
    rm -f "${G:?}/code.vtra"
    # a program that fits only because of the scaling: ~10 MiB of code -> ERR at 17, ok at 40
    awk 'BEGIN{ print "$fn:\"main\"() -> int64 {"; print "    $var: int64 x <- 0;"
        line = "    x<-x"; for (j = 0; j < 100; j++) line = line "+1"; line = line ";"
        for (i = 0; i < 6000; i++) print line
        print "    $ret x % 256;\n}" }' > "$G/code2.vtra"
    # 600000 % 256 = 192 ; code ~ 7.8 MB (may fit the default 8 MiB, so only the scaled run is mandatory)
    lim_ok code.six_thousand_lines.arena40 "$G/code2.vtra" "$D/zero.out" 192 --arena-mb 40
    rm -f "${G:?}/code2.vtra"
else
    t_skip code.overflow "LIMITS_QUICK"
fi

# ---------------------------------------------------------------- 10. address-space limits: failure of the arena mmap
printf '$fn:"main"() -> int64 { $ret 9; }\n' > "$G/tiny.vtra"
# (a) 8 MiB of address space: the 17 MiB arena cannot be mapped -> clean diagnostic, exit 1, never a signal
rm -f "${D:?}/ul.exe"
vt_compile_ulimit 8192 "$G/tiny.vtra" "$D/ul.exe"
if [ "$C_RC" = 1 ] && grep -Eq '^\[ERR_BOOT_00[0-9]\] ' "$D/cerr" && [ ! -e "$D/ul.exe" ]; then t_pass ulimit.arena_mmap_fails_cleanly
else t_fail ulimit.arena_mmap_fails_cleanly "exit $C_RC (want 1 with an [ERR_BOOT_...] line, no output): $(head -c 200 "$D/cerr" | tr '\n' '|')"; fi
# (b) 64 MiB of address space: default arena (17 MiB) fits, --arena-mb 64 does not
vt_compile_ulimit 65536 "$G/tiny.vtra" "$D/ul.exe"
if [ "$C_RC" = 0 ]; then vt_run "$D/ul.exe"; [ "$R_RC" = 9 ] && t_pass ulimit.default_arena_fits_in_64MiB || t_fail ulimit.default_arena_fits_in_64MiB "compiled program exit $R_RC, want 9"
else t_fail ulimit.default_arena_fits_in_64MiB "exit $C_RC: $(head -c 200 "$D/cerr" | tr '\n' '|')"; fi
rm -f "${D:?}/ul.exe"
vt_compile_ulimit 65536 "$G/tiny.vtra" "$D/ul.exe" --arena-mb 64
if [ "$C_RC" = 1 ] && grep -Eq '^\[ERR_BOOT_00[0-9]\] ' "$D/cerr" && [ ! -e "$D/ul.exe" ]; then t_pass ulimit.arena64_in_64MiB_fails_cleanly
else t_fail ulimit.arena64_in_64MiB_fails_cleanly "exit $C_RC (want 1 with an [ERR_BOOT_...] line, no output): $(head -c 200 "$D/cerr" | tr '\n' '|')"; fi
# (c) a failure to map must not leave a partial output file and must be reproducible
vt_compile_ulimit 8192 "$G/tiny.vtra" "$D/ul.exe"; cp "$D/cerr" "$D/cerr1"
vt_compile_ulimit 8192 "$G/tiny.vtra" "$D/ul.exe"
if cmp -s "$D/cerr" "$D/cerr1"; then t_pass ulimit.diagnostic_reproducible; else t_fail ulimit.diagnostic_reproducible "stderr differs between runs"; fi

t_summary
