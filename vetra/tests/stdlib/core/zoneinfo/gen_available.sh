#!/bin/sh
# gen_available.sh [--check] : the expectation of available_zones. The count is the number of regular files (symbolic links to files included) below
# /usr/share/zoneinfo, outside the root level folders posix and right and the file posixrules (the same exclusions as the reference reader), whose first four bytes are TZif (found with find and head: the same rule the reference reader of
# the document uses). Writes available_zones.expect; with --check it compares.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
for t in find head; do command -v $t > /dev/null || { echo "SKIP($t)"; exit 0; }; done
[ -d /usr/share/zoneinfo ] || { echo "SKIP(zoneinfo)"; exit 0; }
OUT=$HERE; CHK=
if [ "${1:-}" = "--check" ]; then CHK=$(mktemp -d "${TMPDIR:-/tmp}/genav.XXXXXX") || exit 99; OUT=$CHK; trap 'rm -rf "$CHK"' EXIT; fi
N=$(find /usr/share/zoneinfo \( -path /usr/share/zoneinfo/right -o -path /usr/share/zoneinfo/posix \) -prune -o \( -type f -o -type l \) -print | while read -r f; do [ "$f" != /usr/share/zoneinfo/posixrules ] && [ -f "$f" ] && [ "$(head -c 4 "$f")" = "TZif" ] && echo x; done | wc -l | tr -d ' ')
{
    echo "status 0"
    echo "count $N"
    echo "has_utc 1"
    echo "has_new_york 1"
    echo "has_posix_dir 0"
    echo "has_right_dir 0"
    echo "has_text_table 0"
    echo "load_failures 0"
    echo "short_status 7"
    echo "empty_path 0 0"
    echo "missing_dir 0 0"
} > "$OUT/available_zones.expect"
[ -z "$CHK" ] || cmp -s "$OUT/available_zones.expect" "$HERE/available_zones.expect" || { echo "DRIFT available_zones"; exit 1; }
exit 0
