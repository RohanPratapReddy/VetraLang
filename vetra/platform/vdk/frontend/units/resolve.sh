#!/bin/sh
# resolve.sh FILE : write the unit stream of FILE for the converter (driver cv_convert_stream): the units named by its `$import:` lines (a package directory contributes
# its `$module:` children, recursively), each followed by a line "#unit_break", then FILE itself. Roots: env VETRA_ROOTS "name=dir ..." (default the repository roots).
# Imported units are scanned for signatures only; a package contributes every function of its modules (the `$export` filter is not applied).
FILE=$1
V=$(cd "$(dirname "$0")/../../../.." && pwd)
ROOTS=${VETRA_ROOTS:-"fe=$V/platform/vdk/frontend vbf=$V/platform/vbf sc=$V/std/core bt=$V/platform/vdk/lib tk=$V/tests/stdlib/support_text"}
SEEN=$(mktemp "${TMPDIR:-/tmp}/resolve.XXXXXX") || exit 99
trap 'rm -f "$SEEN"' EXIT
echo "$FILE" > "$SEEN"
emit() { grep -qxF "$1" "$SEEN" && return; echo "$1" >> "$SEEN"; cat "$1"; printf '\n#unit_break\n'; }
pkg() {
    sed -n 's/^[ 	]*\([$]pub \)\{0,1\}[$]module:[ 	]*\([A-Za-z_][A-Za-z_]*\);.*/\2/p' "$1/vpi.vtra" | while read -r m; do
        if [ -f "$1/$m.vtra" ]; then emit "$1/$m.vtra"; elif [ -f "$1/$m/vpi.vtra" ]; then pkg "$1/$m"; fi
    done
}
base=$(dirname "$FILE")
sed -n 's/^[ 	]*\([$]pub \)\{0,1\}[$]import:[ 	]*\([^;]*\);.*/\2/p' "$FILE" | while read -r spec; do
    case $spec in
        '$'*) r=${spec#\$}; nm=${r%%::*}; rest=$(printf '%s' "${r#*::}" | sed 's|::|/|g'); dir=
              for kv in $ROOTS; do [ "${kv%%=*}" = "$nm" ] && dir=${kv#*=}; done
              [ -n "$dir" ] || continue; p=$dir/$rest;;
        *) p=$base/$spec;;
    esac
    if [ -f "$p.vtra" ]; then emit "$p.vtra"; elif [ -f "$p/vpi.vtra" ]; then pkg "$p"; fi
done
cat "$FILE"
