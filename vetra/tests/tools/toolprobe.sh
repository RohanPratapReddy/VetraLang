#!/bin/sh
# toolprobe.sh : which host tools can serve as test oracles (POSIX sh).
#
# Usage: sh toolprobe.sh              print "<tool> present|absent" for every tool of the oracle table, sorted
#        sh toolprobe.sh need TOOL... exit 0 when every TOOL is present; otherwise print "SKIP(<tool>)" for each absent one and exit 3
# Tools: sha256sum sha1sum md5sum cksum gzip xz zstd bzip2 base64 od printf date bc awk jq sqlite3 openssl nc
# Output holds no path, version or time. Callers list the SKIP lines in their report.
export LC_ALL=C
TOOLS="sha256sum sha1sum md5sum cksum gzip xz zstd bzip2 base64 od printf date bc awk jq sqlite3 openssl nc"
have() { command -v "$1" > /dev/null 2>&1; }
if [ "$1" = need ]; then
    shift; rc=0
    for t in "$@"; do have "$t" || { echo "SKIP($t)"; rc=3; }; done
    exit $rc
fi
for t in $TOOLS; do if have "$t"; then echo "$t present"; else echo "$t absent"; fi; done | sort
