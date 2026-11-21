#!/bin/sh
# gen_catalog.sh : deterministic generator of the master construct catalog.
# usage: gen_catalog.sh <format_dir> <sysins_dir> [output_file]
#   format_dir : folder with the type and construct tables (constructs, syntax elements, dtypes, containers, dunders)
#   sysins_dir : folder with instructions, syscalls, interrupts, signals and errors csv tables
# The VBF operation table and the conventions are read from docs/ of this repository.
# Output: id|kind|name|source|description|operand_shape|needs_runtime|notes   (pure sh and awk, same input gives same bytes)
set -eu
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../../../.." && pwd)
fmt=${1:?format_dir}
sys=${2:?sysins_dir}
out=${3:-"$root/vetra/platform/vdk/dictionary/catalog.table"}
vbf="$root/docs/platform/vbf/6-operation-set.md"
tmp=$(mktemp)
trap 'rm -f "$tmp" "$tmp.sorted"' EXIT
clean='function clean(t){gsub(/\001/,"%7C",t);gsub(/\|/,"/",t);gsub(/`/,"",t);gsub(/\*\*/,"",t);gsub(/\t/," ",t);sub(/^ +/,"",t);sub(/ +$/,"",t);return t}'

# 1. VBF operations (opcode table rows, immediate forms, fused branches, extension prefix, revision records)
awk "$clean"'
function emit(op, nm, shp, desc, rt) { if (op in seen) return; seen[op]=1; print "vbf_op\t" nm "\tvbf:" op "\t" clean(desc) "\t" clean(shp) "\t" rt "\t" }
/^\| `[0-9A-F][0-9A-F]` \| `/ {
  n = split($0, c, "|"); op = clean(c[2]); nm = clean(c[3]); shp = clean(c[4]); desc = clean(c[n-1])
  rt = ($0 ~ /ASYNC|VMEM|GRAPH/) ? 1 : 0
  if (desc == "") desc = "operation " nm
  emit(op, nm, shp, desc, rt)
}
/`C[3-9A-F]` \| `[a-z]+\.i`/ {
  s = $0
  while (match(s, /`[0-9A-F][0-9A-F]` \| `[a-z]+\.i`/)) { t = substr(s, RSTART, RLENGTH); s = substr(s, RSTART+RLENGTH); split(t, p, "`"); emit(p[2], p[4], "v s", "immediate arithmetic form of " p[4], 0) }
}
/^\| `[a-z]+` \| `[0-9A-F][0-9A-F]` `brcmp\./ {
  s = $0
  while (match(s, /`[0-9A-F][0-9A-F]` `brcmp\.[a-z.]+`/)) { t = substr(s, RSTART, RLENGTH); s = substr(s, RSTART+RLENGTH); split(t, p, "`"); emit(p[2], p[4], (p[4] ~ /\.i$/ ? "v s E E" : "v v E E"), "fused compare and branch " p[4], 0) }
}
END {
  emit("FE", "ext_prefix", "uleb", "extension prefix followed by a ULEB extended opcode", 0)
  split("13 DIDX,14 FREC,15 INST,16 INOD,31 TRLR,36 DIAG,37 PERR,39 DBGI,40 MACX,41 ELNK", r, ",")
  for (i = 1; i <= 10; i++) { split(r[i], q, " "); print "vbf_op\trecord_" tolower(q[2]) "\tvbf:record:" q[1] "\tVBF container record kind " q[2] " (revision 2.1 and 2.2) handled by the container writer and reader\tctl\t0\t" }
  print "vbf_op\tflag_stream\tvbf:flag:2\tstream form chunk framing flag (revision 2.1)\tctl\t0\t"
  print "vbf_op\tfeature_strm\tvbf:feature:16\tstreaming feature bit\tctl\t0\t"
  print "vbf_op\tfeature_geni\tvbf:feature:17\tgeneric instantiation feature bit\tctl\t0\t"
}' "$vbf" > "$tmp.vbf"

