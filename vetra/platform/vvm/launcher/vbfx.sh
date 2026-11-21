#!/bin/sh
# vbfx.sh [flags] MODULE [-- program arguments] : launcher of the VBF executor (docs/platform/vvm/37). Resolves the execution mode once and runs the program in that mode.
#   interpret and tiered   the interpreter driver ($VBFX_DRIVER) runs the module in this process tree
#   native                 the whole module is lowered ahead of time ($VBFX_LOWER with the dictionary of the target) into one ELF kept in the native cache (keyed by the core hash) and run directly:
#                          no interpreter runs
# VBFX_DRIVER_CORE (optional): the driver built without the float math module; used when it can load the module.
# --debug=SCRIPT   run under the debugger of platform/vvm/debugger/executor (doc 39): the script (a text file of commands) is read by the driver ($VBFX_DRIVER must be the driver that carries the debugger),
#                  the transcript goes to standard output; debug flags exclude native (status 2, ERR_VBFX_NATIVE_NO_DEBUG) and `auto` resolves to interpret; the script must exist (status 2 otherwise)
# Flags handled here: --exec-mode=M --native-cache=DIR --native-build=on|off --exec-fallback=on|off --bindings=FILE --diag; every flag is also given to the driver (which resolves the mode with the same
# policy, flags, environment VVM_EXEC_MODE VVM_EXEC_POLICY and the module fields). Environment: VBFX_DRIVER (driver binary), VBFX_LOWER (lower_file binary), VETRA_CACHE_DIR, TARGET (kit directory name, default
# x86_64_linux_gnu), DICT_DIR, VBFX_TMP (scratch directory, default $TMPDIR or /root/.tmp).
# Status: the entry result of the program; 2 flag refusal; 66 ERR_VBFX_NO_NATIVE_IMAGE; 120 load refusal; with a failed explicit native build and --exec-fallback=off the status 2.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
DRIVER=${VBFX_DRIVER:?VBFX_DRIVER is not set}
DD=${DICT_DIR:-$VETRA/platform/vdk/dictionary}
. "$VETRA/platform/vdk/tools/dictionary/target_path.sh"
TARGET=${TARGET:-x86_64_linux_gnu}
export VBFX_DICT_DIR=${VBFX_DICT_DIR:-$DD}
CACHE=${VETRA_CACHE_DIR:+$VETRA_CACHE_DIR/native}
BUILD=on; FALLBACK=on; BIND=; DIAG=0; MODULE=; EXPLICIT=0; MODEARG=
ARGS=; PROG=
while [ "$#" -gt 0 ]; do
    case $1 in
        --) shift; PROG=$*; break ;;
        --native-cache=*) CACHE=${1#*=}; ARGS="$ARGS $1" ;;
        --native-build=*) BUILD=${1#*=}; ARGS="$ARGS $1" ;;
        --exec-fallback=*) FALLBACK=${1#*=}; ARGS="$ARGS $1" ;;
        --bindings=*) BIND=${1#*=}; ARGS="$ARGS $1" ;;
        --diag) DIAG=1; ARGS="$ARGS $1" ;;
        --debug=*) DEBUGGING=1; [ -r "${1#*=}" ] || { echo "vbfx.sh: no such debug script: ${1#*=}" >&2; exit 2; }; ARGS="$ARGS $1" ;;
        --exec-mode=*) MODEARG=$1; [ "${1#*=}" = native ] && EXPLICIT=1 ;;
        --exec-mode) MODEARG="--exec-mode=$2"; [ "$2" = native ] && EXPLICIT=1; shift ;;
        -*) ARGS="$ARGS $1" ;;
        *) MODULE=$1 ;;
    esac
    shift
done
[ -n "$MODULE" ] || { echo "vbfx.sh: no module" >&2; exit 2; }
[ "${VVM_EXEC_MODE:-}" = native ] && [ -z "$MODEARG" ] && EXPLICIT=1
T=$(mktemp -d "${VBFX_TMP:-${TMPDIR:-/root/.tmp}}/vbfx.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
# 1 the mode, resolved by the driver (standard output: the mode word)
MODE=$("$DRIVER" $ARGS $MODEARG --resolve-only "$MODULE" 2> "$T/res"); RC=$?
[ "$RC" = 0 ] || { cat "$T/res" >&2; exit "$RC"; }
if [ "$MODE" != native ]; then
    # the core driver (no float math module) runs a module that needs none; the probe loads and decodes without running, and a float math operation sends the module to the float driver
    if [ -z "${DEBUGGING:-}" ] && [ -n "${VBFX_DRIVER_CORE:-}" ] && "$VBFX_DRIVER_CORE" $ARGS $MODEARG --resolve-only "$MODULE" > /dev/null 2>&1; then DRIVER=$VBFX_DRIVER_CORE; fi
    exec "$DRIVER" $ARGS $MODEARG "$MODULE" ${PROG:+-- $PROG}
fi
# 2 native: cache lookup, ahead of time build, run
[ "$DIAG" = 1 ] && cat "$T/res" >&2
[ -n "$CACHE" ] || CACHE=${TMPDIR:-/root/.tmp}/vbfx-native
KEY=$("$DRIVER" $ARGS --print-key "$MODULE") || exit 120
ELF=$CACHE/$KEY.$TARGET.elf
if [ ! -x "$ELF" ]; then
    if [ "$BUILD" = off ]; then echo "vbfx: ERR_VBFX_NO_NATIVE_IMAGE" >&2; exit 66; fi
    mkdir -p "$CACHE" || exit 2
    "$DRIVER" $ARGS --print-listing "$MODULE" > "$T/list" || exit 120
    [ -n "$BIND" ] || BIND=/dev/null
    case $TARGET in aarch64*) ARCH=1 ;; riscv64*) ARCH=2 ;; *) ARCH=0 ;; esac
    { cat "$BIND" 2>/dev/null; echo "arch $ARCH"; } > "$T/bind"
    { printf 'LW %s %s %s %s\n' "$(wc -c < "$DD/catalog.table")" "$(wc -c < "$DD/$(target_path "$TARGET")/dictionary.table")" "$(wc -c < "$T/bind")" "$(wc -c < "$T/list")"
      cat "$DD/catalog.table" "$DD/$(target_path "$TARGET")/dictionary.table" "$T/bind" "$T/list"; } > "$T/in"
    if "${VBFX_LOWER:?VBFX_LOWER is not set}" < "$T/in" > "$T/elf" 2> "$T/lerr"; then
        chmod +x "$T/elf"; mv "$T/elf" "$ELF"
    else
        CODE=$(cut -d' ' -f2 "$T/lerr" | head -n 1)
        if [ "$EXPLICIT" = 1 ] && [ "$FALLBACK" = off ]; then cat "$T/lerr" >&2; exit 2; fi
        echo "exec_mode=tiered fallback=tiered reason=lowering $CODE" >&2
        exec "$DRIVER" $ARGS --exec-mode=tiered "$MODULE" ${PROG:+-- $PROG}
    fi
fi
exec "$ELF" $PROG
