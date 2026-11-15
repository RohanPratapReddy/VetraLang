#!/bin/sh
# doc_sections_test.sh : doc_sections.awk against hand-derived section ids, kinds and gates, plus the real documents against the
# heading counts of the inventory (typed from the inventory table, an independent count).
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
t_init doc_sections
TAB=$(printf '\t')
want=$T_DIR/want
{
printf 'sample-library#sample-library-std-sample\t1\t1\tnormative\t-\tnormative\tSAMPLE LIBRARY ($std::sample)\n'
printf 'sample-library#table-of-contents\t2\t3\tinformative\t-\tinformative\tTable of contents\n'
printf 'sample-library#1\t1\t6\tinformative\t-\tinformative\t1. OVERVIEW AND ARCHITECTURE\n'
printf 'sample-library#1.1\t2\t8\tvmem\tG9\tvmem\t1.1 Allocation tiers\n'
printf 'sample-library#1.1.1\t3\t10\tnormative\t-\tnormative\t1.1.1 Details\n'
printf 'sample-library#1.notes\t2\t12\tnormative\t-\tnormative\tNotes\n'
printf 'sample-library#2\t1\t14\terrors\t-\terrors\t2. ERRORS AND CODES\n'
printf 'sample-library#2.1\t2\t16\terrors\t-\terrors\t2.1 Error table (E1001)\n'
printf 'sample-library#3\t1\t33\texport\tG4a\texport\t3. EXPORT DECLARATIONS ($export)\n'
printf 'sample-library#3.notes\t2\t50\tnormative\t-\tnormative\tNotes\n'
printf 'sample-library#3.notes-2\t2\t52\tnormative\t-\tnormative\tNotes\n'
printf 'sample-library#4\t1\t54\texample\t-\texample\t4. WORKED EXAMPLES\n'
printf 'sample-library#4.1\t2\t56\tstmac\tG7,G8\tstmac,async\t4.1 Async pipeline ($stmac)\n'
printf 'sample-library#5C.2\t2\t132\texample\t-\texample\t5C.2 Worked numbered forms\n'
printf 'sample-library#2C-2E\t2\t134\tnormative\t-\tnormative\t2C-2E. Range heading\n'
printf 'sample-library#appendix\t1\t136\tnormative\t-\tnormative\tAppendix\n'
} > "$want"
for a in awk mawk; do
    command -v $a > /dev/null 2>&1 || { t_skip "fixture.$a" "no $a"; continue; }
    ( cd "$FIX/docs" && $a -f "$TOOLS/doc_common.awk" -f "$TOOLS/doc_sections.awk" std/sample-library.md ) > "$T_DIR/out"
    t_assert_out_file "fixture.$a" "$want"
done
( cd "$FIX/docs" && awk -f "$TOOLS/doc_common.awk" -f "$TOOLS/doc_sections.awk" cli/sample-cli.md ) > "$T_DIR/out"
printf 'sample-cli#1\t1\t5\tnormative\t-\tnormative\t1. COMMANDS\n' > "$T_DIR/cli.want"
t_assert_out_file cli_fixture "$T_DIR/cli.want"
# determinism and uniqueness of ids over the real documents
DOCS=$VETRA/../docs
if [ -d "$DOCS/std" ] && [ -z "${T_QUICK:-}" ]; then
    ( cd "$DOCS" && for d in cli conventions engines others std; do find $d -name '*.md'; done | sort ) > "$T_DIR/files"
    # shellcheck disable=SC2046
    ( cd "$DOCS" && awk -f "$TOOLS/doc_common.awk" -f "$TOOLS/doc_sections.awk" $(cat "$T_DIR/files") ) > "$T_DIR/real1"
    # shellcheck disable=SC2046
    ( cd "$DOCS" && awk -f "$TOOLS/doc_common.awk" -f "$TOOLS/doc_sections.awk" $(cat "$T_DIR/files") ) > "$T_DIR/real2"
    t_assert_cmp real_deterministic "$T_DIR/real1" "$T_DIR/real2"
    dups=$(cut -f1 "$T_DIR/real1" | sort | uniq -d | wc -l | tr -d ' ')
    t_assert_eq real_ids_unique "$dups" 0
    ndocs=$(cut -f1 "$T_DIR/real1" | sed 's/#.*//' | sort -u | wc -l | tr -d ' ')
    if [ "$ndocs" -ge 167 ]; then t_pass real_doc_count; else t_fail real_doc_count "only $ndocs documents"; fi
    # independent heading count of two documents: level 1 to 3 headings outside fences, counted with a different method (grep + fence parity)
    for stem in std/core/std-mem-library std/core/std-sync-library; do
        n=$(awk 'BEGIN{f=0} /^```/{f=!f; next} !f && /^#{1,3} /{c++} END{print c+0}' "$DOCS/$stem.md" 2> /dev/null)
        n=${n:-0}
        b=$(basename "$stem")
        m=$(grep -c "^$b#" "$T_DIR/real1")
        t_assert_eq "real_headings_$b" "$m" "$n"
    done
else
    t_skip real "no documents folder"
fi
t_summary
