#!/bin/sh
# check_layout_test.sh : check_layout.sh against a miniature scaffolding document and tree (expectations derived by hand), mutated one
# way at a time, plus the real tree for the rules that must hold there today.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
t_init check_layout
V=$T_DIR/v; SC=$T_DIR/scaffolding.md
cat > "$SC" <<'EOT'
# 1. MANIFEST

# 2. DIRECTORY ARCHITECTURE

```text
vetra/
├── registrar.pkg.yml
├── cli/
│   └── src/
│       ├── cli_main.vtra
│       └── cmd_pkg.vtra
├── engines/
│   └── alpha/src/
│       └── one.vtra
```

# 3. MATRIX

## 3.1 First family
| Specification Document | `vetra/` Implementation Target |
| :--- | :--- |
| [`a.md`](../a.md) | `compiler/ast/src/exprs.vtra`, `engines/{alpha,beta}/src/*.vtra` (text with `$vmem` words) |

### `std/core/` (1 Specs -> `vetra/std/core/src/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-x.md`](../std-x.md) | `mem.vtra` |

## 3.5b Rule Books
| Document | Target in `vetra/` |
| :--- | :--- |
| [`r.md`](../r.md) | `vetra/engines/regex_parser/rules/` (rule tables) |

## 3.6 Later material
| Document | Target |
| :--- | :--- |
| [`g.md`](../g.md) | `grad.vtra` |
EOT
build() {
    rm -rf "$V"
    for d in cli/src compiler/ast/src engines/alpha/src engines/beta/src engines/regex_parser/rules std/core/src/mem tests/stdlib/mem; do mkdir -p "$V/$d"; done
    for f in cli/src/cli_main cli/src/cmd_pkg compiler/ast/src/exprs engines/alpha/src/one engines/beta/src/other engines/regex_parser/rules/table std/core/src/mem std/core/src/mem/part; do printf '$fn:"f"() -> int32 { <- 0; }\n' > "$V/$f.vtra"; done
    : > "$V/tests/stdlib/mem/case.expect"
}
chk() { t_exec sh "$TOOLS/check_layout.sh" -r "$V" -s "$SC" "$@"; }
want() {   # name code [args]
    n=$1; c=$2; shift 2
    chk "$@"
    if [ "$T_RC" = 1 ] && grep -q "^$c " "$T_DIR/out"; then t_pass "$n"; else t_fail "$n" "want exit 1 and $c; exit $T_RC: $(head -5 "$T_DIR/out" | tr '\n' '|')"; fi
}
build; chk -c; t_assert_rc clean_complete 0
t_assert_out_re clean_line '^check_layout: 0 violations, 0 expected files missing$'
build; touch "$V/std/core/src/extra.vtra"; want extra_file EXTRAFILE
build; touch "$V/cli/src/stray.vtra"; want extra_cli_file EXTRAFILE
build; mkdir -p "$V/std/graphs/src/tree"; echo x > "$V/std/graphs/src/tree/grad.vtra"; chk; t_assert_rc provisional_not_extra 0
build; rm "$V/std/core/src/mem.vtra"; want missing_complete MISSING -c
t_assert_out_re missing_names_file '^MISSING std/core/src/mem.vtra$'
build; rm "$V/std/core/src/mem.vtra"; chk; t_assert_rc missing_counted_not_failed 0
t_assert_out_re missing_count '1 expected files missing'
build; rm "$V/engines/alpha/src/one.vtra"; want missing_tree_file MISSING -c
build; rm "$V/engines/beta/src/other.vtra"; want missing_glob MISSING -c
build; mkdir "$V/weird"; want extra_folder EXTRADIR
build; touch "$V/std/core/src/Mem.vtra"; want case_collision CASE
build; touch "$V/std/core/src/mem/part2.vtra"; want digit_in_name DIGITS
build; echo x > "$V/std/core/src/mem/sha256.vtra"; chk; t_assert_rc spec_mandated_digits_ok 0
build; : > "$V/tests/stdlib/mem/case1.expect"; want digit_in_test_name DIGITS
build; printf '%s%s/x\n' '.d' 'mp' > "$V/std/core/src/mem/note.txt"; want notes_folder_reference DMPREF
build; printf 'path .d%s/x\n' mp > "$V/tests/stdlib/mem/case.expect"; want notes_reference_in_tests DMPREF
build; touch "$V/compiler/ast/src/exprs.vtra" "$V/compiler/ast/src/other.vtra"; want extra_compiler_file EXTRAFILE
build; touch "$V/std/core/src/mem/helper.py"; want python_file PYFILE
build; touch "$V/std/core/src/mem/helper.c"; want c_source_file CFILE
build; touch "$V/std/core/src/mem/helper.h"; want c_header_file CFILE
build; touch "$V/std/core/src/mem/long-name.sh"; want hyphen_in_file_name KEBAB
build; mkdir "$V/tests/stdlib/mem/sub-dir"; want hyphen_in_folder_name KEBAB
build; touch "$V/tests/stdlib/mem/case-one.expect"; want hyphen_in_test_name KEBAB
build; touch "$V/tests/primitive-x.sh"; want hyphen_in_tests_root_name KEBAB
build; touch "$V/stray.txt"; want stray_file_at_root STRAYROOT
build; echo x > "$V/README.md"; chk; t_assert_rc root_readme_ok 0
build; : > "$V/std/core/src/mem/empty.txt"; want empty_file_outside_tests EMPTYFILE
build; : > "$V/tests/stdlib/mem/empty_case.expect"; chk; t_assert_rc empty_file_in_tests_ok 0
build; mkdir -p "$V/tests/primitive"; touch "$V/tests/primitive/ok-name.vtra"; chk; t_assert_rc allowed_debt_not_reported 0
build; mkdir -p "$V/tests/primitive"; touch "$V/tests/primitive/case_7.vtra"; chk; t_assert_rc allowed_digit_debt_not_reported 0
build; mkdir -p "$V/tests/other"; touch "$V/tests/other/case_7.vtra"; want digits_in_any_tests_folder DIGITS
# the real tree: the rules that have no legitimate exception today
t_exec sh "$TOOLS/check_layout.sh" -r "$VETRA"
t_assert_out_no real_no_digit_names '^DIGITS '
t_assert_out_no real_no_case_collision '^CASE '
t_assert_out_no real_no_notes_reference '^DMPREF '
t_assert_out_no real_no_unknown_folder '^EXTRADIR '
t_assert_out_no real_no_python_or_c_source "^(PYFILE|CFILE) "
t_assert_out_no real_no_stray_root_file "^STRAYROOT "
t_assert_out_no real_no_empty_file_outside_tests "^EMPTYFILE "
t_assert_out_no real_no_unlisted_hyphen_name "^KEBAB "
# deterministic output
sh "$TOOLS/check_layout.sh" -r "$VETRA" > "$T_DIR/r1"; sh "$TOOLS/check_layout.sh" -r "$VETRA" > "$T_DIR/r2"
t_assert_cmp real_deterministic "$T_DIR/r1" "$T_DIR/r2"
t_summary
