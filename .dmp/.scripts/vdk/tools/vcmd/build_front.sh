#!/bin/sh
# Builds the `vetra` command.
#   sh build_front.sh <compl binary> <output> <work directory> [extra unit with its own main]
# Without an extra unit the result is an installation: <output> is the `vetra` program, `vetrac` (the compiler commands only) lies beside
# it, and the folder vetra_libexec beside it holds the helper programs it starts. It never looks for a helper anywhere else.
# With an extra unit (used by the tests) only the seed unit is built, with that unit's main, as <output>.
# The seed unit is the compiler parts (read only, listed in vetrac/compl/vpi.vtra) followed by the units tagged `seal` in the facades of
# vetrac/seal and vcmd.
# Environment: COMPL_SOURCE=DIR takes the compiler sources from DIR instead of vetrac/compl; VETRA_FRONT_SKIP="vre mvc" leaves optional
# helpers out.
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')
[ $# -ge 3 ] || { echo "usage: build_front.sh <compl binary> <output> <work directory> [extra unit]" >&2; exit 2; }
compl_bin=$1
out=$2
work=$3
extra=${4:-}
compl_src=${COMPL_SOURCE:-$here/../vetrac/compl}
compl_src=$(CDPATH= cd -- "$compl_src" && pwd)
pbc_src=$(CDPATH= cd -- "$compl_src/../pbc" && pwd)
# compl writes a container and pbc, which stands beside it, makes the program
native() { COMPL="$compl_bin" sh "$here/../vetrac/compile_native.sh" "$@"; }
mkdir -p -- "$work"
work=$(CDPATH= cd -- "$work" && pwd)
unit=$work/front_unit.vtra
: > "$unit"

# facade expansion: `$module: path;  # tag` lines; a path ending in vpi.vtra is another facade
expand() (
    dir=$(dirname "$1")
    sed -n -E 's/^\$module: ([^;]+);[[:space:]]*#[[:space:]]*seal[[:space:]]*$/\1/p' "$1" | while read -r part; do
        case $part in
            */vpi.vtra) expand "$dir/$part" ;;
            *) cat "$dir/$part"; echo ;;
        esac
    done
)

sed -n -E 's/^\$module: ([^;]+);[[:space:]]*#[[:space:]]*(both|full)[[:space:]]*$/\1/p' "$compl_src/vpi.vtra" | while read -r part; do
    cat "$compl_src/$part"; echo
done | sed -e 's/^\$fn: main(int64 argc, ptr argv) -> int64 {$/$fn: compl_main(int64 argc, ptr argv) -> int64 {/' -e '/^\$fn: tool_label_text(/d' >> "$unit"
# pbc: the files of its program after the compiler parts (its list is pbc/command/vpi.vtra), its entry function renamed
# the parts that compl shares with pbc (the base, the container files, the target facts, the formatter) are in the compiler parts already; the lowering is not part of the front
sed -n -E 's/^\$module: ([^;#]+);[[:space:]]*(#[[:space:]]*(both|boot|full|slim))?[[:space:]]*$/\1/p' "$pbc_src/command/vpi.vtra" | grep -v -E '^\.\./(shared/base/|shared/container/|shared/target_facts/|\.\./compl/|\.\./\.\./vfmt/)' | while read -r part; do
    case $part in *.vtra) cat "$pbc_src/command/$part" ;; *) cat "$pbc_src/command/$part.vtra" ;; esac; echo
done | sed -e 's/^\$fn: main(int64 argc, ptr argv) -> int64 {$/$fn: pbc_main(int64 argc, ptr argv) -> int64 {/' -e '/^\$fn: tool_label_text(/d' >> "$unit"
printf '$fn: prelude_path() -> ptr { $ret "%s"; }\n' "$compl_src/prelude.vtra" >> "$unit"
expand "$here/../vetrac/seal/vpi.vtra" >> "$unit"
expand "$here/vpi.vtra" >> "$unit"
if [ -n "$extra" ]; then
    cat "$extra" >> "$unit"
    native --seed-dialect --profile=release "$unit" -o "$out"
    exit 0
