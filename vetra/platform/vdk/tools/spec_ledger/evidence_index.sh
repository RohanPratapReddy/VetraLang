#!/bin/sh
# evidence_index.sh VETRADIR DIR... : prints "token<TAB>file" for every API, error and diagnostic name that appears in non-comment code or in a test of the
# given directories (relative to VETRADIR). Tokens: vmem_ names, ERR_VMEM_/ERR_BORROW_ names (constants spelled VMEM_ERR_X count as ERR_VMEM_X),
# E83xx ids (a numeric literal 8301..8399 in code counts as E83xx), borrow ids E0382 E0401 E0502 E2104. Comment lines (first non-blank character #) are ignored.
VETRA=$1; shift
export LC_ALL=C
for d in "$@"; do
    [ -d "$VETRA/$d" ] || continue
    find "$VETRA/$d" -type f \( -name '*.vtra' -o -name '*.expect' \) | sort
done | while read -r f; do
    rel=${f#"$VETRA"/}
    awk -v rel="$rel" '
        /^[ \t]*#/ { next }
        {
            s = $0
            while (match(s, /(ERR_VMEM_[A-Z_]+|ERR_BORROW_[A-Z_]+|VMEM_ERR_[A-Z_]+|vmem_[a-z_]+|E(0382|0401|0502|2104)|[^0-9]83[0-9][0-9][^0-9])/)) {
                t = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH - 1)
                if (t ~ /^VMEM_ERR_/) t = "ERR_VMEM_" substr(t, 10)
                if (t ~ /^[^0-9A-Za-z_]?83[0-9][0-9]/) { gsub(/[^0-9]/, "", t); t = "E" t }
                print t "\t" rel
            }
        }' "$f"
done | sort -u
