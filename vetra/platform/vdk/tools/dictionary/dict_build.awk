# dict_build.awk : joins harvested rows, round-trip status, system table rows and the catalog into dictionary.table lines.
# usage: awk -v dir=WORKDIR -v cat=catalog.table -v app=applicability.table -v arch=A -v os=O -v cpu=C -v abi=ABI -v tgt=ID -v out=FILE -v rep=REPORTFILE -f applic.awk -f dict_build.awk
# WORKDIR holds rows (harvest), status (id|variant|status|detail|assembled hex), norm (id|variant|class|cause|assembled hex), sys (system table rows), fails (function|target|reason)
# dictionary.table: catalog_id|variant|abi|status|asm|hex|slots|clobbers|source_check|note
function slotof(a, b,   i, n, f, l) { n = length(a); if (n != length(b)) return "imm:variable"
  f = 0; l = 0
  for (i = 1; i <= n; i += 2) if (substr(a, i, 2) != substr(b, i, 2)) { if (!f) f = (i + 1) / 2 - 1; l = (i + 1) / 2 - 1 }
  if (!f && substr(a, 1, 2) == substr(b, 1, 2)) return ""
  return "imm@" f ":" (l - f + 1) }
function relslots(r,   n, a, i, p, o) { if (r == "") return ""; n = split(r, a, ","); o = ""
  for (i = 1; i <= n; i++) { split(a[i], p, ":"); o = o (o == "" ? "" : ",") "rel@" p[1] ":" p[2] ":" p[3] }
  return o }
function slotasm(x, v,   t) { t = x; gsub("(^|[^0-9A-Za-z_.])" v "($|[^0-9A-Za-z_])", "&", t)
  # replace the decimal and hexadecimal spellings of the immediate by the slot token
  hv = sprintf("0x%x", v)
  while (match(t, "(^|[^0-9A-Za-z_.])(" v "|" hv ")($|[^0-9A-Za-z_])")) { s = substr(t, RSTART, RLENGTH); m = s; sub(v "|" hv, "{imm}", m); t = substr(t, 1, RSTART - 1) m substr(t, RSTART + RLENGTH) }
  return t }
