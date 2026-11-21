#!/bin/sh
# std_ledger_langs_test.sh : the ledger builders of the Python, Go, Rust, JavaScript and TypeScript libraries (platform/vdk/tools/std_ledger) on small samples of the committed raw dumps
# (header line, 13 columns, unique ids, controlled vocabulary, determinism of two runs, append only behaviour), the scanner of the owner documents, and the committed ledgers
# of docs/std/ledger (vocabulary, ids unique across all ledger files, share of area other, owner document coverage).
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
t_init std_ledger_langs
SL=$TOOLS/../platform/vdk/tools/std_ledger
[ -d "$SL" ] || SL=$VETRA/platform/vdk/tools/std_ledger
LEDGER=$VETRA/../docs/std/ledger
RAW=$LEDGER/raw
KINDS=" function method class struct type typedef enum enumerator constant variable macro template operator trait namespace intrinsic iterator algorithm container property decorator exception interface header abi_rule syscall asm_sequence "
AREAS=" text strings numbers math random time files os processes threads async sync memory containers algorithms iterators functional io streams formatting regex encoding serialization compression crypto hashing net http db sql unicode locale errors reflection types testing logging cli terminal graphics audio image ml linalg signals ffi build other "
STATUSES=" unmapped built subset stub blocked out_of_scope "
HDR=$(printf 'id\tlanguage\tunit\tname\tkind\tsignature\tarity\tarea\tvetra_module\tvetra_name\tstatus\ttest\tnotes')

validate() {
    f=$1; n=$2
    if [ "$(head -1 "$f")" = "$HDR" ]; then t_pass "$n/header"; else t_fail "$n/header" "header line differs"; fi
    t_assert_eq "$n/columns" "$(awk -F'\t' 'NR > 1 && NF != 13 { c++ } END { print c + 0 }' "$f")" 0
    t_assert_eq "$n/unique_ids" "$(awk -F'\t' 'NR > 1 { if ($1 in s) c++; s[$1] = 1 } END { print c + 0 }' "$f")" 0
    t_assert_eq "$n/kind_vocabulary" "$(awk -F'\t' -v ok="$KINDS" 'NR > 1 && index(ok, " " $5 " ") == 0 { c++ } END { print c + 0 }' "$f")" 0
    t_assert_eq "$n/area_vocabulary" "$(awk -F'\t' -v ok="$AREAS" 'NR > 1 && index(ok, " " $8 " ") == 0 { c++ } END { print c + 0 }' "$f")" 0
    t_assert_eq "$n/status_vocabulary" "$(awk -F'\t' -v ok="$STATUSES" 'NR > 1 && index(ok, " " $11 " ") == 0 { c++ } END { print c + 0 }' "$f")" 0
    t_assert_eq "$n/id_prefix" "$(awk -F'\t' 'NR > 1 { p = $1; sub(/:.*$/, "", p); if (p != $2) c++ } END { print c + 0 }' "$f")" 0
}

