#!/bin/sh
# doc_exports_test.sh : doc_exports.awk against the symbols and codes typed from the fixture document, including the traps:
# a code range, a table row inside a fence, legacy ordinals and an export block with trailing comments.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
t_init doc_exports
cat > "$T_DIR/want" <<'EOT'
E|sample-library|sample-library#2.1|E1001
E|sample-library|sample-library#2.1|E10020
L|sample-library|sample-library#2.1|ERR_SAMPLE_001
N|sample-library|sample-library#2.1|ERR_SAMPLE_BAD
N|sample-library|sample-library#2.1|ERR_SAMPLE_ENUM
N|sample-library|sample-library#2.1|ERR_SAMPLE_OTHER
N|sample-library|sample-library#2.1|ERR_SAMPLE_WORSE
X|sample-library|sample-library#3|enum|SampleError
X|sample-library|sample-library#3|fn|run_it
X|sample-library|sample-library#3|fn|stop_it
X|sample-library|sample-library#3|obj|Alpha
X|sample-library|sample-library#3|obj|Beta
EOT
for a in awk mawk; do
    command -v $a > /dev/null 2>&1 || { t_skip "fixture.$a" "no $a"; continue; }
    ( cd "$FIX/docs" && $a -f "$TOOLS/doc_common.awk" -f "$TOOLS/doc_exports.awk" std/sample-library.md cli/sample-cli.md ) | sort > "$T_DIR/out"
    t_assert_out_file "fixture.$a" "$T_DIR/want"
done
# a real document: the export list of the memory library has 52 symbols (18 objects, 14 functions, 14 structs, 5 enums, 1 state machine)
DOCS=$VETRA/../docs
if [ -f "$DOCS/std/core/std-mem-library.md" ] && [ -z "${T_QUICK:-}" ]; then
    ( cd "$DOCS" && awk -f "$TOOLS/doc_common.awk" -f "$TOOLS/doc_exports.awk" std/core/std-mem-library.md ) | grep '^X|' > "$T_DIR/real"
    n=$(wc -l < "$T_DIR/real" | tr -d ' ')
    c=$(sed -n '/^# 9\. EXPORT/,/^# 10\./p' "$DOCS/std/core/std-mem-library.md" | sed -n '/^\$export/,/^}/p' | grep -c '^        [A-Za-z$]')
    t_assert_eq real_mem_symbols "$n" "$c"
else
    t_skip real "no memory library document"
fi
t_summary
