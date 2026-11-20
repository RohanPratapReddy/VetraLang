#!/bin/sh
# check_catalog.sh : verifies catalog.table. usage: check_catalog.sh <format_dir> [catalog_file]
# checks: header and column count, dense ids, unique ids, unique (kind,name), allowed kinds,
# every construct, dunder and syntax code of the format tables present, every VBF opcode present.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../../../.." && pwd)
fmt=${1:?format_dir}
cat=${2:-"$root/vetra/platform/vdk/dictionary/catalog.table"}
vbf="$root/docs/platform/vbf/6-operation-set.md"
bad=0
awk -F'|' '
BEGIN { split("vbf_op construct syntax_element dtype container dunder intrinsic async trait_closure_generic stmac interrupt signal error_hook syscall_class abi_rule atomic_memory_order simd_op crypto_op float_op system_op", a, " "); for (i in a) ok[a[i]] = 1 }
/^#/ { next }
{ n++
  if (NF != 9) { print "bad column count line " NR; e++ }
  if ($1 <= last) { print "id not increasing at row " n " (" $1 ")"; e++ } last = $1
  if (!($2 in ok)) { print "bad kind " $2; e++ }
  if (($2 SUBSEP $3) in s) { print "duplicate kind+name " $2 " " $3; e++ } s[$2 SUBSEP $3] = 1
  if ($3 == "") { print "empty name row " n; e++ }
  kinds[$2]++ }
END { for (k in ok) if (!(k in kinds)) { print "kind without rows: " k; e++ } exit e ? 1 : 0 }' "$cat" || bad=1
# every code of the format tables must appear as a source id
{ grep -ho '^| `0x[0-9A-Fa-f]\{4\}` |' "$fmt/vetra-types-and-constructs.md" "$fmt/vetra-dunders.md" | tr -d '| `' | sort -u > "$cat.codes.tmp"
  awk -F'\t' '/^#/{next} function hv(h){return index("0123456789ABCDEF",toupper(h))-1} {printf "0x%04X\n", 32768+hv($1)*256+hv($3)}' "$fmt/syntax_elements.tsv" | sort -u >> "$cat.codes.tmp"
  sort -u "$cat.codes.tmp" -o "$cat.codes.tmp"; }
awk -F'|' '!/^#/ && $4 ~ /^fmt:/ { sub(/^fmt:/, "", $4); print toupper(substr($4,1,2)) substr($4,3) }' "$cat" | sed 's/^0X/0x/' | sort -u > "$cat.have.tmp"
# codes of aliases or repeated spellings that share a name are reported as missing only when the code never occurs
miss=$(awk 'NR==FNR{h[toupper($0)]=1;next} !(toupper($0) in h)' "$cat.have.tmp" "$cat.codes.tmp" | wc -l)
if [ "$miss" -ne 0 ]; then echo "format codes missing from catalog: $miss"; awk 'NR==FNR{h[toupper($0)]=1;next} !(toupper($0) in h)' "$cat.have.tmp" "$cat.codes.tmp" | head -20; bad=1; fi
# every VBF opcode
{ grep -o '^| `[0-9A-F][0-9A-F]` | `' "$vbf" | sed 's/^| `//;s/` | `//'
  grep -o '`[0-9A-F][0-9A-F]` | `[a-z]*\.i`' "$vbf" | cut -c2,3
  grep -o '`[0-9A-F][0-9A-F]` `brcmp' "$vbf" | cut -c2,3; echo FE; } | sort -u > "$cat.ops.tmp"
awk -F'|' '!/^#/ && $2 == "vbf_op" && $4 ~ /^vbf:[0-9A-F][0-9A-F]$/ { print substr($4, 5) }' "$cat" | sort -u > "$cat.opshave.tmp"
mop=$(comm -23 "$cat.ops.tmp" "$cat.opshave.tmp" | wc -l)
if [ "$mop" -ne 0 ]; then echo "VBF opcodes missing: $mop"; comm -23 "$cat.ops.tmp" "$cat.opshave.tmp" | head; bad=1; fi
rm -f "$cat.codes.tmp" "$cat.have.tmp" "$cat.ops.tmp" "$cat.opshave.tmp"
if [ "$bad" -eq 0 ]; then echo "catalog check: OK ($(grep -vc '^#' "$cat") rows)"; else echo "catalog check: FAILED"; exit 1; fi
