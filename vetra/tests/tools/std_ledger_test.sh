#!/bin/sh
# std_ledger_test.sh : the ledger tools of platform/vdk/tools/std_ledger on small samples (header line, 13 columns, unique ids, controlled vocabulary,
# determinism of two runs, append-only behaviour), check_pdf_inventory.sh on a miniature ledger directory with mutations, and the committed ledgers of docs/std/ledger.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
t_init std_ledger
SL=$TOOLS/../platform/vdk/tools/std_ledger
[ -d "$SL" ] || SL=$VETRA/platform/vdk/tools/std_ledger
LEDGER=$VETRA/../docs/std/ledger
KINDS=" function method class struct type typedef enum enumerator constant variable macro template operator trait namespace intrinsic iterator algorithm container property decorator exception interface header abi_rule syscall asm_sequence "
AREAS=" text strings numbers math random time files os processes threads async sync memory containers algorithms iterators functional io streams formatting regex encoding serialization compression crypto hashing net http db sql unicode locale errors reflection types testing logging cli terminal graphics audio image ml linalg signals ffi build other "
STATUSES=" unmapped built subset stub blocked out_of_scope "
HDR=$(printf 'id\tlanguage\tunit\tname\tkind\tsignature\tarity\tarea\tvetra_module\tvetra_name\tstatus\ttest\tnotes')

# validate FILE NAME: header, 13 columns, unique ids, vocabulary
validate() {
    f=$1; n=$2
    if [ "$(head -1 "$f")" = "$HDR" ]; then t_pass "$n/header"; else t_fail "$n/header" "header line differs"; fi
    bad=$(awk -F'\t' 'NR > 1 && NF != 13 { c++ } END { print c + 0 }' "$f")
    t_assert_eq "$n/columns" "$bad" 0
    dup=$(awk -F'\t' 'NR > 1 { if ($1 in s) c++; s[$1] = 1 } END { print c + 0 }' "$f")
    t_assert_eq "$n/unique_ids" "$dup" 0
    bk=$(awk -F'\t' -v ok="$KINDS" 'NR > 1 && index(ok, " " $5 " ") == 0 { c++ } END { print c + 0 }' "$f")
    t_assert_eq "$n/kind_vocabulary" "$bk" 0
    ba=$(awk -F'\t' -v ok="$AREAS" 'NR > 1 && index(ok, " " $8 " ") == 0 { c++ } END { print c + 0 }' "$f")
    t_assert_eq "$n/area_vocabulary" "$ba" 0
    bs=$(awk -F'\t' -v ok="$STATUSES" 'NR > 1 && index(ok, " " $11 " ") == 0 { c++ } END { print c + 0 }' "$f")
    t_assert_eq "$n/status_vocabulary" "$bs" 0
    be=$(awk -F'\t' 'NR > 1 && ($1 == "" || $3 == "" || $4 == "") { c++ } END { print c + 0 }' "$f")
    t_assert_eq "$n/nonempty_key" "$be" 0
}

# --- sample run: C (three headers), Java (one module), Fortran (all), C++ (two headers) ---
printf 'string.h\tiso\nstdlib.h\tiso\nsys/stat.h\tposix\n' > "$T_DIR/c.list"
printf 'vector\nstring\n' > "$T_DIR/cpp.list"
O=$T_DIR/led
t_exec sh "$SL/std_ledger.sh" -o "$O" -l "$T_DIR/c.list" -p "$T_DIR/cpp.list" -m java.logging c java fortran cpp
t_assert_rc sample_run 0
for l in c java fortran cpp; do
    if [ -f "$O/$l.tsv" ]; then validate "$O/$l.tsv" "$l"; else t_fail "$l/exists" "no $O/$l.tsv"; fi
