#!/bin/sh
# lib.sh : assert helpers shared by every tests/platform/vvm/interpreter/<layer>/run.sh   (POSIX sh + coreutils + awk + binutils only)
# Usage in a layer script:   HERE=$(cd "$(dirname "$0")" && pwd); . "$HERE/../lib.sh"; t_init <layer>; ...; t_summary
# Environment (set by tests/platform/vvm/interpreter/run.sh, or built on demand by t_need_tools):
#   PRIMITIVE = the primitive compiler (release), VMTOOL = the interpreter tool (platform/vvm/interpreter/build.sh), TMPDIR = scratch root.
# Output contract: one line per failure ("FAIL <layer>/<case>: <detail>"), skips as "SKIP ...", PASS lines only with T_VERBOSE=1.

T_PASS=0
T_FAIL=0
T_SKIP=0

# t_init <layer>: names the layer, creates a private scratch dir ($T_DIR, removed on exit), builds missing tools.
t_init() {
    T_LAYER=$1
    T_LIB_DIR=$(cd "$HERE/.." && pwd)                # layer scripts set HERE=their own directory
    T_ROOT=${VETRA_ROOT:-$(cd "$T_LIB_DIR/../../../.." && pwd)}   # the vetra directory (VETRA_ROOT overrides it, used by the selfcheck layer)
    T_ENGINE=$T_ROOT/platform/vvm/interpreter
    ASM="sh $T_ENGINE/tools/assemble.sh"
    case ${TMPDIR:-} in "") TMPDIR=/tmp ;; esac
    mkdir -p "$TMPDIR" || exit 99
    T_DIR=$(mktemp -d "$TMPDIR/vmt-$T_LAYER.XXXXXX") || exit 99
    export TMPDIR
    trap 't_cleanup' EXIT
    cd "$T_DIR" || exit 99                          # every program runs inside the private scratch directory, never in the tree
    trap 'exit 130' INT TERM
    t_need_tools
}

t_cleanup() {
    [ -n "${T_DIR:-}" ] && rm -rf "$T_DIR"
    return 0
}

# t_need_tools: ensure PRIMITIVE and VMTOOL exist; build the missing ones into $T_DIR/build.
t_need_tools() {
    if [ -z "${PRIMITIVE:-}" ]; then
        PRIMITIVE=$(sh "$T_ROOT/platform/vdk/seed/build.sh" release "$T_DIR/build") || { echo "FAIL $T_LAYER: cannot build the primitive compiler"; exit 99; }
    fi
    if [ -z "${VMTOOL:-}" ]; then
        VMTOOL=$(PRIMITIVE=$PRIMITIVE sh "$T_ENGINE/build.sh" "$T_DIR/build") || { echo "FAIL $T_LAYER: cannot build vmtool"; exit 99; }
    fi
    export PRIMITIVE VMTOOL
}

t_pass() { T_PASS=$((T_PASS + 1)); [ -n "${T_VERBOSE:-}" ] && echo "PASS $T_LAYER/$1"; return 0; }
t_fail() { T_FAIL=$((T_FAIL + 1)); echo "FAIL $T_LAYER/$1${2:+: $2}"; return 0; }
t_skip() { T_SKIP=$((T_SKIP + 1)); echo "SKIP $T_LAYER/$1${2:+: $2}"; return 0; }

# t_asm <src.vasm> <out.vmar>: assemble; on failure records the message in $T_DIR/aerr and returns 1
t_asm() {
    $ASM "$1" "$2" >"$T_DIR/aout" 2>"$T_DIR/aerr" </dev/null
}

# t_exec <cmd> [args...]: run under a time limit, capture stdout -> $T_DIR/out, stderr -> $T_DIR/err, status -> $T_RC
t_exec() {
    timeout "${T_TIMEOUT:-30}" "$@" >"$T_DIR/out" 2>"$T_DIR/err" </dev/null
    T_RC=$?
    return 0
}

# t_exec_in <stdin file> <dir> <cmd> [args...]: like t_exec with a stdin file and a working directory
t_exec_in() {
    _in=$1; _d=$2; shift 2
    ( cd "$_d" && timeout "${T_TIMEOUT:-30}" "$@" ) >"$T_DIR/out" 2>"$T_DIR/err" <"$_in"
    T_RC=$?
    return 0
}

t_assert_eq() { if [ "$2" = "$3" ]; then t_pass "$1"; else t_fail "$1" "got '$2', want '$3'"; fi; }
t_assert_cmp() { if cmp -s "$2" "$3"; then t_pass "$1"; else t_fail "$1" "files differ: $2 $3 ($(cmp "$2" "$3" 2>&1 | head -1))"; fi; }
t_assert_rc() {
    if [ "$T_RC" = "$2" ]; then t_pass "$1"; else t_fail "$1" "exit status $T_RC, want $2 (stderr: $(head -c 200 "$T_DIR/err" | tr '\n' '|'))"; fi
}

# t_summary: print the layer line, return 0 only if nothing failed and at least one check ran
t_summary() {
    echo "$T_LAYER: $T_PASS passed, $T_FAIL failed, $T_SKIP skipped"
    [ "$T_FAIL" -eq 0 ] && [ "$T_PASS" -gt 0 ]
}


# t_hexbytes <hex>: writes the bytes of a hex string (even number of digits) to standard output
t_hexbytes() {
    LC_ALL=C awk -v h="$1" 'BEGIN { for (i = 1; i <= length(h); i += 2) { v = 0; for (j = 0; j < 2; j++) v = v * 16 + index("0123456789abcdef", tolower(substr(h, i + j, 1))) - 1; printf "%c", v } }'
}

# t_patch <file> <patch file>: edits a container in place. Lines: "set <decimal offset> <hex bytes>", "truncate <size>", "rehash" (re-computes the
# checksums with vmtool), "#" comments. Returns 1 on a malformed line.
t_patch() {
    while read -r _op _a _b; do
        case $_op in
            set) t_hexbytes "$_b" | dd of="$1" bs=1 seek="$_a" conv=notrunc 2>/dev/null ;;
            truncate) dd if="$1" of="$1.tmp" bs=1 count="$_a" 2>/dev/null; mv "$1.tmp" "$1" ;;
            rehash) "$VMTOOL" rehash "$1" "$1.tmp" >/dev/null 2>&1 || return 1; mv "$1.tmp" "$1" ;;
            ""|"#"*) ;;
            *) return 1 ;;
        esac
    done < "$2"
    return 0
}
