#!/bin/sh
# tests/platform/vdk/seed/scale/run.sh : layer "scale" = the compiler stress ladder. See docs/.vetra/tests/platform/vdk/seed/scale/FORMAT.md.
# Generates large Vetra-0 programs (sh + awk, deterministic) and checks, against an independent model of the documented limits,
# that each program compiles exactly when it fits, that every compiled program runs with the expected exit status, and that the
# failure messages tell the truth. Nothing large is committed; everything is generated into the private temp dir.
# Env: SCALE_FULL=1      adds the big sizes (120k and 240k lines), the boundary cases at every arena size and the 4 MiB programs
#                        at every arena size (default runtime well under 3 minutes)
#      SCALE_TABLE=file  append the measurement rows (markdown) of the size ladder to this file
#      SCALE_BOUNDS=file append one markdown row per boundary check to this file
#      SCALE_SKIP="a b"  skip groups: ladder symbols patch source code data ulimit seeds nesting meta determinism
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
t_init scale
. "$HERE/../end_to_end/common.sh"
D=$T_DIR
GEN=$HERE/gen_ladder.awk
G=$D/g
mkdir -p "$G"
FULL=${SCALE_FULL:-}
ARENAS="17 34 48 64"
if [ -n "$FULL" ]; then BARENAS="17 34 48 64"; else BARENAS="17 34 64"; fi

skipped() { case " ${SCALE_SKIP:-} " in *" $1 "*) t_skip "$1" "SCALE_SKIP"; return 0 ;; esac; return 1; }
[ -n "${SCALE_TABLE:-}" ] && : > "$SCALE_TABLE"
[ -n "${SCALE_BOUNDS:-}" ] && : > "$SCALE_BOUNDS"
:

# ------------------------------------------------------------------ the documented limits (an independent model)
# region sizes: round_up_4096(default * M / 17); defaults 4 MiB source, 2 MiB symbols, 8 MiB code, 1 MiB patch table, 2 MiB data
cap_of() { # <region> <M>
    case $1 in src) _d=4194304 ;; sym) _d=2097152 ;; code) _d=8388608 ;; patch) _d=1048576 ;; data) _d=2097152 ;; esac
    _s=$((_d * $2 / 17))
    echo $(((_s + 4095) / 4096 * 4096))
}
sym_live() { # live symbols: half of the largest power of two <= symbol region / 64
    _q=$(($(cap_of sym "$1") / 64)); _p=1
    while [ $((_p * 2)) -le "$_q" ]; do _p=$((_p * 2)); done
    echo $((_p / 2))
}
patch_recs() { echo $(($(cap_of patch "$1") / 16)); }                      # records in the patch table
patch_max() { echo $(($(patch_recs "$1") - 1)); }                      # string + buffer references with main last, or pending forward calls: one record is the _start call to main
arena_total() { _t=0; for _r in src sym code patch data; do _t=$((_t + $(cap_of $_r "$1"))); done; echo "$_t"; }
region_word() { case $1 in src) echo 'source' ;; sym) echo 'symbol table' ;; code) echo 'code buffer' ;; patch) echo 'patch table' ;; data) echo 'data buffer' ;; esac; }
# README values, spelled out so a formula slip cannot hide: (arena, live symbols, patch records usable by references with main last)
doc_limits() { case $1 in 17) echo "16384 65535" ;; 34) echo "32768 131071" ;; 48) echo "32768 185087" ;; 64) echo "32768 246783" ;; esac; }
# enlarge_hint <region> <M>: the --arena-mb the documented rule prints for "<name> full; --arena-mb K enlarges it" (empty = none)
enlarge_hint() {
    if [ "$1" = sym ]; then [ "$2" -lt 34 ] && echo 34; return 0; fi
    _w=$(($(cap_of "$1" "$2") * 2)); _m=$(($2 + 1))
    while [ "$_m" -le 64 ]; do [ "$(cap_of "$1" "$_m")" -ge "$_w" ] && { echo "$_m"; return 0; }; _m=$((_m + 1)); done
    [ "$2" -lt 64 ] && echo 64
    return 0
}
suffice_hint() { # <need bytes> <M>: smallest M' > M whose source region holds <need>
    _m=$(($2 + 1))
    while [ "$_m" -le 64 ]; do [ "$(cap_of src "$_m")" -ge "$1" ] && { echo "$_m"; return 0; }; _m=$((_m + 1)); done
    return 0
}

for a in 17 34 48 64; do
    set -- $(doc_limits $a)
    t_assert_eq "model.symbols.$a" "$(sym_live $a)" "$1"
    t_assert_eq "model.patch.$a" "$(patch_max $a)" "$2"
done
t_assert_eq model.source.17 "$(cap_of src 17)" 4194304
t_assert_eq model.code.17 "$(cap_of code 17)" 8388608
t_assert_eq model.data.17 "$(cap_of data 17)" 2097152

