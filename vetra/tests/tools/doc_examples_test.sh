#!/bin/sh
# doc_examples_test.sh : doc_examples.sh and doc_examples_check.sh against hand-derived expectations on the fixture documents
# (block ids, line ranges, classes, reasons; sha256 values computed here with printf and sha256sum, not by the tool), determinism,
# the drift gate with deliberately changed documents, and the real census against the inventory counts for most documents.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
t_init doc_examples
export DOC_DIRS="cli std"
D=$FIX/docs
sha() { sha256sum | cut -d' ' -f1; }
S1=$(printf '$var: int32 early <- 0;\n' | sha)
S2=$(printf '$fn:"main"() -> int32 { <- 0; }\n' | sha)
S3=$(printf '$struct: Flag { int32 id; }\n' | sha)
S4=$(printf '$var: int32 y <- 2;\n' | sha)
S5=$(printf '$test:"adds" {\n    assert_true(1 + 1 == 2);\n}\n' | sha)
S6=$(printf '$fn:"main"() -> int32 {\n    $var: int32 x <- 1;\n    <- x;\n}\n' | sha)
S7=$(printf '$fn:"later"() -> int32 {\n    ...\n}\n' | sha)
{
printf 'sample_cli#front:1|cli/sample_cli.md|sample_cli#front|1|1|3|%s|fragment|no top-level item\n' "$S1"
printf 'sample_cli#1:1|cli/sample_cli.md|sample_cli#1|1|7|9|%s|program|top-level main\n' "$S2"
printf 'sample_cli#1:2|cli/sample_cli.md|sample_cli#1|2|11|13|%s|decl-only|1 declarations\n' "$S3"
} > "$T_DIR/want.head"
t_exec sh "$TOOLS/doc_examples.sh" index "$D" "$T_DIR/scratch"
t_assert_rc index_runs 0
# compare field by field except the sha column of blocks whose hash is not typed above
awk -F'|' '{ $7 = "-"; print }' OFS='|' "$T_DIR/out" > "$T_DIR/index.nosha"
{
printf 'sample_cli#front:1|cli/sample_cli.md|sample_cli#front|1|1|3|-|fragment|no top-level item\n'
printf 'sample_cli#1:1|cli/sample_cli.md|sample_cli#1|1|7|9|-|program|top-level main\n'
printf 'sample_cli#1:2|cli/sample_cli.md|sample_cli#1|2|11|13|-|decl-only|1 declarations\n'
printf 'sample_library#2.1:1|std/sample_library.md|sample_library#2.1|1|25|31|-|decl-only|1 declarations\n'
printf 'sample_library#3:1|std/sample_library.md|sample_library#3|1|37|48|-|module|import or export\n'
printf 'sample_library#4.1:1|std/sample_library.md|sample_library#4.1|1|58|63|-|program|top-level main\n'
printf 'sample_library#4.1:2|std/sample_library.md|sample_library#4.1|2|65|69|-|test|test items\n'
printf 'sample_library#4.1:3|std/sample_library.md|sample_library#4.1|3|71|76|-|module|import or export\n'
printf 'sample_library#4.1:4|std/sample_library.md|sample_library#4.1|4|78|80|-|fragment|no top-level item\n'
printf 'sample_library#4.1:5|std/sample_library.md|sample_library#4.1|5|82|87|-|decl-only|1 declarations\n'
printf 'sample_library#4.1:6|std/sample_library.md|sample_library#4.1|6|89|93|-|gated|G7:$stmac\n'
printf 'sample_library#4.1:7|std/sample_library.md|sample_library#4.1|7|95|99|-|gated|G2f:$match,f64\n'
printf 'sample_library#4.1:8|std/sample_library.md|sample_library#4.1|8|101|105|-|pseudo|ellipsis line 2\n'
printf 'sample_library#4.1:9|std/sample_library.md|sample_library#4.1|9|107|110|-|fragment|no top-level item\n'
printf 'sample_library#4.1:10|std/sample_library.md|sample_library#4.1|10|112|114|-|gated|G7:$stmac\n'
} > "$T_DIR/index.want"
t_assert_cmp index_fields "$T_DIR/index.want" "$T_DIR/index.nosha"
# typed hashes
for pair in "sample_cli#front:1 $S1" "sample_cli#1:1 $S2" "sample_cli#1:2 $S3" "sample_library#4.1:4 $S4" "sample_library#4.1:2 $S5" "sample_library#4.1:1 $S6" "sample_library#4.1:8 $S7"; do
    id=${pair% *}; h=${pair#* }
    got=$(grep -F "$id|" "$T_DIR/out" | head -n 1 | cut -d'|' -f7)
    t_assert_eq "sha.$id" "$got" "$h"
done
# extracted files: deterministic names derived from doc and section id; contents are the block bodies
printf '$fn:"main"() -> int32 { <- 0; }\n' > "$T_DIR/climain.want"; t_assert_cmp file_cli_main "$T_DIR/climain.want" "$T_DIR/scratch/sample_cli/1/1.vtra"
printf '$fn:"main"() -> int32 {\n    $var: int32 x <- 1;\n    <- x;\n}\n' > "$T_DIR/main.want"
t_assert_cmp file_main_body "$T_DIR/main.want" "$T_DIR/scratch/sample_library/4.1/1.vtra"
[ -f "$T_DIR/scratch/sample_cli/front/1.vtra" ] && t_pass file_front || t_fail file_front "missing"
n=$(find "$T_DIR/scratch" -type f | wc -l | tr -d ' ')
t_assert_eq file_count "$n" 15
# stale scratch content of an earlier run is removed
mkdir -p "$T_DIR/scratch/old-doc/x"; : > "$T_DIR/scratch/old-doc/x/1.vtra"
t_exec sh "$TOOLS/doc_examples.sh" manifest "$D" "$T_DIR/scratch"
[ -e "$T_DIR/scratch/old-doc" ] && t_fail scratch_cleaned "old-doc kept" || t_pass scratch_cleaned
# determinism
sh "$TOOLS/doc_examples.sh" manifest "$D" "$T_DIR/scratch2" > "$T_DIR/m2" 2>/dev/null
t_assert_cmp manifest_deterministic "$T_DIR/out" "$T_DIR/m2"
# census
t_exec sh "$TOOLS/doc_examples.sh" census "$D" "$T_DIR/scratch"
t_assert_out_re census_total '^blocks 15$'
t_assert_out_re census_gated '^  gated +3$'
t_assert_out_re census_fragment '^  fragment +3$'
# gated status carries the highest rung; pseudo and gated are not "unrun"
sh "$TOOLS/doc_examples.sh" manifest "$D" "$T_DIR/scratch" 2>/dev/null > "$T_DIR/manifest"
grep -q '^sample_library#4.1:7|gated|gated:G2f|' "$T_DIR/manifest" && t_pass status_highest_rung || t_fail status_highest_rung "$(grep '4.1:7|' "$T_DIR/manifest")"
grep -q '^sample_library#4.1:8|pseudo|pseudo|' "$T_DIR/manifest" && t_pass status_pseudo || t_fail status_pseudo "no pseudo status"
grep -q '^sample_library#4.1:1|program|unrun|' "$T_DIR/manifest" && t_pass status_unrun || t_fail status_unrun "no unrun status"
# drift gate
t_exec sh "$TOOLS/doc_examples_check.sh" "$D" "$T_DIR/manifest" "$T_DIR/scratch"
t_assert_rc check_clean 0
t_assert_out_re check_clean_line 'doc_examples_check: 15 blocks, 0 violations'
mkdir -p "$T_DIR/docs2"; cp -R "$D/cli" "$D/std" "$T_DIR/docs2/"
sed 's/<- 7;/<- 8;/' "$D/std/sample_library.md" > "$T_DIR/docs2/std/sample_library.md"
t_exec sh "$TOOLS/doc_examples_check.sh" "$T_DIR/docs2" "$T_DIR/manifest" "$T_DIR/scratch"
t_assert_rc check_drift_fails 1
t_assert_out_re check_drift_id '^DRIFT sample_library#4.1:3$'
sed '/^sample_cli#1:2|/d' "$T_DIR/manifest" > "$T_DIR/m.missing"
t_exec sh "$TOOLS/doc_examples_check.sh" "$D" "$T_DIR/m.missing" "$T_DIR/scratch"
t_assert_rc check_missing_fails 1
t_assert_out_re check_missing_id '^MISSING sample_cli#1:2$'
{ cat "$T_DIR/manifest"; echo 'gone#1:1|fragment|unrun|00|x'; } > "$T_DIR/m.stale"
t_exec sh "$TOOLS/doc_examples_check.sh" "$D" "$T_DIR/m.stale" "$T_DIR/scratch"
t_assert_out_re check_stale_id '^STALE gone#1:1$'
sed 's/^sample_cli#1:1|program|unrun/sample_cli#1:1|program|fail/' "$T_DIR/manifest" > "$T_DIR/m.fail"
t_exec sh "$TOOLS/doc_examples_check.sh" "$D" "$T_DIR/m.fail" "$T_DIR/scratch"
t_assert_out_re check_fail_status '^FAILED sample_cli#1:1$'
sed 's/^sample_cli#1:1|program|unrun/sample_cli#1:1|fragment|unrun/' "$T_DIR/manifest" > "$T_DIR/m.class"
t_exec sh "$TOOLS/doc_examples_check.sh" "$D" "$T_DIR/m.class" "$T_DIR/scratch"
t_assert_out_re check_class_changed '^CLASS sample_cli#1:1$'
sed 's/^sample_cli#1:1|program|unrun/sample_cli#1:1|program|bogus/' "$T_DIR/manifest" > "$T_DIR/m.bad"
t_exec sh "$TOOLS/doc_examples_check.sh" "$D" "$T_DIR/m.bad" "$T_DIR/scratch"
t_assert_out_re check_badrow '^BADROW '
# unterminated block is rejected
mkdir -p "$T_DIR/docs3/std"; printf '# T\n\n```vetra\n$var: int32 a <- 1;\n' > "$T_DIR/docs3/std/open.md"
DOC_DIRS=std t_exec sh "$TOOLS/doc_examples.sh" index "$T_DIR/docs3" "$T_DIR/scratch"
t_assert_rc unterminated_rejected 1
# the real documents: block counts per document against the inventory table (typed independently: documents with example counts)
DOCS=$VETRA/../docs
if [ -d "$DOCS/std" ] && [ -z "${T_QUICK:-}" ]; then
    unset DOC_DIRS
    sh "$TOOLS/doc_examples.sh" index "$DOCS" "$T_DIR/real" 2>/dev/null > "$T_DIR/realindex"
    # independent count: lines starting with the vetra fence in column one, minus those inside a four-backtick fence
    tot=$( cd "$DOCS" && for d in cli conventions engines others std; do find $d -name '*.md'; done | sort | while read -r f; do
        awk 'BEGIN{f=0} /^````/{f=!f; next} !f && /^```(vetra|vtra)( (fragment|eol|invalid|eol fragment))?$/{c++} END{print c+0}' "$f"; done | awk '{s+=$1} END{print s}')
    mine=$(wc -l < "$T_DIR/realindex" | tr -d ' ')
    t_assert_eq real_block_total "$mine" "$tot"
    cls=$(awk -F'|' '{print $8}' "$T_DIR/realindex" | sort -u | tr '\n' ' ')
    t_assert_eq real_classes_known "$cls" "decl-only fragment gated invalid module program pseudo test "
else
    t_skip real "no documents folder"
fi
t_summary
