#!/bin/sh
# gen_path_oracle.sh [--check] : the POSIX path functions of std-fs-library section 5 against GNU coreutils: lexically_normal against `realpath -m` (a root that does not exist, so
# no symlink is resolved), lexically_relative against `realpath -m --relative-to`, parent against `dirname` and file_name against `basename` (paths without . and .. components,
# where the lexical rules agree). 300 random absolute paths from the fixed generator state 2024 over the names qa qb qc qd q.y .qh, ".", ".." and extra slashes.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../support/platform/gen_lib.sh"
export LC_ALL=C
for t in realpath dirname basename; do command -v $t > /dev/null || { echo "SKIP($t)"; exit 0; }; done
realpath -m --relative-to=/a /a/b > /dev/null 2>&1 || { echo "SKIP(realpath --relative-to)"; exit 0; }
OUT=$HERE
if [ "${1:-}" = "--check" ]; then OUT=$(mktemp -d "${TMPDIR:-/tmp}/genpath.XXXXXX") || exit 99; trap 'rm -rf "$OUT"' EXIT; fi
gen_init path_posix_oracle "$OUT"
gen_import '$stdlib::fs;'
gen_pre '$buf[uint8:512] nbuf;
$static: uint64 nlen;
$fn:"norm"(str p) -> str {
    $var: int64 st <- Path_normalize(p, PATH_POSIX, nbuf[0:512], &nlen);
    $if (st < 0) { $ret "<error>"; }
    $ret nbuf[0:nlen];
}
$fn:"rel"(str p, str base) -> str {
    $var: int64 st <- Path_lexically_relative(p, base, PATH_POSIX, nbuf[0:512], &nlen);
    $if (st < 0) { $ret "<error>"; }
    $ret nbuf[0:nlen];
}
$fn:"parent_of"(str p) -> str {
    $var: str out;
    $if (!Path_parent(p, PATH_POSIX, &out)) { $ret "<none>"; }
    $ret out;
}
$fn:"name_of"(str p) -> str {
    $var: str out;
    $if (!Path_file_name(p, PATH_POSIX, &out)) { $ret "<none>"; }
    $ret out;
}'
awk -v seed=2024 '
function rnd(n) { seed = (seed * 16807) % 2147483647; return seed % n }
function path(dots,    n, i, p, c, k) {
    n = rnd(6); p = "/vtroot"
    for (i = 0; i < n; i++) {
        k = rnd(dots ? 10 : 6)
        if (k == 0) c = "qa"; else if (k == 1) c = "qb"; else if (k == 2) c = "qc"; else if (k == 3) c = "qd"; else if (k == 4) c = "q.y"; else if (k == 5) c = ".qh"
        else if (k <= 7) c = ".."; else if (k == 8) c = "."; else c = ""
        p = p "/" c; if (rnd(5) == 0) p = p "/"
    }
    return p
}
BEGIN { for (i = 1; i <= 300; i++) { print "N|" path(1); print "P|" path(0) "|" path(0) } }' > "$OUT/path.cases"
gen_group normalize_against_realpath
n=0
while IFS='|' read -r kind a b; do
    [ "$kind" = N ] || continue
    n=$((n + 1))
    gen_s "norm_$n" "norm($(gen_lit "$a"))" "$(realpath -m -- "$a")"
done < "$OUT/path.cases"
gen_group relative_against_realpath
n=0
while IFS='|' read -r kind a b; do
    [ "$kind" = P ] || continue
    n=$((n + 1))
    na=$(realpath -m -- "$a"); nb=$(realpath -m -- "$b")
    gen_s "rel_$n" "rel($(gen_lit "$a"), $(gen_lit "$b"))" "$(realpath -m --relative-to="$nb" -- "$na")"
done < "$OUT/path.cases"
gen_group parent_and_name_against_dirname_basename
n=0
while IFS='|' read -r kind a b; do
    [ "$kind" = P ] || continue
    n=$((n + 1))
    # normalised by realpath so that the trailing slash and empty component cases are only those of the raw text below
    gen_s "dirname_$n" "parent_of($(gen_lit "$a"))" "$(dirname -- "$a")"
    gen_s "basename_$n" "name_of($(gen_lit "$a"))" "$(basename -- "$a")"
done < "$OUT/path.cases"
gen_group parent_of_root_and_relative
gen_s root_has_no_parent 'parent_of("/")' '<none>'
gen_s root_has_no_name 'name_of("/")' '<none>'
gen_s one_component_has_empty_parent 'parent_of("a")' ''
gen_s empty_path_has_no_parent 'parent_of("")' '<none>'
gen_s relative_two 'parent_of("a/b")' 'a'
gen_s dot_dot_has_no_name 'name_of("a/..")' '<none>'
gen_s dot_has_no_name 'name_of(".")' '<none>'
rm -f "$OUT/path.cases"
gen_finish
if [ "${1:-}" = "--check" ]; then gen_compare path_posix_oracle "$OUT" "$HERE" || exit 1; echo "gen_path_oracle: current"; fi