fi
# the same program is the compiler when it is installed under the name compl, and the seal and key commands otherwise
cat >> "$unit" <<'MAIN'
# one program is both the compiler and pbc: the name that shared code puts before a message is the one it runs as
$var: int64 front_runs_pbc;
$fn: tool_label_text(ptr cx) -> ptr { $if (front_runs_pbc != 0) { $ret "pbc"; } $ret "compl"; }
$fn: front_is_pbc(ptr w) -> bool {
    $var: int64 n <- str_len(w);
    $if (n < 3) { $ret false; }
    $if (!mem_eq((w as int64 + n - 3) as ptr, "pbc", 3)) { $ret false; }
    $if (n == 3) { $ret true; }
    $ret load_u8((w as int64 + n - 4) as ptr) == 47;
}
$fn: front_is_compiler(ptr w) -> bool {
    $var: int64 n <- str_len(w);
    $if (n < 5) { $ret false; }
    $if (!mem_eq((w as int64 + n - 5) as ptr, "compl", 5)) { $ret false; }
    $if (n == 5) { $ret true; }
    $ret load_u8((w as int64 + n - 6) as ptr) == 47;
}
$fn: main(int64 argc, ptr argv) -> int64 {
    $if (argc > 0) { $if (front_is_compiler(load_i64(argv) as ptr)) { $ret compl_main(argc, argv); } }
    $if (argc > 0) { $if (front_is_pbc(load_i64(argv) as ptr)) { front_runs_pbc <- 1; $ret pbc_main(argc, argv); } }
    $var: ptr cx <- $sys_mmap(65536) as ptr;
    init_compiler(cx);
    $ret front_main(cx, argc, argv);
}
MAIN

mkdir -p -- "$(dirname -- "$out")"
bin=$(CDPATH= cd -- "$(dirname -- "$out")" && pwd)
libexec=$bin/vetra_libexec
mkdir -p -- "$libexec"
tools=$here/..

native --seed-dialect --profile=release "$unit" -o "$libexec/vetra_core"
cp -- "$libexec/vetra_core" "$libexec/compl"
cp -- "$libexec/vetra_core" "$libexec/pbc"
# the wrapper that runs compl and then pbc (the front starts it for every compile)
cp -- "$here/../vetrac/compile_native.sh" "$libexec/compile_native"
chmod +x -- "$libexec/compile_native"
sh "$(printf '%s' "$tools/tool_support/build_tools.sh" | sed 's|^\(.*\)/vetra/vdk/|\1/.dmp/.scripts/vdk/|')" "$compl_bin" "$libexec"

# optional helpers: when one cannot be built the command that needs it refuses; the build says so
optional() {
    name=$1
    shift
    case " ${VETRA_FRONT_SKIP:-} " in
        *" $name "*) rm -f -- "$libexec/$name"; echo "build_front.sh: $name skipped"; return 0 ;;
    esac
    rm -f -- "$libexec/$name"
    if "$@" > "$work/$name.log" 2>&1; then
        :
    else
        rm -f -- "$libexec/$name"
        echo "build_front.sh: $name was NOT built (log: $work/$name.log)" >&2
    fi
}
optional pbc_full env TMPDIR="$work" COMPL_SOURCE="$compl_src" sh "$(printf '%s' "$tools/vetrac/pbc/build_pbc.sh" | sed 's|^\(.*\)/vetra/vdk/|\1/.dmp/.scripts/vdk/|')" "$libexec/pbc_full" "$compl_bin" "$libexec/pbc"
[ ! -x "$libexec/pbc_full" ] || mv -f -- "$libexec/pbc_full" "$libexec/pbc"
optional vre native "$tools/../vre/operation/launcher/program.vtra" -o "$libexec/vre"
optional vetra_key native --profile=release "$tools/vetrac/seal/program.vtra" -o "$libexec/vetra_key"
optional mvc env MVC_STAGE=first TMPDIR="$work" sh "$(printf '%s' "$tools/vetrac/mvc/build_mvc.sh" | sed 's|^\(.*\)/vetra/vdk/|\1/.dmp/.scripts/vdk/|')" "$libexec/mvc" "$compl_bin"
# the test framework of mvc is written for mvc: mvc writes the container and pbc makes the program
[ ! -x "$libexec/mvc" ] || optional mvc_testing sh -c '"$1/mvc" build "$2" -o "$3/mvc_testing.vbf" && COMPL="$1/compl" sh "$1/compile_native" --from-vbf "$3/mvc_testing.vbf" -o "$1/mvc_testing"' sh "$libexec" "$tools/mvc_testing/main.vtra" "$work"