# ------------------------------------------------------------------ measuring compile
now_ms() { _n=$(date +%s%N 2>/dev/null); case $_n in *N | "") echo 0 ;; *) echo $((_n / 1000000)) ;; esac; }
# m_compile <src> <out> <M> [extra options] -> C_RC C_MS C_RSS (KiB; "n/a" without /usr/bin/time and /proc sampling)
m_compile() {
    _s=$1; _o=$2; _m=$3; shift 3
    rm -f "$_o"
    _t0=$(now_ms)
    if [ -x /usr/bin/time ] && /usr/bin/time -v true >/dev/null 2>&1; then
        timeout 60 /usr/bin/time -v -o "$D/tv" "$PRIMITIVE" "$_s" -o "$_o" --arena-mb "$_m" "$@" >"$D/cout" 2>"$D/cerr" </dev/null
        C_RC=$?
        C_RSS=$(sed -n 's/.*Maximum resident set size (kbytes): *//p' "$D/tv" | head -1)
    else
        "$PRIMITIVE" "$_s" -o "$_o" --arena-mb "$_m" "$@" >"$D/cout" 2>"$D/cerr" </dev/null &
        _pid=$!; C_RSS=0
        while kill -0 "$_pid" 2>/dev/null; do
            _h=$(sed -n 's/^VmHWM:[^0-9]*\([0-9]*\).*/\1/p' "/proc/$_pid/status" 2>/dev/null)
            [ -n "$_h" ] && [ "$_h" -gt "$C_RSS" ] && C_RSS=$_h
        done
        wait "$_pid"; C_RC=$?
        [ "$C_RSS" = 0 ] && C_RSS=n/a
    fi
    _t1=$(now_ms)
    C_MS=$((_t1 - _t0))
    [ -n "$C_RSS" ] || C_RSS=n/a
    return 0
}
diag_line() { head -1 "$D/cerr" | sed 's/ ([^ ()]*:\([0-9]*\))$/ (line \1)/' | tr '|' '/' | cut -c1-90; }

# program statistics: gen_prog <name> <awk -v options...>  -> $G/<name>.vtra and ST_* variables (SRC_BYTES, ST_exp, ST_strings ...)
gen_prog() {
    _n=$1; shift
    _a=
    for _kv in "$@"; do _a="$_a -v $_kv"; done
    # shellcheck disable=SC2086
    awk $_a -v expfile="$G/$_n.exp" -v statfile="$G/$_n.stat" -f "$GEN" > "$G/$_n.vtra" || return 1
    . "$G/$_n.stat"
    ST_strings=$strings; ST_bufrefs=$bufrefs; ST_fwd=$fwd; ST_syms=$syms; ST_strbytes=$string_bytes; ST_order=$order
    ST_exp=$(cat "$G/$_n.exp")
    ST_lines=$(wc -l < "$G/$_n.vtra" | tr -d ' ')
    SRC_BYTES=$(wc -c < "$G/$_n.vtra" | tr -d ' ')
    ST_file=$G/$_n.vtra
    CODELEN=
}
# learn_code <M>: with the debug binary, the code length (--dump-code) and the live symbol count (--dump-symbols) of $ST_file
learn_code() {
    "$PRIMITIVE_DEBUG" "$ST_file" -o "$D/dbg.exe" --arena-mb "$1" --dump-code >"$D/dump" 2>"$D/derr" </dev/null || return 1
    _h=$(tr -d '\n' < "$D/dump" | wc -c | tr -d ' ')
    CODELEN=$((_h / 2))
    "$PRIMITIVE_DEBUG" "$ST_file" -o "$D/dbg.exe" --arena-mb "$1" --dump-symbols >"$D/dump" 2>"$D/derr" </dev/null || return 1
    DUMP_SYMS=$(wc -l < "$D/dump" | tr -d ' ')
    rm -f "$D/dbg.exe" "$D/dump"
    return 0
}
viol() { # <M> -> region ids the model says are exceeded
    _v=
    [ "$SRC_BYTES" -gt "$(cap_of src "$1")" ] && _v="$_v src"
    [ "$ST_syms" -gt "$(sym_live "$1")" ] && _v="$_v sym"
    _r=$((ST_strings + ST_bufrefs)); [ "$ST_order" = last ] && _r=$((_r + 1))                  # references stay pending to the end; main-last keeps the _start record too
    _f=$((ST_fwd + 1))                                                                        # forward calls pending at once, plus _start while main is open
    { [ "$_r" -gt "$(patch_recs "$1")" ] || [ "$_f" -gt "$(patch_recs "$1")" ]; } && _v="$_v patch"
    [ -n "$CODELEN" ] && [ "$CODELEN" -gt "$(cap_of code "$1")" ] && _v="$_v code"
    [ "$ST_strbytes" -gt "$(cap_of data "$1")" ] && _v="$_v data"
    echo "$_v"
}
BOUNDS_ROWS=
bounds_row() { # <case> <M> <result> <detail>
    [ -n "${SCALE_BOUNDS:-}" ] && printf '| %s | %s | %s | %s |\n' "$1" "$2" "$3" "$4" >> "$SCALE_BOUNDS"
    return 0
}