done
rows=$(awk 'END { print NR - 1 }' "$O/c.tsv")
if [ "$rows" -gt 200 ]; then t_pass c_sample_rows; else t_fail c_sample_rows "only $rows rows"; fi
if grep -q "^c:string.h:memcpy	" "$O/c.tsv"; then t_pass c_known_function; else t_fail c_known_function "memcpy of string.h missing"; fi
if grep -q "^java:java.util.logging:Logger.getLogger	" "$O/java.tsv" || grep -q "^java:java.util.logging:Logger.getLogger#" "$O/java.tsv"; then t_pass java_known_method; else t_fail java_known_method "Logger.getLogger missing"; fi
if grep -q "^fortran:intrinsic:matmul	" "$O/fortran.tsv"; then t_pass fortran_known_intrinsic; else t_fail fortran_known_intrinsic "matmul missing"; fi
if grep -q "^cpp:.*:std::vector::push_back" "$O/cpp.tsv"; then t_pass cpp_known_member; else t_fail cpp_known_member "std::vector::push_back missing"; fi
nf=$(grep -c 'source=standard-knowledge-unverified' "$O/fortran.tsv"); fr=$(awk 'END { print NR - 1 }' "$O/fortran.tsv")
t_assert_eq fortran_all_flagged "$nf" "$fr"
# determinism: a second run over the existing files changes nothing; a run into an empty directory gives the same files
cp -r "$O" "$T_DIR/led1"
t_exec sh "$SL/std_ledger.sh" -o "$O" -l "$T_DIR/c.list" -p "$T_DIR/cpp.list" -m java.logging c java fortran cpp
t_assert_rc second_run 0
for l in c java fortran cpp; do t_assert_cmp "$l/same_after_second_run" "$T_DIR/led1/$l.tsv" "$O/$l.tsv"; done
t_exec sh "$SL/std_ledger.sh" -o "$T_DIR/led2" -l "$T_DIR/c.list" -m java.logging c java fortran
for l in c java fortran; do t_assert_cmp "$l/same_from_scratch" "$T_DIR/led1/$l.tsv" "$T_DIR/led2/$l.tsv"; done
# append only: a marked row keeps its place and column values when a shorter run is merged afterwards
awk -F'\t' -v OFS='\t' 'NR == 3 { $9 = "mark_module"; $11 = "built" } { print }' "$O/fortran.tsv" > "$T_DIR/f_marked.tsv"
cp "$T_DIR/f_marked.tsv" "$O/fortran.tsv"
t_exec sh "$SL/std_ledger.sh" -o "$O" fortran
t_assert_cmp append_only_keeps_rows "$T_DIR/f_marked.tsv" "$O/fortran.tsv"

# --- check_pdf_inventory.sh on a miniature ledger directory ---
M=$T_DIR/mini; mkdir -p "$M/raw"
{ printf '%s\n' "$HDR"
  printf 'c:string.h:memcpy\tc\tstring.h\tmemcpy\tfunction\tvoid *memcpy(void *, const void *, size_t)\t3\tmemory\t\t\tunmapped\t\torigin=iso\n'
  printf 'c:stdio.h:struct _IO_FILE\tc\tstdio.h\tstruct _IO_FILE\tstruct\tstruct _IO_FILE\t\tio\t\t\tunmapped\t\torigin=iso\n'
  printf 'c:c-headers:<stdio.h>\tc\tc-headers\t<stdio.h>\theader\t<stdio.h>\t\tbuild\t\t\tunmapped\t\t\n'
} > "$M/c.tsv"
printf 'Use <stdio.h> and memcpy(dst, src, n) with struct _IO_FILE here.\n' > "$M/raw/doc_one.txt"
{ printf 'pdf\tpage\tname\tkind\tledger_id\tvetra_module\tvetra_name\tstatus\tnotes\n'
  printf 'doc_one\t1\t<stdio.h>\theader\tc:c-headers:<stdio.h>\t\t\tunmapped\t\n'
  printf 'doc_one\t1\tmemcpy\tfunction\tc:string.h:memcpy\t\t\tunmapped\t\n'
  printf 'doc_one\t1\tstruct _IO_FILE\tstruct\tc:stdio.h:struct _IO_FILE\t\t\tunmapped\t\n'
} > "$M/pdf_inventory.tsv"
t_exec sh "$SL/check_pdf_inventory.sh" -d "$M"
t_assert_rc inventory_clean 0
t_assert_out_re inventory_counts '3 items found, 3 covered, 0 missing'
grep -v 'memcpy' "$M/pdf_inventory.tsv" > "$M/inv2"; cp "$M/pdf_inventory.tsv" "$M/inv_ok"; cp "$M/inv2" "$M/pdf_inventory.tsv"
t_exec sh "$SL/check_pdf_inventory.sh" -d "$M"
t_assert_rc inventory_missing_item 1
t_assert_out_re inventory_missing_named 'missing in doc_one: memcpy'
sed 's/c:string.h:memcpy/c:string.h:nosuch/' "$M/inv_ok" > "$M/pdf_inventory.tsv"
t_exec sh "$SL/check_pdf_inventory.sh" -d "$M"
t_assert_rc inventory_unknown_id 1
awk -F'\t' -v OFS='\t' '$3 == "memcpy" { $5 = "" } { print }' "$M/inv_ok" > "$M/pdf_inventory.tsv"
t_exec sh "$SL/check_pdf_inventory.sh" -d "$M"
t_assert_rc inventory_empty_id 1

# --- committed ledgers ---
if [ -f "$LEDGER/c.tsv" ]; then
    for l in c cpp java fortran; do [ -f "$LEDGER/$l.tsv" ] && validate "$LEDGER/$l.tsv" "committed_$l"; done
    t_exec sh "$SL/check_pdf_inventory.sh" -d "$LEDGER"
    t_assert_rc committed_inventory_complete 0
    for l in c cpp java fortran; do
        [ -f "$LEDGER/$l.tsv" ] || continue
        sh_ot=$(awk -F'\t' 'NR > 1 { n++; if ($8 == "other") o++ } END { printf "%d", (n ? 100 * o / n : 0) <= 5 }' "$LEDGER/$l.tsv")
        t_assert_eq "committed_${l}_other_share" "$sh_ot" 1
    done
else
    t_skip committed_ledgers "docs/std/ledger/c.tsv not found"
fi
t_summary
