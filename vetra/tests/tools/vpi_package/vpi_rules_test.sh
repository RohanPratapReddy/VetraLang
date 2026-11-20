#!/bin/sh
# vpi_rules_test.sh : the vpi.vtra rules of lint_names.sh and check_layout.sh on miniature trees built at run time (nothing committed).
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
t_init vpi_package
VETRA=$(cd "$HERE/../../.." && pwd)
LN=$VETRA/platform/vdk/tools/lint_names.sh
CL=$VETRA/tests/tools/check_layout.sh
SC=$T_DIR/scaffolding.md
printf '# 1. A\n\n# 2. DIRECTORY ARCHITECTURE\n\n```text\nvetra/\n```\n\n# 3. MATRIX\n' > "$SC"
: > "$T_DIR/noallow"
fresh() { R=$T_DIR/tree.$1; rm -rf "$R"; mkdir -p "$R/std/m/src" "$R/platform/vdk/compiler/parts"; }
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
mkf std/m/src/vpi.vtra '$pkg: m;
$pub $module: net;
$module: codec;
$reexport: { decode }'
mkf std/m/src/codec.vtra '$fn:"decode"() -> int32 { $ret 0; }'
mkf std/m/src/net/vpi.vtra '$module: wire;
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
mkf std/m/src/net.vtra 'x'; mkf std/m/src/net/vpi.vtra ''
both file_and_package_form vpi-ambiguous VPIAMBIG 'std/m/src/net/vpi.vtra'
fresh amb_mod
mkf std/m/src/net/vpi.vtra ''; mkf std/m/src/net/mod.vtra 'x'
both facade_beside_mod vpi-ambiguous VPIAMBIG 'std/m/src/net/vpi.vtra'
fresh amb_index
mkf std/m/src/net/vpi.vtra ''; mkf std/m/src/net/index.vtra 'x'
both facade_beside_index vpi-ambiguous VPIAMBIG 'std/m/src/net/vpi.vtra'
fresh amb_lib
mkf std/m/src/vpi.vtra ''; mkf std/m/src/lib.vtra 'x'
both lib_beside_pk vpi-ambiguous VPIAMBIG 'std/m/src/vpi.vtra'
fresh main_ok
mkf std/m/src/vpi.vtra '$module: x;'; mkf std/m/src/x.vtra 'x'; mkf std/m/src/main.vtra 'x'
quiet main_beside_pk_is_allowed

fresh reserved_child
mkf std/m/src/vpi.vtra '$module: vpi;'
both child_named_vpi vpi-reserved VPIRESERVED 'std/m/src/vpi.vtra'
fresh reserved_dir
mkf std/m/src/vpi/inner.vtra 'x'
both folder_named_vpi vpi-reserved VPIRESERVED 'std/m/src/vpi'

fresh missing
mkf std/m/src/vpi.vtra '$module: gone;'
both module_without_file vpi-module-missing VPIMODMISSING 'std/m/src/vpi.vtra'
fresh dup
mkf std/m/src/vpi.vtra '$module: a;
$pub $module: a;'; mkf std/m/src/a.vtra 'x'
both module_declared_twice vpi-module-duplicate VPIMODDUP 'std/m/src/vpi.vtra'
fresh commented
mkf std/m/src/vpi.vtra '# $module: gone;
$module: a; # note'; mkf std/m/src/a.vtra 'x'
quiet commented_module_line_ignored
fresh dirpkg_child
mkf std/m/src/vpi.vtra '$module: sub;'; mkf std/m/src/sub/vpi.vtra ''
quiet child_directory_package_found

fresh header_nested
mkf std/m/src/vpi.vtra '$pkg: m;
$module: sub;'; mkf std/m/src/sub/vpi.vtra '$pkg: sub;'
both nested_header vpi-header VPIHEADER 'std/m/src/sub/vpi.vtra'

fresh orphan
mkf std/m/src/vpi.vtra ''; mkf std/m/src/loose.vtra 'x'
warn orphan_file vpi-orphan VPIORPHAN 'std/m/src/loose.vtra'
fresh orphan_dir
mkf std/m/src/vpi.vtra ''; mkf std/m/src/sub/vpi.vtra ''
warn orphan_package_folder vpi-orphan VPIORPHAN 'std/m/src/sub'
fresh orphan_exempt
mkf std/m/src/vpi.vtra ''; mkf std/m/src/tests/vpi.vtra ''; mkf std/m/src/data/x.vtra 'x'
lint; t_assert_rc exempt_folders.lint 0
if grep -q 'orphan' "$T_DIR/err"; then t_fail exempt_folders.silent "unexpected warning"; else t_pass exempt_folders.silent; fi
fresh legacy
mkf std/m/src/vpi.vtra '$module: sub;'; mkf std/m/src/sub/mod.vtra 'x'
warn legacy_mod vpi-legacy VPILEGACY 'std/m/src/sub/mod.vtra'
fresh outside
mkf std/m/vpi.vtra ''; mkf std/m/registrar.pkg.yml 'x'
warn beside_manifest vpi-outside-root VPIOUTSIDE 'std/m/vpi.vtra'
fresh noexport
mkf std/m/src/vpi.vtra '$pkg: m;
$module: codec;'
mkf std/m/src/codec.vtra '$fn:"decode"() -> int32 { $ret 0; }'
warn no_export vpi-no-export VPINOEXPORT 'std/m/src/vpi.vtra'
fresh withexport
mkf std/m/src/vpi.vtra '$pkg: m;
$module: codec;
$export: $all;'
mkf std/m/src/codec.vtra '$fn:"decode"() -> int32 { $ret 0; }'
quiet with_export
lint; t_assert_out_no with_export.no_warning "vpi-no-export"; lay; t_assert_out_no with_export.layout_none "VPINOEXPORT"
# the real tree carries no pk rule finding that is an error
t_exec sh "$LN" --names-only; t_assert_out_no real_tree_no_vpi_errors '\[vpi-(ambiguous|reserved|module-missing|module-duplicate|header)\]'
t_exec sh "$CL"; t_assert_out_no real_layout_no_vpi_errors '^PK(AMBIG|RESERVED|MODMISSING|MODDUP|HEADER) '
t_summary