# chk <name> <label> <M> [want-rc] [nohint] : compile $ST_file at arena M and compare with the model; run a successful result.
# Sets CHK_RC. A row goes to $SCALE_TABLE when set.
chk() {
    c_n=$1; c_l=$2; c_m=$3; c_want=${4:-}; c_nohint=${5:-}
    m_compile "$ST_file" "$D/c.exe" "$c_m"
    CHK_RC=$C_RC
    c_v=$(viol "$c_m")
    c_run=-
    c_ok=1
    if [ -n "$c_want" ] && [ "$C_RC" != "$c_want" ]; then t_fail "$c_n" "exit $C_RC, documented outcome is $c_want: $(diag_line)"; c_ok=0; fi
    if [ "$c_ok" = 1 ]; then
        if [ "$C_RC" = 0 ]; then
            if [ -n "$c_v" ]; then t_fail "$c_n" "compiled although the model says exceeded:$c_v"; c_ok=0
            elif ! vt_elf_ok "$D/c.exe"; then t_fail "$c_n" "output is not an ELF64"; c_ok=0
            else
                vt_run "$D/c.exe"
                c_run=$R_RC
                if [ "$R_RC" != "$ST_exp" ]; then t_fail "$c_n" "program exit $R_RC, independently computed $ST_exp"; c_ok=0; fi
            fi
        elif [ "$C_RC" = 1 ]; then
            if [ -z "$c_v" ]; then t_fail "$c_n" "rejected although every documented limit holds: $(diag_line)"; c_ok=0
            elif [ -e "$D/c.exe" ]; then t_fail "$c_n" "an output file was created by a failed compile"; c_ok=0
            else
                c_hit=
                for c_r in $c_v; do grep -q "^\[ERR_BOOT_002\] $(region_word "$c_r")" "$D/cerr" && c_hit=$c_r; done
                if [ -z "$c_hit" ]; then t_fail "$c_n" "diagnostic names none of the exceeded regions ($c_v): $(diag_line)"; c_ok=0
                else chk_truth "$c_n" "$c_hit" "$c_m" || c_ok=0
                fi
            fi
        else
            t_fail "$c_n" "compiler exit $C_RC: $(diag_line)"; c_ok=0
        fi
    fi
    [ "$c_ok" = 1 ] && t_pass "$c_n"
    c_diag=ok
    [ "$C_RC" != 0 ] && c_diag=$(diag_line)
    if [ -n "${SCALE_TABLE:-}" ]; then
        printf '| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |\n' "$c_l" "$ST_lines" "$ST_syms" \
            "$((ST_strings + ST_bufrefs))" "$SRC_BYTES" "$c_m" "$C_RC" "$c_diag" "${CODELEN:--}" "$C_MS" "$C_RSS" "$c_run" >> "$SCALE_TABLE"
    fi
    bounds_row "$c_n" "$c_m" "exit $C_RC" "$c_diag"
    # a hint number must suffice or be absent: recompile with it and require the model's answer there too
    if [ "$c_ok" = 1 ] && [ "$C_RC" = 1 ] && [ -z "$c_nohint" ]; then
        c_k=$(sed -n 's/.*--arena-mb \([0-9][0-9]*\) \(would suffice\|enlarges it\).*/\1/p' "$D/cerr" | head -1)
        if [ -n "$c_k" ]; then
            if [ "$c_k" -le "$c_m" ] || [ "$c_k" -gt 64 ]; then t_fail "$c_n.hint" "hint --arena-mb $c_k is not a larger valid size (compiled at $c_m)"
            else
                c_kind=$(sed -n 's/.*--arena-mb [0-9][0-9]* \(would suffice\|enlarges it\).*/\1/p' "$D/cerr" | head -1)
                c_vk=$(viol "$c_k")
                case $c_kind in
                  "would suffice")
                    case " $c_vk " in *" $c_hit "*) t_fail "$c_n.hint" "claims --arena-mb $c_k would suffice but the model says $c_hit is still exceeded there" ;; *) t_pass "$c_n.hint" ;; esac ;;
                  *)
                    # "enlarges it" claims no sufficiency; still the number must be the documented one and recompiling must follow the model
                    c_exp=$(enlarge_hint "$c_hit" "$c_m")
                    [ "$c_exp" = "$c_k" ] || t_fail "$c_n.hint" "enlarge hint is $c_k, the documented rule gives '$c_exp'"
                    case " $c_vk " in *" $c_hit "*) hint_note "$c_n" "$c_k" ;; esac ;;
                esac
                chk "$c_n.at_hint$c_k" "$c_l (hint)" "$c_k" "" nohint
            fi
        fi
    fi
    rm -f "$D/c.exe"
    return 0
}
HINT_NOTES=
hint_note() { HINT_NOTES="$HINT_NOTES $1->$2"; bounds_row "$1.hint_not_sufficient" "$2" "note" "the 'enlarges it' hint does not make the program fit (no sufficiency is claimed)"; }
# chk_truth <name> <region> <M>: statements of the form "(maximum N live symbols)", "is the maximum", "source is S bytes" must be true
chk_truth() {
    ct_n=$1; ct_r=$2; ct_m=$3
    if grep -q 'maximum 32768 live symbols' "$D/cerr"; then
        if [ "$ct_m" -lt 34 ]; then t_fail "$ct_n" "message states the symbol maximum at arena $ct_m (< 34)"; return 1; fi
    fi
    if grep -q 'symbol table full (maximum' "$D/cerr" && [ "$ST_syms" -le 32768 ]; then t_fail "$ct_n" "message says the symbol maximum is reached for $ST_syms symbols"; return 1; fi
    if grep -q -- 'is the maximum' "$D/cerr" && [ "$ct_m" != 64 ]; then t_fail "$ct_n" "message says 64 is the maximum at arena $ct_m"; return 1; fi
    ct_s=$(sed -n 's/.*source is \([0-9][0-9]*\) bytes.*/\1/p' "$D/cerr" | head -1)
    if [ -n "$ct_s" ] && [ "$ct_s" != "$SRC_BYTES" ]; then t_fail "$ct_n" "message says the source is $ct_s bytes, it is $SRC_BYTES"; return 1; fi
    if [ "$ct_r" = src ] && grep -q 'would suffice' "$D/cerr"; then
        ct_k=$(sed -n 's/.*--arena-mb \([0-9][0-9]*\) would suffice.*/\1/p' "$D/cerr" | head -1)
        ct_e=$(suffice_hint "$SRC_BYTES" "$ct_m")
        if [ "$ct_k" != "$ct_e" ]; then t_fail "$ct_n" "source hint is $ct_k, the smallest sufficient arena is '$ct_e'"; return 1; fi
    fi
    return 0
}
learn_all() { # learn the code length from the first arena that compiles the program; also compare the symbol dump with the generator
    for _m in 64 48 34 17; do
        if learn_code "$_m"; then
            if [ "$DUMP_SYMS" != "$ST_syms" ]; then t_fail "$1.symbol_dump" "--dump-symbols lists $DUMP_SYMS symbols, the generator counts $ST_syms"; else t_pass "$1.symbol_dump"; fi
            return 0
        fi
    done
    CODELEN=
    return 1
}

