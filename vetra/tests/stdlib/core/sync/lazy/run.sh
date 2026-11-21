#!/bin/sh
# run.sh [--selftest] : the gate of std/core/sync/lazy.vtra (unit and differential cases; selftest: a wrong expectation and library mutations must fail).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../../" && pwd)
if [ "${1:-}" = "--selftest" ]; then
    rc=0
    T=$(mktemp -d "${TMPDIR:-/tmp}/lazygate.XXXXXX") || exit 99
    trap 'rm -rf "$T"' EXIT
    cp -r "$HERE" "$T/suite"
    printf 'ok deliberately_changed 1\n' >> "$T/suite/rigor_lazy.expect"
    sh "$HERE/../../../support/runtime/run_suite.sh" "$T/suite" rigor_lazy > /dev/null 2>&1 && { echo "selftest: a wrong expectation passed"; rc=1; }
    while IFS='|' read -r file script; do
        case $file in ''|'#'*) continue ;; esac
        rm -rf "$T/lib"; mkdir -p "$T/lib"; cp -r "$VETRA/std/core/." "$T/lib/"
        sed -i "$script" "$T/lib/$file"
        cmp -s "$T/lib/$file" "$VETRA/std/core/$file" && { echo "selftest: mutation of $file changed nothing"; rc=1; continue; }
        VT_STDLIB_ROOT=$T/lib sh "$HERE/../../../support/runtime/run_suite.sh" "$HERE" rigor_lazy > /dev/null 2>&1 && { echo "selftest: mutation of $file survived: $script"; rc=1; }
    done < "$HERE/mutation.table"
    [ "$rc" -eq 0 ] && echo "sync_lazy selftest: ok"
    exit $rc
fi
exec sh "$HERE/../../../support/runtime/run_suite.sh" "$HERE" "$@"
