#!/bin/sh
# static_counts.sh FILE... : derive the "ok <group> <count>" lines a loop-free test program must print, by counting the chk_ calls of each
# chk_group in the source text (chk_u chk_i chk_true chk_str). It does not run anything. A group whose cases sit inside a $while loop must
# be written by hand: the script prints "loop <group>" for such a group instead.
for f in "$@"; do
    awk '
    /chk_group\(/ { flush(); s = $0; sub(/.*chk_group\("/, "", s); sub(/".*/, "", s); g = s; n = 0; loop = 0; depth = 0; next }
    /\$while|\$for|\$loop/ { if (g != "" && $0 !~ /\}[ \t]*$/) inloop = 1 }
    /chk_(u|i|true|str)\(/ { if (g != "") { n++; if (inloop) loop = 1 } }
    /^    }$/ { inloop = 0 }
    function flush() { if (g != "") { if (loop) print "loop " g; else print "ok " g " " n } }
    END { flush() }' "$f"
done
