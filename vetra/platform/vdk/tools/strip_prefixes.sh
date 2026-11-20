#!/bin/sh
# strip_prefixes.sh : rename module folders that start with their group name (or cmd_ / cli_ under cli) by dropping that prefix.
# Usage: sh strip_prefixes.sh [--apply]   (dry run by default; prints "old -> new" lines, deterministic order)
# Refuses a rename when the target exists, the new name is empty, starts with a digit, is a language keyword or is the reserved name vpi.
# Groups scanned: std/*, non_std/*, platform/*, engines/*, cli. Moves use git mv. Writes the mapping to stdout only.
LC_ALL=C; export LC_ALL
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
APPLY=0
[ "${1:-}" = "--apply" ] && APPLY=1
KW=" fn let if else for while loop return struct enum trait impl match use mod pub true false break continue in as type const static main vpi float int bool str async await unsafe where self super crate mut ref move dyn box "
bad=0
for g in $(ls -d "$VETRA"/std/*/ "$VETRA"/non_std/*/ "$VETRA"/platform/*/ "$VETRA"/engines/*/ "$VETRA"/cli/ 2>/dev/null | sed 's:/$::' | sort); do
    name=$(basename "$g")
    if [ "$name" = cli ]; then prefixes="cmd_ cli_"; else prefixes="${name}_"; fi
    for d in $(ls -d "$g"/*/ 2>/dev/null | sed 's:/$::' | sort); do
        b=$(basename "$d")
        for p in $prefixes; do
            case $b in "$p"*) ;; *) continue ;; esac
            n=${b#"$p"}
            why=
            [ -z "$n" ] && why=empty
            case $n in [0-9]*) why="digit start" ;; esac
            case "$KW" in *" $n "*) why="keyword or reserved" ;; esac
            [ -e "$g/$n" ] && why="target exists"
            if [ -n "$why" ]; then echo "REFUSE ${d#$VETRA/} ($why)"; bad=1; break; fi
            echo "${d#$VETRA/} -> ${g#$VETRA/}/$n"
            if [ $APPLY = 1 ]; then git -C "$VETRA" mv "${d#$VETRA/}" "${g#$VETRA/}/$n" || bad=1; fi
            break
        done
    done
done
exit $bad
