#!/bin/sh
# resolve.sh FILE : write the unit stream of FILE for the converter (driver cv_convert_stream): the units visible through its `$import:` lines, each followed by a line
# "#unit_break", then FILE itself. Import forms: `$root::a::b` (root alias), relative `./x` `../x` `x`, a file x.vtra, a package directory x/vpi.vtra (its `$module:` children
# and the units of the imports of its facade, recursively), a trailing symbol tail (the longest existing prefix names the unit). Root aliases: env VETRA_ROOTS "name=dir ...",
# else the `--root name=dir` flags of the nearest build_unit.sh above FILE (variables VETRA and HERE are expanded), else the default roots below.
# VETRA_CLOSURE=1: the whole import closure in post-order (every unit after the units it imports), for program mode (closure.sh).
# VETRA_LIST=1: write the unit paths instead of the stream (program census: programs.sh).
# VETRA_FLAT=1: the closure as ONE source (link unit: declarations of $import, $module, $export, $reexport, $lang removed, units in post-order); the converter then holds one global namespace.
FILE=$1
V=$(cd "$(dirname "$0")/../../../.." && pwd)
DEF="fe=$V/platform/vdk/frontend vbf=$V/platform/vbf sc=$V/std/core bt=$V/platform/vdk/lib tk=$V/tests/stdlib/support_text vk=$V/platform/vdk vm=$V/platform/vvm vvm=$V/platform/vvm en=$V/engines cr=$V/std/crypto sf=$V/std/file sn=$V/std/net sm=$V/std/math sd=$V/std/devtools sb=$V/std/backend sl=$V/std/loom stdlib=$V/std/core sup=$V/tests/stdlib/support_runtime ck=$V/tests/stdlib/support_crypto ec=$V/engine_controls vr=$V/platform/vre be=$V/platform/vdk/backends vc=$V/platform/vc vdk=$V/platform/vdk sg=$V/std/graphs sk=$V/std/cache dcv=$V/platform/dcvbf ed=$V/engines/database"
roots_of_script() {
    d=$(cd "$(dirname "$1")" && pwd)
    while [ "$d" != "/" ] && [ "$d" != "$V/.." ]; do
        for sc in "$d"/build_unit.sh "$d"/*.sh; do
            [ -f "$sc" ] && grep -q -- '--root [a-z_]*=' "$sc" || continue
            case $sc in */build_unit.sh) ;; *) grep -q boot_vpi "$sc" || continue;; esac
            grep -o -- '--root [a-z_]*=[^ ]*' "$sc" | sed 's/^--root //; s/=/ /; s/\${[A-Za-z_]*:-\([^}]*\)}/\1/' | while read -r n v; do
                v=$(printf '%s' "$v" | tr -d '"')
                case $v in '$VETRA'*) v=$V${v#\$VETRA};; '$HERE'*) v=$d${v#\$HERE};; '$'*|'<'*) continue;; /*) ;; *) v=$d/$v;; esac
                [ -d "$v" ] && printf '%s=%s ' "$n" "$(cd "$v" && pwd)"
            done
        done
        [ -f "$d/build_unit.sh" ] && return
        d=$(dirname "$d")
    done
}
ROOTS=${VETRA_ROOTS:-"$(roots_of_script "$FILE") $DEF"}
SEEN=$(mktemp "${TMPDIR:-/tmp}/resolve.XXXXXX") || exit 99
trap 'rm -f "$SEEN"' EXIT
echo "$FILE" > "$SEEN"
imports_of() { sed -n 's/^[ 	]*\([$]pub \)\{0,1\}[$]import:[ 	]*\([^;]*\);.*/\2/p' "$1"; }
# spec BASE -> unit paths, one per line (a unit file, or a package directory marked "D ")
resolve_spec() {
    spec=$1; base=$2
    case $spec in
        '$'*) r=${spec#\$}; nm=${r%%::*}; rest=; case $r in *::*) rest=$(printf '%s' "${r#*::}" | sed 's|::|/|g');; esac
              dir=; for kv in $ROOTS; do [ "${kv%%=*}" = "$nm" ] && { dir=${kv#*=}; break; }; done
              [ -n "$dir" ] || return; p=$dir; [ -n "$rest" ] && p=$dir/$rest;;
        *) p=$base/$spec;;
    esac
    p=$(printf '%s' "$p" | sed ':a; s|/\./|/|g; s|/[^/][^/]*/\.\./|/|; ta')
    while :; do
        if [ -f "$p.vtra" ]; then echo "$p.vtra"; return; fi
        if [ -f "$p/vpi.vtra" ]; then echo "D $p"; return; fi
        case $p in */*) p=${p%/*};; *) return;; esac
        [ "$p" = "$V" ] && return
    done
}
emit() {
    grep -qxF "$1" "$SEEN" && return
    echo "$1" >> "$SEEN"
    if [ -n "$DEEP" ]; then unit_imports "$1"; fi
    if [ -n "${VETRA_LIST:-}" ]; then echo "$1"; else cat "$1"; printf '\n#unit_break\n'; fi
}
# all imports of the unit file $1
unit_imports() {
    b=$(dirname "$1")
    imports_of "$1" | while read -r s; do resolve_spec "$s" "$b" | while read -r a rest; do place "$a" "$rest"; done; done
}
place() { if [ "$1" = D ]; then pkg "$2"; else emit "$1"; fi; }
pkg() {
    grep -qxF "D $1" "$SEEN" && return
    echo "D $1" >> "$SEEN"
    # the units imported by the facade first (its surface re-exports their names), then the children
    imports_of "$1/vpi.vtra" | while read -r s; do resolve_spec "$s" "$1" | while read -r a rest; do place "$a" "$rest"; done; done
    sed -n 's/^[ 	]*\([$]pub \)\{0,1\}[$]module:[ 	]*\([A-Za-z_][A-Za-z_0-9]*\);.*/\2/p' "$1/vpi.vtra" | while read -r m; do
        if [ -f "$1/$m.vtra" ]; then emit "$1/$m.vtra"; elif [ -f "$1/$m/vpi.vtra" ]; then pkg "$1/$m"; fi
    done
}
[ -n "${VETRA_CLOSURE:-}" ] && DEEP=1
if [ -n "${VETRA_FLAT:-}" ]; then
    env -u VETRA_FLAT VETRA_LIST=1 VETRA_CLOSURE=1 sh "$0" "$FILE" | while read -r u; do
        awk '/^[ \t]*([$]pub )?[$](import|module|export|reexport|lang)/ { skip = 1 } skip { if (index($0, ";") > 0) skip = 0; next } { print }' "$u"; printf '\n'
    done
    exit
fi
unit_imports "$FILE"
if [ -n "${VETRA_LIST:-}" ]; then echo "$FILE"; else cat "$FILE"; fi