# --- samples of the committed raw dumps: determinism, shape, append only ---
O=$T_DIR/led; mkdir -p "$O"
for spec in python:python_stdlib.tsv go:go_std.tsv rust:rust_std.tsv javascript:javascript_node.tsv typescript:typescript_lib.tsv; do
    l=${spec%%:*}; r=${spec#*:}
    if [ -f "$RAW/$r" ]; then
        head -400 "$RAW/$r" > "$O/$l.raw"
        t_exec sh "$SL/ledger_build.sh" "$l" "$O/$l.raw" -o "$O/$l.tsv"
        t_assert_rc "$l/build" 0
        validate "$O/$l.tsv" "$l/sample"
        cp "$O/$l.tsv" "$O/$l.first"
        rm -f "$O/$l.tsv"
        t_exec sh "$SL/ledger_build.sh" "$l" "$O/$l.raw" -o "$O/$l.tsv"
        t_assert_cmp "$l/deterministic" "$O/$l.first" "$O/$l.tsv"
        t_exec sh "$SL/ledger_build.sh" "$l" "$O/$l.raw" -o "$O/$l.tsv"
        t_assert_cmp "$l/second_run_unchanged" "$O/$l.first" "$O/$l.tsv"
    else
        t_skip "$l/sample" "no raw dump $r"
    fi
done
# append only: a marked row keeps its place and values; a new raw row is appended at the end
if [ -f "$O/go.tsv" ]; then
    awk -F'\t' -v OFS='\t' 'NR == 3 { $9 = "mark_module"; $11 = "built" } { print }' "$O/go.tsv" > "$O/go.marked"
    cp "$O/go.marked" "$O/go.tsv"
    printf 'zzz_unit\tZZZ_Name\tfunction\tfunc ZZZ_Name()\t0\tnote\n' >> "$O/go.raw"
    t_exec sh "$SL/ledger_build.sh" go "$O/go.raw" -o "$O/go.tsv"
    head -n "$(awk 'END { print NR }' "$O/go.marked")" "$O/go.tsv" > "$O/go.head"
    t_assert_cmp append_keeps_rows "$O/go.marked" "$O/go.head"
    t_assert_eq append_new_row_last "$(tail -1 "$O/go.tsv" | cut -f1)" "go:zzz_unit:ZZZ_Name"
fi
# overload rule: the second row of the same unit and name gets #2
printf 'u\tf\tfunction\tf(int)\t1\t\nu\tf\tfunction\tf(str)\t1\t\n' > "$O/ov.raw"
t_exec sh "$SL/ledger_build.sh" python "$O/ov.raw" -o "$O/ov.tsv"
t_assert_eq overload_ids "$(cut -f1 "$O/ov.tsv" | tail -2 | tr '\n' ' ')" "python:u:f python:u:f#2 "
# unknown kind is refused
printf 'u\tg\tbogus_kind\tg()\t0\t\n' > "$O/bad.raw"
t_exec sh "$SL/ledger_build.sh" python "$O/bad.raw" -o "$O/bad.tsv"
t_assert_rc unknown_kind_refused 3

# --- scanner of the extracted text of an owner document ---
printf 'Notes\n\nCaching Libraries: cachetools is useful\n    pip install cachetools\nimport functools\n#include <vector>\nuse std::deque here\n\fSecond page\nimport asyncio\n' > "$T_DIR/doc.txt"
t_exec sh "$SL/scan_pdf_text.sh" "$T_DIR/doc.txt"
t_assert_rc scan_runs 0
t_assert_out_re scan_pip_install 'cachetools	python	library'
t_assert_out_re scan_import_page_two '^2	asyncio	python	module'
t_assert_out_re scan_include 'vector	cpp	header'
t_assert_out_re scan_std_name 'std::deque	cpp	template'

# --- committed ledgers ---
if [ -f "$LEDGER/python.tsv" ]; then
    for l in python go rust javascript typescript; do
        for f in "$LEDGER/$l.tsv" "$LEDGER/${l}_libraries.tsv"; do
            [ -f "$f" ] || continue
            b=$(basename "$f" .tsv)
            validate "$f" "committed_$b"
        done
        sh_ot=$(awk -F'\t' 'NR > 1 { n++; if ($8 == "other") o++ } END { printf "%d", (n ? 100 * o / n : 0) <= 5 }' "$LEDGER/$l.tsv")
        t_assert_eq "committed_${l}_other_share" "$sh_ot" 1
    done
    [ -f "$LEDGER/topics.tsv" ] && validate "$LEDGER/topics.tsv" committed_topics
    # ids are unique across all ledger files (the libraries ledgers extend the language ledgers)
    dupall=$(for f in "$LEDGER"/*.tsv; do case $f in */pdf_inventory.tsv) continue ;; esac; awk -F'\t' 'FNR > 1 { print $1 }' "$f"; done | sort | uniq -d | wc -l)
    t_assert_eq ids_unique_across_files "$dupall" 0
    for l in python go rust javascript typescript; do
        n=$(awk 'END { print NR - 1 }' "$LEDGER/$l.tsv")
        if [ "$n" -gt 500 ]; then t_pass "committed_${l}_rows"; else t_fail "committed_${l}_rows" "only $n rows"; fi
    done
    grep -q '^python:os.path:basename	' "$LEDGER/python.tsv" && t_pass python_known_function || t_fail python_known_function "os.path.basename missing"
    grep -q '^go:strings:Builder	' "$LEDGER/go.tsv" && t_pass go_known_type || t_fail go_known_type "strings.Builder missing"
    grep -q '^rust:std::vec:Vec	' "$LEDGER/rust.tsv" && t_pass rust_known_type || t_fail rust_known_type "std::vec::Vec missing"
    grep -q '^javascript:Array:from	' "$LEDGER/javascript.tsv" && t_pass javascript_known_static || t_fail javascript_known_static "Array.from missing"
    grep -q '^typescript:lib.es5:Partial' "$LEDGER/typescript.tsv" && t_pass typescript_known_utility || t_fail typescript_known_utility "Partial missing"
    # the committed inventory covers every name of the owner documents handled by these tools
    t_exec sh "$SL/check_pdf_inventory.sh" -d "$LEDGER"
    t_assert_rc committed_inventory_complete 0
else
    t_skip committed_ledgers "docs/std/ledger/python.tsv not found"
fi
t_summary