# the records that `vetra version` and `vetra explain` read
{
    git -C "$here" rev-parse --short HEAD 2>/dev/null || echo unknown
    git -C "$here" log -1 --format=%cs 2>/dev/null || echo unknown
} > "$libexec/build_stamp"
docs=$here/../../../../docs
{
    sed 's/\\|/\//g' "$docs/cli/vetra-cli-architecture-and-commands.md" | awk -F'|' '
        function clean(s) { gsub(/`/, "", s); gsub(/\t/, " ", s); sub(/^ +/, "", s); sub(/ +$/, "", s); return s }
        /^\| `E[0-9-]+` \| `ERR_CLI_/ { print clean($3) "\t" clean($2) "\t" clean($7) "\t" clean($6) }'
    sed 's/\\|/\//g' "$docs/cli/vetra-makefile-and-build-system.md" | awk -F'|' '
        function clean(s) { gsub(/`/, "", s); gsub(/\t/, " ", s); sub(/^ +/, "", s); sub(/ +$/, "", s); return s }
        /^\| `ERR_MK_[0-9]+` \|/ { print clean($2) "\t-\t-\t" clean($4) }'
    sed 's/\\|/\//g' "$docs/vetra/vetra-asm-self-hosting-bootstrap.md" | awk -F'|' '
        function clean(s) { gsub(/`/, "", s); gsub(/\t/, " ", s); sub(/^ +/, "", s); sub(/ +$/, "", s); return s }
        /^\| `ERR_BOOT_[0-9]+` \|/ { print clean($2) "\t-\t-\t" clean($4) }'
    awk '/^ *ERR_SEAL_[A-Z0-9_]+ *= *[0-9]+, *#/ {
        name = $1; code = $3; sub(/,$/, "", code); text = $0; sub(/^[^#]*# */, "", text); gsub(/\t/, " ", text)
        print name "\tE" code "\t-\t" text }' "$docs/platform/seal/6-verification-pipeline-and-error-codes.md"
    sed 's/\\|/\//g' "$docs/conventions/error-handling-and-diagnostics.md" | awk -F'|' '
        function clean(s) { gsub(/`/, "", s); gsub(/\t/, " ", s); sub(/^ +/, "", s); sub(/ +$/, "", s); return s }
        /^\| `E1[01][0-9][0-9]` \| `ERR_BAND_/ { print clean($3) "\t" clean($2) "\t-\t" clean($4) }'
    # the codes the compiler of this installation prints, with its own words
    awk '/^\$fn: diag_text\(/ { on = 1 }
        on && /^}/ { on = 0 }
        on && /^ *[0-9]+ => [{] [$]ret "/ {
            code = $1; text = $0; sub(/^[^"]*"/, "", text); sub(/"; *[}][^"]*$/, "", text); gsub(/\\"/, "\"", text); gsub(/\t/, " ", text)
            printf "E%04d\t-\t-\t%s\n", code, text }' "$pbc_src/shared/base/base.vtra"
} > "$libexec/explain_catalogue"
# the master band table that `vetra print diagnostic-codes` shows
sed -n '/^## 8\.2 Master Band Table/,/^### 8\.2\.1/p' "$docs/conventions/error-handling-and-diagnostics.md" | sed 's/\\|/\//g' | awk -F'|' '
    function clean(s) { gsub(/`/, "", s); gsub(/\t/, " ", s); sub(/^ +/, "", s); sub(/ +$/, "", s); return s }
    /^\| `E[0-9]/ { print clean($2) "\t" clean($3) }' > "$libexec/diagnostic_bands"

native --profile=release "$here/matrix/program.vtra" -o "$bin/.vetra_new"
mv -f -- "$bin/.vetra_new" "$out"
cp -- "$out" "$bin/vetrac"
