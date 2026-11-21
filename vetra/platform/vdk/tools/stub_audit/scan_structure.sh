#!/bin/sh
# scan_structure.sh VETRA OUT : methods 7 and 8: scaffolding rows without files (layout.allow MISSING, empty folders, dictionary targets with
# fewer lowering files than the modal target), files named stub / placeholder / dummy / fake / mock / skeleton / canned, data tables with
# placeholder-like status rows (dictionary NOT_APPLICABLE counts per target). Separate list of real test doubles goes to OUT.doubles.
V=${1:-.}; O=${2:-/dev/stdout}
cd "$V" || exit 2
export LC_ALL=C
: > "$O"
grep '^MISSING|' tests/tools/layout.allow | while IFS='|' read c p r; do
  ex=no; [ -e "$p" ] && ex=yes
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "tests/tools/layout.allow" 1 "$p" missing_file medium layout_allow_missing "layout.allow documents $p as missing ($r; exists now: $ex); build the module/file named by the scaffolding table and delete the allow row" >> "$O"
done
find . -type d -empty -print | sed 's|^\./||' | sort | while read d; do
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$d" 1 "empty_folder" missing_file medium empty_folder "folder has no file; create the module content its place in the tree promises or remove the folder" >> "$O"
done
find platform/vdk/dictionary -name dictionary.table | sed 's|/dictionary.table$||' | sort | while read d; do
  l=$(ls "$d/lowering/language" 2>/dev/null | wc -l | tr -d ' '); o=$(ls "$d/lowering/operations" 2>/dev/null | wc -l | tr -d ' ')
  echo "$l $o $d"
done > "${TMPDIR:-/root/.tmp}/dict_low.$$"
ml=$(awk '{print $1}' "${TMPDIR:-/root/.tmp}/dict_low.$$" | sort -n | uniq -c | sort -rn | head -1 | awk '{print $2}')
mo=$(awk '{print $2}' "${TMPDIR:-/root/.tmp}/dict_low.$$" | sort -n | uniq -c | sort -rn | head -1 | awk '{print $2}')
awk -v ml="$ml" -v mo="$mo" -v OFS='\t' '$1<ml || $2<mo { print $3 "/lowering", 1, $3, "missing_file", ($1==0&&$2==0)?"high":"medium", "dictionary_lowering_gap", "target has " $1 " language lowering files and " $2 " operation lowering files; the usual target has " ml " and " mo "; produce the missing lowering units" }' "${TMPDIR:-/root/.tmp}/dict_low.$$" >> "$O"
rm -f "${TMPDIR:-/root/.tmp}/dict_low.$$"
find platform/vdk/dictionary -name dictionary.table | sort | while read f; do
  awk -F'|' -v f="$f" -v OFS='\t' '!/^#/ && $4!="ok" { c[$4]++ } END { for (k in c) print f, 1, "status_" k, "placeholder", "low", "dictionary_nonok_rows", c[k] " dictionary rows carry status " k " (no real encoding for that construct on this target); confirm each is genuinely inapplicable or fill it" }' "$f" >> "$O"
done
# files named like stubs, placeholders, doubles
find . -type f \( -iname '*stub*' -o -iname '*placeholder*' -o -iname '*dummy*' -o -iname '*fake*' -o -iname '*mock*' -o -iname '*skeleton*' -o -iname '*canned*' \) -print | sed 's|^\./||' | sort > "${TMPDIR:-/root/.tmp}/named.$$"
: > "$O.doubles"
while read f; do
  case $f in tests/*) echo "$f" >> "$O.doubles"; continue;; esac
  case $(basename "$f") in *stub*) ;; *) case $f in *mock*) echo "$f" >> "$O.doubles"; continue;; esac;; esac
  n=$(grep -c '^\$fn' "$f" 2>/dev/null || echo 0)
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$f" 1 "$(basename "$f")" stub high named_stub_file "file named as a stub holds $n function(s) that answer a fixed status; implement them and remove the file" >> "$O"
done < "${TMPDIR:-/root/.tmp}/named.$$"
rm -f "${TMPDIR:-/root/.tmp}/named.$$"