# 2. constructs, dunders, syntax elements, dtypes, containers from the format tables
awk "$clean"'
FNR == 1 { sec = "" }
/^### A\.[0-9]+ Section/ { split($0, h, "Section "); sec = $2; sub(/^A\./, "", sec); title = clean(substr($0, index($0, ":") + 2)); next }
/^### A\.1[5-9]/ { sec = "" }
sec != "" && /^\| `0x[0-9A-F]+` \|/ {
  gsub(/\\\|/, "\001"); n = split($0, c, "|"); code = clean(c[2]); nm = c[3]; gsub(/\001/,"%7C",nm); gsub(/`/,"",nm); gsub(/^ +| +$/,"",nm); al = clean(c[4]); cat = clean(c[5])
  k = "construct"
  if (sec + 0 == 13) k = "stmac"
  else if (nm ~ /^\$(async|await|yld|yield|spawn|routine|pl|nrtn|mrtn|future|task|chan|select_async)/) k = "async"
  else if (nm ~ /^\$(trait|impl|closure|lambda|generic|where|dyn|fn_t|derive)/) k = "trait_closure_generic"
  else if (nm ~ /^\$?(sys_call|atomic|fence|secure_zero|ct_|simd|prefetch|clz|ctz|popcnt)/) k = "intrinsic"
  else if (sec + 0 == 6) k = "intrinsic"
  rt = (nm ~ /async|await|spawn|vmem|tier|alloc|sys|intr|signal|thread|routine|pl|chan|gc/) ? 1 : 0
  print k "\t" nm "\tfmt:" code "\tconstruct of section " sec " (" title "), " cat "\t-\t" rt "\t" (al == "" ? "" : "aliases " al)
}' "$fmt/vetra-types-and-constructs.md" > "$tmp.cons"
awk "$clean"'/^\| `0x0[0-9A-F]+` \| `__/ { n=split($0,c,"|"); print "dunder\t" clean(c[3]) "\tfmt:" clean(c[2]) "\tengine singleton " clean(c[3]) " (" clean(c[4]) " class)\t-\t1\t" }' "$fmt/vetra-dunders.md" > "$tmp.dun"
awk -F'\t' "$clean"'
/^#/ { next }
function hv(h,    i, v) { v = 0; for (i = 1; i <= length(h); i++) v = v * 16 + index("0123456789ABCDEF", toupper(substr(h, i, 1))) - 1; return v }
{ code = 32768 + hv($1) * 256 + hv($3); print "syntax_element\t" clean($4) "\tfmt:" sprintf("0x%04X", code) "\t" clean($5) "\t-\t0\tcategory " clean($2) "; carried by " clean($6) }' "$fmt/syntax_elements.tsv" > "$tmp.syn"
awk "$clean"'
/^\| / {
  cell = $0
  while (match(cell, /`[^`]+`/)) { t = substr(cell, RSTART+1, RLENGTH-2); cell = substr(cell, RSTART+RLENGTH)
    if (t ~ /^(u?int[0-9]+k?|float[0-9][0-9a-z-]*|bf16|char[0-9]+|byte[0-9a-z]*|cmplx-[a-z0-9-]+|string[0-9a-z]*|str[0-9]*|bool|void|never|any|cstr|bstr|complex|int|uint|float|char|byte|string|long|\$frac|\$decimal|i(8|16|32|64|128)|u(8|16|32|64|128)|f(16|32|64|128))$/ && !(t in seen)) { seen[t]=1; print "dtype\t" t "\tdtype:" t "\tdata type " t "\t-\t0\t" } }
}' "$fmt/vetra-dtypes.md" > "$tmp.dty"
awk "$clean"'
/^\| `[^`]+`/ {
  n = split($0, c, "|"); cell = c[2]; d = clean(c[3])
  while (match(cell, /`[^`]+`/)) { t = substr(cell, RSTART+1, RLENGTH-2); cell = substr(cell, RSTART+RLENGTH); sub(/\[.*/, "", t); if (t ~ /^[A-Za-z$][A-Za-z0-9_$]*$/ && !(t in seen)) { seen[t]=1; print "container\t" t "\tcontainer:" t "\t" d "\t-\t0\t" } }
}' "$fmt/vetra-containers.md" > "$tmp.con"

# 3. system tables (csv aware): interrupts per row, signals and errors deduplicated by name, groups for syscalls and instructions
CSV='function csv(line, f,   n, i, ch, q, cur) { n = 0; cur = ""; q = 0
  for (i = 1; i <= length(line); i++) { ch = substr(line, i, 1)
    if (ch == "\"") { if (q && substr(line, i+1, 1) == "\"") { cur = cur "\""; i++ } else q = !q }
    else if (ch == "," && !q) { f[++n] = cur; cur = "" } else cur = cur ch }
  f[++n] = cur; return n }'
awk "$clean $CSV"'
NR > 1 { n = csv($0, f); idx = f[1]; grp = f[n]; d = clean(f[2]); if (length(d) > 150) d = substr(d, 1, 150)
  print "interrupt\tintr_" grp "_" idx "\tsysins:interrupts:" idx "\t" d "\tctl\t1\t" f[5] " " f[3] }' "$sys/interrupts.csv" > "$tmp.int"
awk "$clean $CSV"'
NR > 1 { n = csv($0, f); grp = f[n]; d = clean(f[2]); nm = ""
  if (match(d, /SIG[A-Z0-9_]+/)) nm = substr(d, RSTART, RLENGTH); else nm = "group_" grp
  cnt[nm]++; if (!(nm in first)) { first[nm] = f[1]; desc[nm] = (length(d) > 120 ? substr(d, 1, 120) : d); ord[++no] = nm } }
END { for (i = 1; i <= no; i++) { nm = ord[i]; print "signal\tsig_" nm "\tsysins:signals:" first[nm] "\t" desc[nm] "\tctl\t1\toccurs in " cnt[nm] " target rows" } }' "$sys/signals.csv" > "$tmp.sig"
awk "$clean $CSV"'
NR > 1 { n = csv($0, f); grp = f[n]; d = clean(f[2]); nm = ""
  if (match(d, /0x[0-9A-Fa-f]+: /)) { nm = "hresult_" substr(d, RSTART+2, RLENGTH-4) }
  else if (match(d, /E[A-Z0-9]{3,}/)) nm = substr(d, RSTART, RLENGTH)
  else nm = "group_" grp
  cnt[nm]++; if (!(nm in first)) { first[nm] = f[1]; desc[nm] = (length(d) > 120 ? substr(d, 1, 120) : d); ord[++no] = nm } }
END { for (i = 1; i <= no; i++) { nm = ord[i]; print "error_hook\terr_" nm "\tsysins:errors:" first[nm] "\t" desc[nm] "\tctl\t1\toccurs in " cnt[nm] " target rows" } }' "$sys/errors.csv" > "$tmp.err"
awk "$clean $CSV"'
NR > 1 { n = csv($0, f); grp = f[n]; cnt[grp]++; if (!(grp in first)) { first[grp] = f[1]; ord[++no] = grp } }
END { for (i = 1; i <= no; i++) { g = ord[i]; print "syscall_class\tsysfam_" g "\tsysins:syscalls:" first[g] "\tsystem call family " g "\tctl\t1\t" cnt[g] " rows in the table" } }' "$sys/syscalls.csv" > "$tmp.scl"
awk "$clean $CSV"'
NR > 1 { n = csv($0, f); grp = f[n]; cnt[grp]++; if (!(grp in first)) { first[grp] = f[1]; ord[++no] = grp } }
END { for (i = 1; i <= no; i++) { g = ord[i]; k = "system_op"
  if (g ~ /simd|vector|avx|sse|neon|sve|altivec|vsx|mmx|rvv|lasx|lsx|msa|helium|tensor|matrix|amx/) k = "simd_op"
  else if (g ~ /crypto|aes|sha|sm3|sm4|pclmul|aead/) k = "crypto_op"
  else if (g ~ /float|fpu|x87|vfp|fp_/) k = "float_op"
  print k "\tinsgrp_" g "\tsysins:instructions:" first[g] "\tinstruction group " g "\tctl\t0\t" cnt[g] " rows in the table" } }' "$sys/instructions.csv" > "$tmp.ins"

# 4. curated rows and cross products
awk -F'|' '/^#/ || NF < 7 { next } { print $1 "\t" $2 "\tcurated:" $3 "\t" $4 "\t" $5 "\t" $6 "\t" $7 }' "$here/curated.table" > "$tmp.cur"
awk -F';' '/^#/ || NF < 7 { next }
{ no = split($3, ops, ","); nv = split($4, vs, ",")
  for (i = 1; i <= no; i++) for (j = 1; j <= nv; j++) print $1 "\t" $2 "." ops[i] "." vs[j] "\texpand:" $2 "\t" $7 ": " ops[i] ", variant " vs[j] "\t" $5 "\t" $6 "\t" }' "$here/expand.table" > "$tmp.exp"

# 5. assemble in fixed order, drop duplicate (kind,name), assign dense ids
cat "$tmp.vbf" "$tmp.cons" "$tmp.syn" "$tmp.dun" "$tmp.dty" "$tmp.con" "$tmp.int" "$tmp.sig" "$tmp.err" "$tmp.scl" "$tmp.ins" "$tmp.cur" "$tmp.exp" > "$tmp"
rm -f "$tmp.vbf" "$tmp.cons" "$tmp.syn" "$tmp.dun" "$tmp.dty" "$tmp.con" "$tmp.int" "$tmp.sig" "$tmp.err" "$tmp.scl" "$tmp.ins" "$tmp.cur" "$tmp.exp"
mkdir -p "$(dirname "$out")"
ledger=${LEDGER:-"$here/ledger.table"}
[ -f "$ledger" ] || { echo "# ledger.table : frozen append-only id ledger of catalog.table (ids never change and are never reused; new rows are appended by gen_catalog.sh)" > "$ledger"; echo "# id|kind|name|source" >> "$ledger"; }
# ids come from the ledger by (kind,name); unseen rows get max+1 and are appended to the ledger; rows no longer generated stay in the ledger as retired ids
awk -F'\t' -v ledger="$ledger" -v lout="$tmp.ledger" -v retired="$here/retired.table" '
  BEGIN { FS = "\t"
    while ((getline line < ledger) > 0) { if (line ~ /^#/) continue; split(line, f, "|"); id[f[2] SUBSEP f[3]] = f[1] + 0; src[f[2] SUBSEP f[3]] = f[4]; if (f[1] + 0 > mx) mx = f[1] + 0 }
    while ((getline line < retired) > 0) { if (line ~ /^#/ || line == "") continue; split(line, g, "|"); nret++; rk[nret] = g[1]; ro[nret] = g[2]; rn[nret] = g[3] } }
  { k = $1 SUBSEP $2; if (k in s) next; s[k] = 1
    if (k in id) n = id[k]; else { n = ++mx; printf "%d|%s|%s|%s\n", n, $1, $2, $3 >> lout }
    lay = ($1 == "dtype" || $1 == "container") ? 1 : 0
    printf "%d|%s|%s|%s|%s|%s|%s|%s|%d\n", n, $1, $2, $3, $4, ($5 == "" ? "-" : $5), ($6 == "" ? 0 : $6), $7, lay > (tmp "x") }
  END { for (i = 1; i <= nret; i++) { k = rk[i] SUBSEP ro[i]
      if ((k in id) && !(k in s)) printf "%d|%s|%s|%s|retired alias of %s (the ledger id and the generated dictionary rows are kept)|-|%d|retired alias, superseded by %s|0\n", id[k], rk[i], ro[i], src[k], rn[i], (rk[i] == "dunder" ? 1 : 0), rn[i] > (tmp "x") } }
' tmp="$tmp" "$tmp" > /dev/null
{
  echo "# catalog.table : master construct catalog, generated by tools/dictionary/gen_catalog.sh (do not edit by hand); ids come from tools/dictionary/ledger.table (frozen, append-only)"
  echo "# id|kind|name|source|description|operand_shape|needs_runtime|notes|layout_only"
  sort -t'|' -k1,1n "$tmp"x
} > "$out"
[ -f "$tmp.ledger" ] && cat "$tmp.ledger" >> "$ledger"
rm -f "$tmp"x "$tmp.ledger"
rm -f "$tmp.sorted"
echo "catalog rows: $(grep -vc '^#' "$out") -> $out"