# ------------------------------------------------------------------ group ladder: 5k..60k lines
if ! skipped ladder; then
    [ -n "${SCALE_TABLE:-}" ] && : > "$SCALE_TABLE"
    ladder() { # <label> <nf> <lines> [lp] [nb]
        l_lp=${4:-2}
        gen_prog "ladder_$1" nf="$2" lines="$3" lp="$l_lp" seed=7 || { t_fail "ladder.$1.generate" "generator failed"; return; }
        learn_all "ladder.$1"
        for m in $ARENAS; do chk "ladder.$1.arena$m" "$1" "$m"; done
        # byte-identical output across arena sizes and runs, whenever it compiles
        l_first=
        for m in $ARENAS; do
            m_compile "$ST_file" "$D/det_$m.exe" "$m"
            [ "$C_RC" = 0 ] || continue
            if [ -z "$l_first" ]; then l_first=$m; elif cmp -s "$D/det_$l_first.exe" "$D/det_$m.exe"; then :; else t_fail "ladder.$1.same_bytes" "output at --arena-mb $m differs from --arena-mb $l_first"; fi
        done
        rm -f "$D"/det_*.exe
        rm -f "$G/ladder_$1".*
    }
    ladder 5k 1000 5000
    ladder 15k 3000 15000
    ladder 30k 5000 30000
    ladder 60k 5000 60000
    # symbol-heavy variants: 5 and 6 locals per function push the live symbols over 16,384 and over 32,768
    ladder 30k_dense 5000 30000 5
    ladder 60k_dense 5000 60000 6
    if [ -n "$FULL" ]; then
        ladder 120k 8000 120000 2
        ladder 240k 12000 240000 1
    fi
fi

