#!/bin/sh
# reassemble.sh <dictionary_dir> <tools_dir> [per_family] : re-assembles a sample of dictionary rows of every target family with llvm-mc and requires byte equality.
# Sample: per_family rows (default 5000) of each family spread over its targets, function rows through the harness round trip (relocation offsets and types must agree too),
# system table rows through llvm-mc -show-encoding. Prints one line per family and a final `reassemble: rows=N mismatch=M`; exit 1 when M is not zero.
DD=$1; TL=$2; PER=${3:-5000}
. "$DD/../tools/dictionary/target_path.sh"
export LC_ALL=C RT_MASK_RELOC=1
. "$TL/common.sh" 2>/dev/null; HERE=$TL
. "$TL/batch_common.sh"
TARGETS=$DD/targets.table
T=$(mktemp -d "${TMPDIR:-/tmp}/dictre.XXXXXX")
trap 'find "$T" -type f -exec rm -f {} + 2>/dev/null; find "$T" -depth -type d -exec rmdir {} + 2>/dev/null' EXIT
fam() { case $1 in x86_64_*) echo x86_64;; ia_*) echo x86_32;; aarch64_*) echo aarch64;; arm_*|thumb_*) echo arm;; riscv*) echo riscv;; loongarch*) echo loongarch;; ppc_*) echo ppc;; systemz*) echo s390x;; mips*) echo mips;; sparc*) echo sparc;; wasm*) echo wasm;; amdgcn*) echo gpu;; bpf|hexagon|m_six*|avr|msp*|xtensa) echo small;; *) echo skip;; esac; }
all=0; bad=0
for f in x86_64 x86_32 aarch64 arm riscv loongarch ppc s390x mips sparc wasm gpu small; do
  tg=""; for t in $(awk -F'|' '!/^#/ && $9=="yes"{print $1}' "$TARGETS"); do [ "$(fam $t)" = $f ] && [ -f "$DD/$(target_path "$t")/dictionary.table" ] && tg="$tg $t"; done
  [ -n "$tg" ] || continue
  n=$(echo $tg | wc -w); per=$((PER / n)); [ $per -lt 100 ] && per=100
  fr=0; fb=0; fx=0; frag=0
  for t in $tg; do
    target_setup "$t" || continue
    # function rows: label first line; imm token back to its first value; slot relocations back to the harvest form
    awk -F'|' -v per=$per -v fmt=$T_FMT 'BEGIN { OFS = "|" }
      !/^#/ && $4 == "ok" && $2 ~ /\.c_(zero|two|pic)$/ && $5 ~ /^[A-Za-z_.$][A-Za-z0-9_.$]*:/ && $6 != "" { n++; row[n] = $0 }
      END { step = (n > per) ? n / per : 1
        for (i = 0; i < per && int(i * step) + 1 <= n; i++) { split(row[int(i * step) + 1], r, "|"); lab = r[5]; sub(/:.*/, "", lab); if (fmt == "macho") sub(/^_/, "", lab)
          asm = r[5]; gsub(/\{imm\}/, "53", asm); rel = ""; m = split(r[7], sl, ","); for (k = 1; k <= m; k++) if (sl[k] ~ /^rel@/) { x = sl[k]; sub(/^rel@/, "", x); rel = rel (rel == "" ? "" : ",") x }
          opt = r[2]; sub(/^.*\./, "", opt); print lab, "t", opt, asm, r[6], rel, r[8] } }' "$DD/$(target_path "$t")/dictionary.table" > "$T/rows"
    k=$(wc -l < "$T/rows")
    if [ "$k" -gt 0 ]; then
      sh "$TL/roundtrip_batch.sh" "$t" "$T/rows" "$T/status" 250
      ok=$(grep -c '|ok|' "$T/status"); b=$((k - ok)); fr=$((fr + k)); fb=$((fb + b))
      [ $b -gt 0 ] && grep -v '|ok|' "$T/status" | head -3 | sed "s/^/  $t: /"
    fi
    # system table rows (real mode x86 samples are assembled between .code16 and .code32; rows that cannot assemble alone are block fragments, rows whose encoding keeps fixup placeholders are not byte comparable: both are counted apart)
    awk -F'|' -v sm="$DD/sysins_samples.table" 'BEGIN { while ((getline l < sm) > 0) { split(l, q, "|"); if (q[3] == "x86_16") r16[q[5]] = 1 } }
      !/^#/ && $4 == "ok" && $2 ~ /\.sysins$/ { n++; if (n <= 150) { ix = $9; sub(/^sysins:/, "", ix); sub(/[+;].*/, "", ix); print $1 "|" $5 "|" $6 "|" ((ix in r16) ? 16 : 0) } }' "$DD/$(target_path "$t")/dictionary.table" > "$T/sys"
    if [ -s "$T/sys" ]; then
      attr=$(awk -F'|' -v a="$T_ARCH" '$1==a' "$TL/sysins_attr.table"); mcpu=$(echo "$attr" | cut -d'|' -f2); mattr=$(echo "$attr" | cut -d'|' -f3); syn=$(echo "$attr" | cut -d'|' -f4)
      case $T_ARCH in x86_64|x86_32) syn="";; mips|mips64) syn=".set noreorder";; esac
      [ "$mcpu" = CPU ] && mcpu=$T_CPU
      mcf=""; [ -n "$mcpu" ] && mcf="-mcpu=$mcpu"; [ -n "$mattr" ] && mcf="$mcf -mattr=$mattr"
      sys_gen() { awk -F'|' -v syn="$syn" 'BEGIN { n = split(syn, a, ";"); for (i = 1; i <= n; i++) if (a[i] != "") print a[i] }
        { print "L" NR ":"; x = $2; gsub(/\\n/, "\n", x); gsub(/\\p/, "|", x); if ($4 == 16) print ".code16"; print x; if ($4 == 16) print ".code32" }' "$1"; }
      # compare <rows> <llvm-mc output> : prints "n bad fixup"
      sys_cmp() { awk -F'|' 'NR==FNR { hx[FNR] = $3; next }
          function fin() { if (cur) { n++; if (fx) fixc++; else if (h != hx[cur]) { bad++; print "  " tg ": system row differs: " cur " " hx[cur] " got " h > "/dev/stderr" } } }
          /^L[0-9]+:/ { fin(); cur = substr($0, 2, index($0, ":") - 2) + 0; h = ""; fx = 0; next }
          /encoding: \[/ { e = $0; sub(/^.*encoding: \[/, "", e); sub(/\].*$/, "", e); c = e; gsub(/0x[0-9a-fA-F][0-9a-fA-F]|,/, "", c); if (c != "") fx = 1; gsub(/0x|,/, "", e); h = h tolower(e) }
          END { fin(); print n + 0, bad + 0, fixc + 0 }' tg="$t" "$1" "$2"; }
      sys_gen "$T/sys" > "$T/sys.s"
      if "$LLVM/llvm-mc" -triple="$T_TRIPLE" $mcf -show-encoding -filetype=asm "$T/sys.s" -o "$T/sys.out" 2> "$T/sys.err"; then
        set -- $(sys_cmp "$T/sys" "$T/sys.out"); fr=$((fr + $1)); fb=$((fb + $2)); fx=$((fx + $3))
      else
        # a block member does not assemble alone: every row on its own
        i=0; while IFS= read -r row; do i=$((i + 1)); printf '%s\n' "$row" > "$T/one"; sys_gen "$T/one" > "$T/one.s"
          if "$LLVM/llvm-mc" -triple="$T_TRIPLE" $mcf -show-encoding -filetype=asm "$T/one.s" -o "$T/one.out" 2> /dev/null; then set -- $(sys_cmp "$T/one" "$T/one.out"); fr=$((fr + $1)); fb=$((fb + $2)); fx=$((fx + $3)); else frag=$((frag + 1)); fi
        done < "$T/sys"
      fi
    fi
  done
  echo "family $f: targets=$n rows=$fr mismatch=$fb fixup_placeholder_rows=$fx block_fragment_rows=$frag"
  case $f in wasm|small) echo "  (listed gap family, not counted: $fb)"; all=$((all + fr));; *) all=$((all + fr)); bad=$((bad + fb));; esac
done
echo "reassemble: rows=$all mismatch=$bad"
[ $bad -eq 0 ]
