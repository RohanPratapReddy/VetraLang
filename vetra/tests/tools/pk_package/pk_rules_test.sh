#!/bin/sh
# pk_rules_test.sh : the pk.vtra rules of lint_names.sh and check_layout.sh on miniature trees built at run time (nothing committed).
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
t_init pk_package
VETRA=$(cd "$HERE/../../.." && pwd)
LN=$VETRA/bootstrap/tools/lint_names.sh
CL=$VETRA/tests/tools/check_layout.sh
SC=$T_DIR/scaffolding.md
printf '# 1. A\n\n# 2. DIRECTORY ARCHITECTURE\n\n```text\nvetra/\n```\n\n# 3. MATRIX\n' > "$SC"
: > "$T_DIR/noallow"
fresh() { R=$T_DIR/tree.$1; rm -rf "$R"; mkdir -p "$R/std/m/src" "$R/bootstrap/src/compiler"; }
mkf() { mkdir -p "$(dirname "$R/$1")"; printf '%s\n' "$2" > "$R/$1"; }
lint() { t_exec sh "$LN" --root "$R" --allow "$T_DIR/noallow" --names-only "$@"; }
lay() { t_exec sh "$CL" -r "$R" -s "$SC" "$@"; }
# both tools must agree: <name> <lint rule> <layout code> <path regexp>
both() {
    lint; t_assert_rc "$1.lint_rc" 1; t_assert_out_re "$1.lint_line" "$4.*\\[$2\\]"
    lay; t_assert_out_re "$1.layout_line" "^$3 $4"
}
quiet() {   # <name>: both tools accept the tree: no violation of the pk rules (the miniature scaffolding lists no module, so other layout codes are ignored)
    lint; t_assert_rc "$1.lint_rc" 0; lay; t_assert_out_no "$1.layout_pk" "^PK"
}
warn() {    # <name> <lint rule> <layout code> <path regexp>: a warning on stderr, exit 0; with the deny flag a violation
    lint; t_assert_rc "$1.lint_rc" 0
    if grep -Eq "warning: $4.*\\[$2\\]" "$T_DIR/err"; then t_pass "$1.lint_warning"; else t_fail "$1.lint_warning" "no warning: $(head -c 200 "$T_DIR/err")"; fi
    lint --deny-warnings; t_assert_rc "$1.lint_denied" 1
    lay; t_assert_out_no "$1.layout_pk" "^PK"
    if grep -Eq "^warning $3 $4" "$T_DIR/err"; then t_pass "$1.layout_warning"; else t_fail "$1.layout_warning" "no warning: $(head -c 200 "$T_DIR/err")"; fi
    lay -W; t_assert_out_re "$1.layout_denied" "^$3 $4"
}

fresh clean
mkf std/m/src/pk.vtra '$pkg: m;
$pub $module: net;
$module: codec;
$reexport: { decode }'
mkf std/m/src/codec.vtra '$fn:"decode"() -> int32 { $ret 0; }'
mkf std/m/src/net/pk.vtra '$module: wire;
$pub(super) $module: frame;'
mkf std/m/src/net/wire.vtra 'x'
mkf std/m/src/net/frame.vtra 'x'
mkf std/m/src/scratch/notes.vtra 'plain folder, not a package'
quiet clean_package_tree

fresh transitional
mkf std/m/src/parts.vtra 'x'
mkf std/m/src/parts/one.vtra 'x'
quiet file_plus_folder_form_is_not_ambiguous

fresh ambiguous
mkf std/m/src/net.vtra 'x'; mkf std/m/src/net/pk.vtra ''
both file_and_package_form pk-ambiguous PKAMBIG 'std/m/src/net/pk.vtra'
fresh amb_mod
mkf std/m/src/net/pk.vtra ''; mkf std/m/src/net/mod.vtra 'x'
both facade_beside_mod pk-ambiguous PKAMBIG 'std/m/src/net/pk.vtra'
fresh amb_index
mkf std/m/src/net/pk.vtra ''; mkf std/m/src/net/index.vtra 'x'
both facade_beside_index pk-ambiguous PKAMBIG 'std/m/src/net/pk.vtra'
fresh amb_lib
mkf std/m/src/pk.vtra ''; mkf std/m/src/lib.vtra 'x'
both lib_beside_pk pk-ambiguous PKAMBIG 'std/m/src/pk.vtra'
fresh main_ok
mkf std/m/src/pk.vtra '$module: x;'; mkf std/m/src/x.vtra 'x'; mkf std/m/src/main.vtra 'x'
quiet main_beside_pk_is_allowed

fresh reserved_child
mkf std/m/src/pk.vtra '$module: pk;'
both child_named_pk pk-reserved PKRESERVED 'std/m/src/pk.vtra'
fresh reserved_dir
mkf std/m/src/pk/inner.vtra 'x'
both folder_named_pk pk-reserved PKRESERVED 'std/m/src/pk'

fresh missing
mkf std/m/src/pk.vtra '$module: gone;'
both module_without_file pk-module-missing PKMODMISSING 'std/m/src/pk.vtra'
fresh dup
mkf std/m/src/pk.vtra '$module: a;
$pub $module: a;'; mkf std/m/src/a.vtra 'x'
both module_declared_twice pk-module-duplicate PKMODDUP 'std/m/src/pk.vtra'
fresh commented
mkf std/m/src/pk.vtra '# $module: gone;
$module: a; # note'; mkf std/m/src/a.vtra 'x'
quiet commented_module_line_ignored
fresh dirpkg_child
mkf std/m/src/pk.vtra '$module: sub;'; mkf std/m/src/sub/pk.vtra ''
quiet child_directory_package_found

fresh header_nested
mkf std/m/src/pk.vtra '$pkg: m;
$module: sub;'; mkf std/m/src/sub/pk.vtra '$pkg: sub;'
both nested_header pk-header PKHEADER 'std/m/src/sub/pk.vtra'

fresh orphan
mkf std/m/src/pk.vtra ''; mkf std/m/src/loose.vtra 'x'
warn orphan_file pk-orphan PKORPHAN 'std/m/src/loose.vtra'
fresh orphan_dir
mkf std/m/src/pk.vtra ''; mkf std/m/src/sub/pk.vtra ''
warn orphan_package_folder pk-orphan PKORPHAN 'std/m/src/sub'
fresh orphan_exempt
mkf std/m/src/pk.vtra ''; mkf std/m/src/tests/pk.vtra ''; mkf std/m/src/data/x.vtra 'x'
lint; t_assert_rc exempt_folders.lint 0
if grep -q 'orphan' "$T_DIR/err"; then t_fail exempt_folders.silent "unexpected warning"; else t_pass exempt_folders.silent; fi
fresh legacy
mkf std/m/src/pk.vtra '$module: sub;'; mkf std/m/src/sub/mod.vtra 'x'
warn legacy_mod pk-legacy PKLEGACY 'std/m/src/sub/mod.vtra'
fresh outside
mkf std/m/pk.vtra ''; mkf std/m/registrar.pkg.yml 'x'
warn beside_manifest pk-outside-root PKOUTSIDE 'std/m/pk.vtra'
# the real tree carries no pk rule finding that is an error
t_exec sh "$LN" --names-only; t_assert_out_no real_tree_no_pk_errors '\[pk-(ambiguous|reserved|module-missing|module-duplicate|header)\]'
t_exec sh "$CL"; t_assert_out_no real_layout_no_pk_errors '^PK(AMBIG|RESERVED|MODMISSING|MODDUP|HEADER) '
t_summary
