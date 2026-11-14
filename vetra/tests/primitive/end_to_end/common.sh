#!/bin/sh
# common.sh : helpers shared by the end_to_end, arith, limits, determinism, selfhost and fuzz layers (sourced after ../lib.sh).
# POSIX sh + coreutils only.
#   vt_compile <src> <out> [primitive options...]   -> C_RC (exit status of primitive), stderr in $T_DIR/cerr; timeout 20
#   vt_run <exe> [args...]                       -> R_RC, stdout $T_DIR/rout, stderr $T_DIR/rerr
#        runs in a fresh private directory $T_DIR/w.N, under `timeout 5` and `ulimit -v 1048576`; stdin from $VT_STDIN
#        (default /dev/null); files in $VT_FILES (space separated paths) are copied into the work directory first.
#   vt_elf_ok <file>                             -> 0 if `readelf -h` parses it as an ELF64 executable
VT_N=0
vt_compile() {
    _s=$1; _o=$2; shift 2
    timeout 20 "$PRIMITIVE" "$_s" -o "$_o" "$@" >"$T_DIR/cout" 2>"$T_DIR/cerr" </dev/null
    C_RC=$?
    return 0
}
vt_run() {
    _x=$1; shift
    VT_N=$((VT_N + 1))
    _w=$T_DIR/w.$VT_N
    mkdir -p "$_w"
    for _f in ${VT_FILES:-}; do cp "$_f" "$_w/"; done
    case $_x in /*) ;; *) _x=$PWD/$_x ;; esac
    ( cd "$_w" && ulimit -v 1048576 && ulimit -f 262144 && exec timeout 5 "$_x" "$@" ) \
        <"${VT_STDIN:-/dev/null}" >"$T_DIR/rout" 2>"$T_DIR/rerr"
    R_RC=$?
    rm -rf "$_w"
    return 0
}
vt_elf_ok() { readelf -h "$1" 2>/dev/null | grep -q 'ELF64' ; }
