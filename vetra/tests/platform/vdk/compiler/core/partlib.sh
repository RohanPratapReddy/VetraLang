# partlib.sh : helpers for tests that read the nested bootstrap compiler part tree (sourced, POSIX sh + awk).
#   part_file TREE LEAF      print the path of the part LEAF.vtra in TREE: the nested path from TREE/order.txt (or unlisted.txt), else TREE/LEAF.vtra (a flat copy)
#   part_flat_copy TREE DEST copy every part of TREE to DEST/<leaf>.vtra and write DEST/order.txt with leaf names, plus constants.tbl and *.table
part_file() {
    pf_p=$(awk -v n="$2" '{ sub(/#.*/, ""); gsub(/[ \t\r]/, ""); gsub(/\./, "/"); if ($0 == "") next; l = $0; sub(/^.*\//, "", l); if (l == n) { print; exit } }' "$1/order.txt" "$1/unlisted.txt" 2>/dev/null)
    if [ -n "$pf_p" ] && [ -f "$1/$pf_p.vtra" ]; then echo "$1/$pf_p.vtra"; else echo "$1/$2.vtra"; fi
}
part_flat_copy() {
    mkdir -p "$2"
    ( cd "$1" && find . -name '*.vtra' ! -name vpi.vtra ) | while read -r pc_f; do cp "$1/$pc_f" "$2/${pc_f##*/}"; done
    awk '{ t = $0; sub(/#.*/, "", t); gsub(/[ \t\r]/, "", t); if (t == "") { print; next } gsub(/\./, "/", t); sub(/^.*\//, "", t); print t }' "$1/order.txt" > "$2/order.txt"
    cp "$1/constants.tbl" "$2/" 2>/dev/null
    find "$1" -name '*.table' | while read -r pc_t; do cp "$pc_t" "$2/"; done
}