BEGIN { FS = "|"
  while ((getline l < cat) > 0) { if (l ~ /^#/) continue; split(l, c, "|"); kind[c[1]] = c[2]; nm[c[1]] = c[3]; lay[c[1]] = c[9]; shape[c[1]] = c[6]; ids[++nid] = c[1] }
  while ((getline l < app) > 0) { if (l ~ /^#/) continue; split(l, c, "|"); ap[c[1]] = c[3] }
  f = dir "/status"; while ((getline l < f) > 0) { split(l, c, "|"); k = c[1] SUBSEP c[2]; st[k] = c[3]; if (c[3] != "ok") { ah[k] = c[5] } }
  f = dir "/norm"; while ((getline l < f) > 0) { split(l, c, "|"); k = c[1] SUBSEP c[2]; cls[k] = c[3]; cause[k] = c[4]; nh[k] = c[5]; nr[k] = c[6] }
  f = dir "/fails"; while ((getline l < f) > 0) { split(l, c, "|"); x = c[1]; sub(/^c/, "", x); sub(/_.*/, "", x); if (!(x in fr)) fr[x] = c[3] }
  nout = 0
}
function combo_id(fn,   g, r) { r = fn; sub(/^k_/, "", r); g = r; sub(/_.*/, "", g); sub(/^[^_]*_/, "", r); return "combo." g "." r }
function addrow(cid, var, asm, hex, slots, regs, src, note) { n++; cidx[cid] = 1; have[cid] = 1
  L[n] = cid "|" var "|" abi "|ok|" asm "|" hex "|" slots "|" regs "|" src "|" note; return n }
{ # harvest rows: fn|target|variant|asm|hex|rel|regs
  fn = $1; if (fn !~ /^(c[0-9]+_|k_)/) next; v = $3; asm = $4; hex = $5; rel = $6; regs = $7
  if (fn ~ /^k_/) cid = combo_id(fn); else { cid = fn; sub(/^c/, "", cid); sub(/_.*/, "", cid); tag = fn; sub(/^c[0-9]+_/, "", tag) }
  if (fn ~ /^k_/) tag = "seq"
  k = fn SUBSEP v; s = st[k]
  if (v ~ /^gcc_/) { gh[fn SUBSEP v] = hex; next }
  if (s == "") { tot_unknown++; next }
  total++
  if (s != "ok") { if (cls[k] == "equiv") { hex = nh[k]; rel = nr[k]; src = "llvm-round-trip-normalized:" cause[k]; eq++; eqcause[cause[k]]++ } else { mm++; mmcause[cause[k] == "" ? s : cause[k]]++; next } } else { src = (arch ~ /^nvptx/) ? "llc-ptx-text" : "llvm-round-trip"; ok++ }
  imm = ""
  if (tag ~ /_i[ab]$/) { base = tag; sub(/_i[ab]$/, "", base); isa = (tag ~ /_ia$/); key = cid SUBSEP base SUBSEP v
    if (isa) { ia_hex[key] = hex; ia_asm[key] = asm; ia_rel[key] = rel; ia_regs[key] = regs; ia_src[key] = src; ia_row[key] = addrow(cid, base "." v, asm, hex, relslots(rel), regs, src, "") }
    else { ib_hex[key] = hex; ib_asm[key] = asm; sl = ((key in ia_hex) ? slotof(ia_hex[key], hex) : ""); r = ia_row[key]
      if (r != "") { split(L[r], q, "|"); a1 = slotasm(ia_asm[key], 53); a2 = slotasm(asm, 74); if (a1 == a2) q[5] = a1; q[7] = (sl == "" ? "" : sl) (q[7] != "" && sl != "" ? "," : "") q[7]; q[10] = "immval=53,74" (a1 == a2 ? "" : ";asm_differs")
        L[r] = q[1]; for (z = 2; z <= 10; z++) L[r] = L[r] "|" q[z] } }
    next }
  row = addrow(cid, tag "." v, asm, hex, relslots(rel), regs, src, "")
  rowof[fn SUBSEP v] = row
}
END {
  # gcc provenance and pic duplicates
  for (k in rowof) { split(k, p, SUBSEP); fn = p[1]; v = p[2]
    if (v == "c_two" && ((fn SUBSEP "gcc_two") in gh)) { split(L[rowof[k]], q, "|"); q[9] = q[9] ((gh[fn SUBSEP "gcc_two"] == q[6]) ? "+gcc-diff:equal" : "+gcc-diff:differs"); L[rowof[k]] = q[1]; for (z = 2; z <= 10; z++) L[rowof[k]] = L[rowof[k]] "|" q[z] } }
  for (k in rowof) { split(k, p, SUBSEP); if (p[2] == "c_pic" && ((p[1] SUBSEP "c_two") in rowof)) { a = rowof[p[1] SUBSEP "c_two"]; b = rowof[k]; split(L[a], qa, "|"); split(L[b], qb, "|"); if (qa[6] == qb[6] && qa[7] == qb[7]) { drop[b] = 1; pic[a] = 1 } } }
  # system table rows: fnid|target|sysins|asm|hex|relocs|clobbers|source
  f = dir "/sys"
  while ((getline l < f) > 0) { split(l, c, "|"); cid = c[1]; sub(/^c/, "", cid); sub(/_.*/, "", cid); asm = c[4]; hex = c[5]
    if (hex == "") continue
    r = addrow(cid, "sample" ++scnt[cid] ".sysins", asm, hex, relslots(c[6]), c[7], c[8], ""); sysn++ }
  o = out; printf "" > o
  print "# dictionary.table : target " tgt " ; generated by tools/dictionary/build_target.sh from clang round-trip rows, the system tables and the combo sequences (do not edit)" > o
  print "# catalog_id|variant|abi|status|asm|hex|slots|clobbers|source_check|note" > o
  for (i = 1; i <= n; i++) { if (i in drop) continue; line = L[i]; if (i in pic) { split(line, q, "|"); q[10] = q[10] (q[10] == "" ? "" : ";") "pic=same"; line = q[1]; for (z = 2; z <= 10; z++) line = line "|" q[z] } print line > o }
  # combos present in this target's output get no catalog row; catalog rows without entries: not applicable with a reason
  na = 0
  for (j = 1; j <= nid; j++) { id = ids[j]
    if (id in have) continue
    if (lay[id] == 1) continue
    pr = ap[id]; if (!applies(pr, arch, os, cpu)) { r = "arch_os_scope"; if (ap[id] == "none") r = "no_target_architecture_in_matrix" }
    else if (shape[id] == "ctl" && kind[id] == "vbf_op") r = "container_metadata_record"
    else if (kind[id] == "syscall_class" || kind[id] == "float_op" || kind[id] == "simd_op" || kind[id] == "crypto_op" || kind[id] == "system_op") r = (nm[id] ~ /^(sys_elf_|sys_pe_|sys_perf|sys_linux|sys_boot|sys_page|sys_abi|sys_dwarf|sys_msr|sys_cpuid|sys_x86|sys_pmu|sys_vdso|sys_privilege)/ ? "data_table_group_no_machine_code" : "no_assemblable_sample_for_target_features")
    else r = (arch ~ /^(nvptx|spirv)/) ? "accelerator_kernel_form_required" : (arch == "s390x") ? "harvest_timed_out_listed_gap" : "target_rejects_construct"
    if (id in fr) r = r ":" fr[id]
    print id "|na|" abi "|NOT_APPLICABLE|||||" r "|" > o; na++ }
  # failed functions recorded by name (c<id>_..): ids that failed entirely already get a NOT_APPLICABLE row above with the first reason
  printf "rows=%d ok=%d normalized=%d mismatch=%d sysins=%d not_applicable=%d\n", n, ok, eq, mm, sysn, na > rep
  for (mc in mmcause) print "mismatch_cause|" mc "|" mmcause[mc] > rep
  for (mc in eqcause) print "normalized_cause|" mc "|" eqcause[mc] > rep
}