# ------------------------------------------------------------------ group symbols: the symbol ceilings, exactly
if ! skipped symbols; then
    sym_case() { # <M> <symbols> <want-rc>
        gen_prog "sym" nf=300 lines=2000 lp=2 seed=3 syms="$2" || { t_fail "symbols.$1.$2.generate" gen; return; }
        learn_all "symbols.$1.$2" || :
        chk "symbols.arena$1.$2" "syms$2" "$1" "$3"
        # the diagnostic's line is the offending token's line: with the padding locals at the start of main, the first symbol over the
        # ceiling is the last padding local, which sits 32 lines before the end of the file (2 closing lines + 30 call lines for 300 functions)
        if [ "$3" = 1 ] && { { [ "$2" = 16385 ] && [ "$1" = 17 ]; } || { [ "$2" = 32769 ] && [ "$1" -ge 34 ]; }; }; then
            m_compile "$ST_file" "$D/c.exe" "$1"
            sl=$(sed -n 's/.*(\([^ ()]*\):\([0-9]*\))$/\2/p' "$D/cerr" | head -1)
            [ "$sl" = $((ST_lines - 32)) ] && t_pass "symbols.arena$1.$2.diagnostic_line" || t_fail "symbols.arena$1.$2.diagnostic_line" "line $sl, want $((ST_lines - 32))"
        fi
    }
    sym_case 17 16384 0
    sym_case 17 16385 1
    sym_case 17 32768 1
    sym_case 17 32769 1
    for m in 34 48 64; do
        sym_case $m 32768 0
        sym_case $m 32769 1
    done
    sym_case 34 16385 0
    rm -f "$G"/sym.*
fi

# ------------------------------------------------------------------ group patch: string and buffer references share the patch table
if ! skipped patch; then
    patch_case() { # <M> <N string + buffer references> <want-rc> <order>
        p_lines=$(($2 / 6 + 1100))
        gen_prog "patch" nf=1000 lines="$p_lines" lp=1 seed=5 fixups="$2" order="$4" || { t_fail "patch.$1.$2.generate" gen; return; }
        [ $((ST_strings + ST_bufrefs)) = "$2" ] || t_fail "patch.$1.$2.$4.generator" "generator made $((ST_strings + ST_bufrefs)) references, wanted $2"
        chk "patch.arena$1.$2.$4" "refs$2/$4" "$1" "$3"
    }
    for m in $BARENAS; do
        rc=$(patch_recs $m)
        # main last: the _start call to main is pending until the end, so cap - 1 references fit (README: 65,535 at 17 MiB)
        patch_case "$m" $((rc - 1)) 0 last
        patch_case "$m" "$rc" 1 last
        # main first: main is finished before the first reference, the _start record is free again, so cap references fit
        patch_case "$m" "$rc" 0 first
        patch_case "$m" $((rc + 1)) 1 first
    done
    patch_case 17 1100 0 first
    patch_case 17 65000 0 last
    rm -f "$G"/patch.*
fi

# ------------------------------------------------------------------ group source: 4 MiB * N / 17 with a real large program
if ! skipped source; then
    # a real program of about 4 MiB: calibrate the line count, then pad with one trailing comment to exact byte counts
    sg() { gen_prog "srcbase" nf=4000 lines="$1" lp=2 seed=11 sd=20 bd=10; }
    sg 100000 || t_fail source.generate gen
    sg $((100000 * 4190000 / SRC_BYTES)) || t_fail source.generate gen
    BASE=$G/srcbase.vtra
    BASE_BYTES=$SRC_BYTES
    if [ "$BASE_BYTES" -gt 4194303 ]; then t_fail source.calibrate "base program is $BASE_BYTES bytes"; fi
    learn_all source.base
    src_case() { # <M> <size> <want>
        cp "$BASE" "$G/srcpad.vtra"
        { printf '#'; head -c $(($2 - BASE_BYTES - 1)) /dev/zero | tr '\0' x; } >> "$G/srcpad.vtra"
        ST_file=$G/srcpad.vtra
        SRC_BYTES=$(wc -c < "$ST_file" | tr -d ' ')
        [ "$SRC_BYTES" = "$2" ] || t_fail "source.pad.$2" "padded to $SRC_BYTES, wanted $2"
        chk "source.arena$1.$2" "src$2" "$1" "$3"
        rm -f "$G/srcpad.vtra"
    }
    ST_file=$BASE; SRC_BYTES=$BASE_BYTES
    chk source.base.arena17 "src_base" 17 0
    for m in $BARENAS; do
        c=$(cap_of src "$m")
        src_case "$m" $((c - 1)) 0
        src_case "$m" "$c" 0
        src_case "$m" $((c + 1)) 1
    done
    src_case 17 $((2 * 4194304)) 1
    rm -f "$G"/srcbase.* "$G"/srcpad.vtra
fi

