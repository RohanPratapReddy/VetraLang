#!/bin/sh
# rename_digit_paths.sh : rename tracked paths under vetra/tests whose names hold a digit or a hyphen (owner rule: no digits, no hyphens in any
# file or folder name, test case names included), with git mv, and rewrite the references to the renamed names. POSIX sh + awk + git.
# Usage: sh rename_digit_paths.sh [--apply] [PREFIX ...]     PREFIX is a folder relative to vetra/tests (a layer, e.g. bootstrap_compiler/frontend);
#   default: the whole tree for the dry run; --apply needs at least one PREFIX (one layer per chunk; rerun that layer's run.sh afterwards).
# Dry run (default) prints "old -> new" pairs and the collision check; --apply performs them (directories first, shallowest first) and then updates references.
# Mapping (deterministic, applied per path component): a token of layout_digit_names.table (sha256, x509, int64 ...) is kept; every other digit becomes
#   its word, 0 zero 1 one 2 two 3 three 4 four 5 five 6 six 7 seven 8 eight 9 nine; the digits of a multi digit number become the concatenated
#   words joined by underscores (256 -> two_five_six); an underscore separates the words from adjacent letters (u8 -> u_eight, 0x3e7 ->
#   zero_x_three_e_seven); a run of ten or more digits (limit values such as 18446744073709551615) would exceed the file name length, so it becomes "n_" plus one letter per digit (0 a 1 b 2 c 3 d 4 e 5 f 6 g 7 h 8 i 9 j: n_bieeghgeeaahgajffbgbf) unless a "_" or "." is already there; every hyphen becomes an underscore. Two paths that map to the same name abort the run.
# References: inside the PREFIX folders every text file has each whole name (a run of letters, digits, "_" and "-", i.e. a case name or a path piece) that
#   belongs to a renamed path replaced by its mapped name (names shorter than five characters only when followed by a dot and an extension);
#   in the other text files of tests/, in ../docs and in FOLLOW_UP.md files only names directly after a "/" (path references) are replaced.
HERE=$(cd "$(dirname "$0")" && pwd)
TESTS=$(cd "$HERE/.." && pwd)
REPO=$(cd "$TESTS/../.." && pwd)
export LC_ALL=C
APPLY=0; REFS=0
[ "$1" = "--apply" ] && { APPLY=1; shift; }
[ "$1" = "--refs-only" ] && { APPLY=1; REFS=1; shift; }
if [ $# -eq 0 ]; then
    [ $APPLY = 1 ] && { echo "rename_digit_paths.sh: --apply needs a PREFIX (one layer per chunk)" >&2; exit 2; }
    set -- .
fi
TMP=$(mktemp -d "${TMPDIR:-/tmp}/rdp.XXXXXX") || exit 99
trap 'exit 130' INT TERM
FUNCS='
function loadtok(file,   l) { nt = 0; while ((getline l < file) > 0) { if (l ~ /^#/ || l ~ /^[ \t]*$/) continue; tok[++nt] = l }; close(file)
    split("zero one two three four five six seven eight nine", wd, " ") }
function f(s,   m, i, x, n, c, out, prev, run, RL) {
    m = tolower(s)
    for (i = 1; i <= nt; i++) while ((x = index(m, tok[i])) > 0) { n = length(tok[i]); m = substr(m, 1, x - 1) sprintf("%*s", n, "") substr(m, x + n); gsub(/ /, "#", m) }
    out = ""; n = length(s); run = 0
    for (i = 1; i <= n; i++) {
        c = substr(m, i, 1)
        if (c ~ /[0-9]/) {
            prev = substr(out, length(out), 1)
            if (run) out = out "_"; else if (out != "" && prev != "_" && prev != ".") out = out "_"
            if (!run) { RL = 0; while (substr(m, i + RL, 1) ~ /[0-9]/) RL++ }
            if (!run && RL >= 10) { out = out "n_"; for (x = 0; x < RL; x++) out = out substr("abcdefghij", substr(m, i + x, 1) + 1, 1); i += RL - 1; run = 1; continue }
            out = out wd[c + 1]; run = 1
        } else {
            if (run && c != "_" && c != "." && c != "-") out = out "_"
            run = 0
            c = substr(s, i, 1); if (c == "-") c = "_"
            out = out c
        }
    }
    return out
}'
# the "#" mask marks exempt tokens only inside f; a real "#" never occurs in names
( cd "$TESTS" && git ls-files -- "$@" | grep -v '^tools/fixtures/' ) > "$TMP/files"
( cd "$TESTS" && git ls-files | grep -v '^tools/fixtures/' ) > "$TMP/allfiles"
awk -v tokf="$HERE/layout_digit_names.table" -v all="$TMP/allfiles" "$FUNCS"'
function add(p,   n, a, j, q, cur, nw) { if (p in seen) return; seen[p] = 1; n = split(p, a, "/"); q = ""; cur = ""
    for (j = 1; j <= n; j++) { nw = f(a[j]); q = q (j > 1 ? "/" : "") nw }
    if (q != p) { np++; src[np] = p; dst[np] = q; depth[np] = n } }
BEGIN { loadtok(tokf); while ((getline l < all) > 0) exist[l] = 1; while ((getline l < all) > 0) ; close(all) }
{ n = split($0, a, "/"); q = ""; for (j = 1; j < n; j++) { q = q (j > 1 ? "/" : "") a[j]; add(q) } add($0) }
END {
    for (i = 1; i <= np; i++) { n = split(dst[i], a, "/"); par = ""; for (j = 1; j < n; j++) par = par (j > 1 ? "/" : "") a[j]
        # the current location of the source while renaming: renamed parent, old last name
        m = split(src[i], b, "/"); cur = par (par != "" ? "/" : "") b[m]
        order[i] = depth[i]; cu[i] = cur; newp[dst[i]]++; lw = tolower(dst[i]); lc[lw]++ }
    bad = 0
    for (i = 1; i <= np; i++) { if (newp[dst[i]] > 1 || lc[tolower(dst[i])] > 1) { print "COLLISION " dst[i] > "/dev/stderr"; bad = 1 }
        m = split(dst[i], b, "/"); if (length(b[m]) > 200) { print "TOOLONG " dst[i] > "/dev/stderr"; bad = 1 }
        if ((dst[i] in exist) && !(dst[i] in seen)) { print "EXISTS " dst[i] > "/dev/stderr"; bad = 1 } }
    for (d = 1; d <= 30; d++) for (i = 1; i <= np; i++) if (depth[i] == d && cu[i] != dst[i]) print cu[i] "\t" dst[i]
    exit bad }' "$TMP/files" > "$TMP/pairs" || { echo "rename_digit_paths: collision or other conflict, nothing renamed" >&2; exit 1; }
[ $REFS = 1 ] && ( cd "$TESTS" && git diff --cached -M --name-status -- "$@" ) | awk -F"\t" '$1 ~ /^R/ { print $2 "\t" $3 }' > "$TMP/pairs"
n=$(wc -l < "$TMP/pairs" | tr -d ' ')
if [ $APPLY = 0 ]; then
    awk -F'\t' '{ print $1 " -> " $2 }' "$TMP/pairs"
    echo "rename_digit_paths: $n paths would be renamed (dry run, no collisions)"
    exit 0
fi
cd "$TESTS" || exit 99
while [ $REFS = 0 ] && IFS='	' read -r a b; do
    [ "$a" = "$b" ] && continue
    git mv "$a" "$b" 2>/dev/null || { sleep 1; git mv "$a" "$b" 2>/dev/null; } || { sleep 3; git mv "$a" "$b"; } || { echo "rename_digit_paths: git mv failed: $a -> $b" >&2; exit 1; }
done < "$TMP/pairs"
# references: the file list after the move
( git ls-files; ( cd "$REPO" && git ls-files | grep -E '^(docs/|.*FOLLOW_UP\.md$)' | sed 's|^|../../|' ) ) | grep -v '^tools/fixtures/' > "$TMP/cand"
sed 's|^\.\./\.\./|'"$REPO"'/|' "$TMP/cand" | sed "s|^\([^/]\)|$TESTS/\1|;" > "$TMP/cand2"
grep -v "^$TESTS/\\.\\." "$TMP/cand2" > "$TMP/cand3"
xargs -n 3000 grep -Il . < "$TMP/cand3" > "$TMP/text" 2>/dev/null
LAYERS=
for p in "$@"; do LAYERS="$LAYERS $TESTS/${p%/}/"; done
awk -F'\t' -v tokf="$HERE/layout_digit_names.table" -v layers="$LAYERS" -v pairs="$TMP/pairs" -v flist="$TMP/text" "$FUNCS"'
function flush(   i, out) { if (cur == "") return; if (changed) { out = ""; for (i = 1; i <= nline; i++) out = out ln[i] "\n"; printf "%s", out > cur; close(cur); nchg++ } }
BEGIN { loadtok(tokf); nl = split(layers, L, " "); ac = 1; while ((getline l < flist) > 0) ARGV[++ac] = l; ARGC = ac + 1; close(flist)
    while ((getline l < pairs) > 0) { split(l, pp, "\t"); n = split(pp[1], a, "/"); for (j = 1; j <= n; j++) { m = split(a[j], b, "."); for (k = 1; k <= m; k++) if (f(b[k]) != b[k]) key[b[k]] = 1 } }
    close(pairs); FS = "\001" }
FNR == 1 { flush(); cur = FILENAME; nline = 0; changed = 0; inl = 0; for (i = 1; i <= nl; i++) if (index(cur, L[i]) == 1) inl = 1 }
{ line = $0; o = ""; rest = line; pre = ""
  while (match(rest, /[A-Za-z0-9_-]+/)) {
      w = substr(rest, RSTART, RLENGTH); before = substr(rest, 1, RSTART - 1); after = substr(rest, RSTART + RLENGTH)
      pc = (before == "") ? substr(pre, length(pre), 1) : substr(before, length(before), 1)
      rep = w
      if ((w in key) && f(w) != w) {
          if (inl) { if (length(w) >= 5 || after ~ /^\.[A-Za-z]/) rep = f(w) }
          else if (pc == "/" && length(w) >= 5) rep = f(w)
      }
      o = o before rep; pre = o; rest = after
  }
  o = o rest
  if (o != line) changed = 1
  ln[++nline] = o }
END { flush(); print "rename_digit_paths: " nchg + 0 " files updated" > "/dev/stderr" }' /dev/null
echo "rename_digit_paths: $n paths renamed; rerun the layer run.sh"