# ------------------------------------------------------------------ group code: 8 MiB * N / 17, found exactly with a model of the code size
if ! skipped code; then
    mk_chain() { # <file> <terms> : x<-x+1+1+...; as 100 terms per statement (the last statement may be shorter); exit status = terms % 256
        awk -v n="$2" 'BEGIN{ print "$fn:\"main\"() -> int64 {"; print "    $var: int64 x <- 0;"
            line = "    x<-x"; for (j = 0; j < 100; j++) line = line "+1"; line = line ";"
            full = int(n / 100); for (i = 0; i < full; i++) print line
            rest = n - full * 100; if (rest > 0) { l = "    x<-x"; for (j = 0; j < rest; j++) l = l "+1"; print l ";" }
            print "    $ret x % 256;\n}" }' > "$1"
    }
    code_len() { # <terms> -> code bytes with the debug binary at arena 64
        mk_chain "$G/chain.vtra" "$1"
        "$PRIMITIVE_DEBUG" "$G/chain.vtra" -o "$D/chain.exe" --arena-mb 64 --dump-code 2>/dev/null </dev/null | tr -d '\n' | wc -c | awk '{ print $1 / 2 }'
        rm -f "$D/chain.exe"
    }
    c2=$(code_len 3000); c1=$(code_len 1000)
    stm=$(((c2 - c1) / 20))                                   # bytes of one full statement of 100 terms
    c3=$(code_len 3001); c4=$(code_len 3002)
    tb=$((c4 - c3))                                           # bytes per extra term
    ov=$((c3 - c2 - tb))                                      # bytes a statement costs besides its terms
    ca=$((c2 - 30 * stm))                                     # prelude, main frame, final return
    if [ $((stm * 20)) != $((c2 - c1)) ] || [ $((100 * tb + ov)) != "$stm" ]; then t_fail code.linear "code size model does not fit ($c1 $c2 $c3 $c4)"; fi
    bounds_row "code.model" - "info" "$tb bytes per +1 term, $ov per statement, $ca fixed"
    for m in $BARENAS; do
        cp_=$(cap_of code "$m")
        k=$(((cp_ - ca) / stm)); left=$((cp_ - ca - k * stm))
        r=0; [ "$left" -ge $((ov + tb)) ] && r=$(((left - ov) / tb))
        nmax=$((k * 100 + r))
        mk_chain "$G/chain.vtra" "$nmax"
        m_compile "$G/chain.vtra" "$D/chain.exe" "$m"
        if [ "$C_RC" = 0 ]; then
            vt_run "$D/chain.exe"
            if [ "$R_RC" = $((nmax % 256)) ]; then t_pass "code.arena$m.max_terms"; else t_fail "code.arena$m.max_terms" "run exit $R_RC, want $((nmax % 256))"; fi
        else t_fail "code.arena$m.max_terms" "$nmax terms (model: code $((ca + k * stm + (r > 0 ? ov + r * tb : 0))) of $cp_ bytes) rejected: $(diag_line)"; fi
        mk_chain "$G/chain.vtra" $((nmax + 1))
        m_compile "$G/chain.vtra" "$D/chain.exe" "$m"
        if [ "$C_RC" = 1 ] && grep -q '^\[ERR_BOOT_002\] code buffer full' "$D/cerr"; then t_pass "code.arena$m.one_more_term_rejected"
        else t_fail "code.arena$m.one_more_term_rejected" "$((nmax + 1)) terms: exit $C_RC $(diag_line)"; fi
        bounds_row "code.arena$m.max_terms" "$m" "$nmax terms" "region $cp_ bytes; model code at the limit $((ca + k * stm + (r > 0 ? ov + r * tb : 0)))"
        rm -f "$D/chain.exe" "$G/chain.vtra"
    done
fi

# ------------------------------------------------------------------ group data: 2 MiB * N / 17 of string literals, bisected exactly
if ! skipped data; then
    mk_lit() { awk -v n="$2" 'BEGIN{ printf "$fn:\"main\"() -> int64 { $ret load_u8(\""; for (i = 0; i < n; i++) printf "A"; print "\") % 256; }" }' > "$1"; }
    for m in $BARENAS; do
        cp_=$(cap_of data "$m")
        lo=0; hi=$((cp_ + 16))                                  # lo compiles, hi does not
        mk_lit "$G/lit.vtra" "$hi"; m_compile "$G/lit.vtra" "$D/lit.exe" "$m"
        [ "$C_RC" = 1 ] || { t_fail "data.arena$m.upper" "a literal of $hi bytes compiled (data region is $cp_)"; continue; }
        grep -q '^\[ERR_BOOT_002\] data buffer full' "$D/cerr" || t_fail "data.arena$m.message" "$(diag_line)"
        while [ $((hi - lo)) -gt 1 ]; do
            mid=$(((lo + hi) / 2))
            mk_lit "$G/lit.vtra" "$mid"; m_compile "$G/lit.vtra" "$D/lit.exe" "$m"
            if [ "$C_RC" = 0 ]; then lo=$mid; else hi=$mid; fi
        done
        used=$((lo + 1))                                        # the literal plus its NUL
        slack=$((cp_ - used))
        mk_lit "$G/lit.vtra" "$lo"; m_compile "$G/lit.vtra" "$D/lit.exe" "$m"
        vt_run "$D/lit.exe"
        [ "$R_RC" = 65 ] && t_pass "data.arena$m.runs" || t_fail "data.arena$m.runs" "exit $R_RC, want 65"
        bounds_row "data.arena$m.max_literal" "$m" "$lo bytes + NUL" "region $cp_ bytes, unused at the limit: $slack"
        if [ "$slack" -lt 0 ]; then t_fail "data.arena$m.limit" "a literal using $used bytes compiled in a $cp_ byte data region"
        elif [ "$slack" -gt 4096 ]; then t_fail "data.arena$m.limit" "limit reached $slack bytes below the documented region size $cp_"
        else t_pass "data.arena$m.limit"; fi
        rm -f "$D/lit.exe" "$G/lit.vtra"
    done
fi

# ------------------------------------------------------------------ group ulimit: address-space limit versus the arena
if ! skipped ulimit; then
    printf '$fn:"main"() -> int64 { $ret 9; }\n' > "$G/tiny.vtra"
    ul_try() { # <KiB> <M> : C_RC; the failure must always be clean
        timeout 20 sh -c 'ulimit -v "$1"; shift; exec "$@"' sh "$1" "$PRIMITIVE" "$G/tiny.vtra" -o "$D/ul.exe" --arena-mb "$2" >"$D/cout" 2>"$D/cerr" </dev/null
        C_RC=$?
    }
    for m in $BARENAS; do
        tot=$(arena_total "$m"); tkb=$((tot / 1024))
        lo=$((tkb - 1024)); hi=$((tkb + 4096))
        rm -f "$D/ul.exe"; ul_try $lo "$m"
        if [ "$C_RC" = 1 ] && grep -q '^\[ERR_BOOT_00[0-9]\] ' "$D/cerr" && [ ! -e "$D/ul.exe" ]; then t_pass "ulimit.arena$m.below_is_clean"
        else t_fail "ulimit.arena$m.below_is_clean" "ulimit -v $lo KiB: exit $C_RC $(diag_line)"; fi
        ul_try $hi "$m"
        if [ "$C_RC" != 0 ]; then t_fail "ulimit.arena$m.above_works" "ulimit -v $hi KiB (arena $tkb KiB + 4 MiB): exit $C_RC $(diag_line)"; continue; fi
        while [ $((hi - lo)) -gt 1 ]; do
            mid=$(((lo + hi) / 2)); rm -f "$D/ul.exe"; ul_try $mid "$m"
            if [ "$C_RC" = 0 ]; then hi=$mid; else
                if [ "$C_RC" != 1 ] || ! grep -q '^\[ERR_BOOT_00[0-9]\] ' "$D/cerr"; then t_fail "ulimit.arena$m.clean_at_$mid" "exit $C_RC $(diag_line)"; fi
                lo=$mid
            fi
        done
        extra=$((hi - tkb))
        bounds_row "ulimit.arena$m.minimum" "$m" "$hi KiB" "arena $tkb KiB, binary + stack $extra KiB"
        if [ "$extra" -lt 0 ]; then t_fail "ulimit.arena$m.minimum" "compiled with less address space ($hi KiB) than the arena ($tkb KiB)"
        elif [ "$extra" -gt 2048 ]; then t_fail "ulimit.arena$m.minimum" "needs $extra KiB beyond the arena (> 2 MiB)"
        else t_pass "ulimit.arena$m.minimum"; fi
        ul_try $hi "$m"
        [ -x "$D/ul.exe" ] && { vt_run "$D/ul.exe"; [ "$R_RC" = 9 ] && t_pass "ulimit.arena$m.output_runs" || t_fail "ulimit.arena$m.output_runs" "exit $R_RC"; }
        rm -f "$D/ul.exe"
    done
    # a real large program under a tight limit: just above the arena it compiles, just below it fails cleanly
    gen_prog "ulbig" nf=3000 lines=15000 lp=2 seed=7
    m=34; tkb=$(($(arena_total $m) / 1024))
    ul_big() { timeout 30 sh -c 'ulimit -v "$1"; shift; exec "$@"' sh "$1" "$PRIMITIVE" "$ST_file" -o "$D/ul.exe" --arena-mb $m >"$D/cout" 2>"$D/cerr" </dev/null; C_RC=$?; }
    ul_big $((tkb + 2048))
    if [ "$C_RC" = 0 ]; then vt_run "$D/ul.exe"; [ "$R_RC" = "$ST_exp" ] && t_pass ulimit.big_program_fits || t_fail ulimit.big_program_fits "run exit $R_RC, want $ST_exp"
    else t_fail ulimit.big_program_fits "exit $C_RC $(diag_line)"; fi
    rm -f "$D/ul.exe"
    ul_big $((tkb - 1024))
    if [ "$C_RC" = 1 ] && grep -q '^\[ERR_BOOT_00[0-9]\] ' "$D/cerr"; then t_pass ulimit.big_program_below_is_clean; else t_fail ulimit.big_program_below_is_clean "exit $C_RC $(diag_line)"; fi
    rm -f "$D/ul.exe" "$G"/ulbig.* "$G/tiny.vtra"
fi

# ------------------------------------------------------------------ group seeds: varied shapes (locals per function crossing the 8-bit and 32-bit frame displacement boundaries)
if ! skipped seeds; then
    n=1
    while [ "$n" -le "$([ -n "$FULL" ] && echo 40 || echo 14)" ]; do
        lp=$((1 + (n * 53) % 220)); nf=$((15000 / (lp + 1))); [ "$nf" -gt 400 ] && nf=400; [ "$nf" -lt 20 ] && nf=20
        gen_prog "seed" seed="$n" nf="$nf" lines=$((nf * (6 + n % 9))) lp="$lp" nb=$((1 + n * 7 % 90)) sd=$((10 + n * 13 % 70)) bd=$((10 + n * 17 % 50)) order=$([ $((n % 2)) = 0 ] && echo first || echo last) \
            || { t_fail "seeds.$n.generate" gen; n=$((n + 1)); continue; }
        learn_all "seeds.$n"
        chk "seeds.$n.arena17" "seed$n" 17
        chk "seeds.$n.arena64" "seed$n" 64
        rm -f "$G"/seed.*
        n=$((n + 1))
    done
fi

# ------------------------------------------------------------------ group nesting: very deep expressions end in a diagnostic, never in a crash
if ! skipped nesting; then
    mk_parens() { awk -v n="$2" 'BEGIN{ printf "$fn:\"main\"() -> int64 { $ret "; for (i = 0; i < n; i++) printf "("; printf "5"; for (i = 0; i < n; i++) printf " + 1)"; print "; }" }' > "$1"; }
    mk_parens "$G/par.vtra" 1000; m_compile "$G/par.vtra" "$D/par.exe" 17
    if [ "$C_RC" = 0 ]; then vt_run "$D/par.exe"; [ "$R_RC" = $((1005 % 256)) ] && t_pass nesting.parens_1000 || t_fail nesting.parens_1000 "run exit $R_RC"; else t_fail nesting.parens_1000 "$(diag_line)"; fi
    for n in 100000 1000000; do
        mk_parens "$G/par.vtra" $n; rm -f "$D/par.exe"; m_compile "$G/par.vtra" "$D/par.exe" 64
        if [ "$C_RC" = 1 ] && grep -q '^\[ERR_BOOT_002\] nesting too deep' "$D/cerr" && [ ! -e "$D/par.exe" ]; then t_pass "nesting.parens_$n"; else t_fail "nesting.parens_$n" "exit $C_RC $(diag_line)"; fi
    done
    rm -f "$G/par.vtra" "$D/par.exe"
fi

# ------------------------------------------------------------------ group meta: the harness itself must notice a wrong expectation
if ! skipped meta; then
    gen_prog "meta" nf=200 lines=1500 lp=2 seed=1
    keep_p=$T_PASS; keep_f=$T_FAIL; keep_t=${SCALE_TABLE:-}; keep_b=${SCALE_BOUNDS:-}; SCALE_TABLE=; SCALE_BOUNDS=
    good=$ST_exp; ST_exp=$(((good + 1) % 256))
    { chk meta.wrong_exit_status m 17; } >/dev/null 2>&1
    wrong_status_caught=$((T_FAIL - keep_f))
    ST_exp=$good; keep_f2=$T_FAIL
    { chk meta.wrong_documented_outcome m 17 1; } >/dev/null 2>&1
    wrong_outcome_caught=$((T_FAIL - keep_f2))
    T_PASS=$keep_p; T_FAIL=$keep_f; SCALE_TABLE=$keep_t; SCALE_BOUNDS=$keep_b
    [ "$wrong_status_caught" = 1 ] && t_pass meta.wrong_exit_status_fails || t_fail meta.wrong_exit_status_fails "a wrong expected exit status was accepted"
    [ "$wrong_outcome_caught" -ge 1 ] && t_pass meta.wrong_outcome_fails || t_fail meta.wrong_outcome_fails "a wrong documented outcome was accepted"
    rm -f "$G"/meta.*
fi

# ------------------------------------------------------------------ group determinism: the same input twice, byte-identical output and diagnostics
if ! skipped determinism; then
    gen_prog "det" nf=2000 lines=10000 lp=2 seed=9
    m_compile "$ST_file" "$D/d1.exe" 17; r1=$C_RC
    m_compile "$ST_file" "$D/d2.exe" 17; r2=$C_RC
    if [ "$r1" = 0 ] && [ "$r2" = 0 ] && cmp -s "$D/d1.exe" "$D/d2.exe"; then t_pass determinism.same_output; else t_fail determinism.same_output "exit $r1/$r2 or outputs differ"; fi
    gen_prog "det2" nf=2000 lines=10000 lp=2 seed=9
    cmp -s "$G/det.vtra" "$G/det2.vtra" && t_pass determinism.generator || t_fail determinism.generator "the generator output changed between runs"
    rm -f "$D/d1.exe" "$D/d2.exe" "$G"/det.* "$G"/det2.*
fi

[ -n "$HINT_NOTES" ] && echo "NOTE scale: 'enlarges it' hints that do not make the program fit (documented: no sufficiency is claimed):$HINT_NOTES"
t_summary
