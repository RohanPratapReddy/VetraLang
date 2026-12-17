#!/bin/sh
# Builds the main compiler and pbc: vcmd/build_compl.sh [output]. compl turns source into a VBF container and nothing else; pbc turns a container into
# the executable, so every stage below is "compl --emit-vbf" followed by pbc. The core of pbc lands beside the output as pbc_core and the whole program as pbc (PBC_OUT=file chooses the core
# another). COMPL_BOOT=FILE names a compiler that makes executables from source (it replaces the seed chain as the first compiler). The seed compiler builds the first compiler from the "both" parts of vpi.vtra (everything but the formatter, which
# needs forms that only compl reads); that compiler then builds the full compiler from all parts of vpi.vtra, and the full compiler builds
# itself once more to prove the fixpoint. The toolchain (assembler seed -> first stage -> second -> decoupled compiler) is built once per source
# state and cached under $TMPDIR (default /root/.tmp).
set -eu
HERE=$(cd "$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')/../vetrac/compl" && pwd)
SEEDS=$HERE/../seed
OUT=${1:-$HERE/compl}
# the sources and their order are in vpi.vtra (the facade of the package): lines "$module: path;  # both|boot|full"
parts() { sed -n -E "s/^\\\$module: ([^;]+);[[:space:]]*#[[:space:]]*(both|$1)[[:space:]]*\$/\\1/p" "$HERE/vpi.vtra"; }
TMP=${TMPDIR:-/root/.tmp}
FIRST=$SEEDS/v_0_0_0/x86_64/LINUX
SRC2=$SEEDS/v_0_0_2/x86_64/LINUX/vetrac2.vtra
KEY=$(cat "$FIRST/seed.s" "$FIRST/stage1.vtra" "$SEEDS/v_0_0_1/x86_64/LINUX/vetrac1.vtra" "$SRC2" | sha256sum | cut -c1-16)
TC=$TMP/compl_toolchain_$KEY
if [ -z "${COMPL_BOOT:-}" ] && [ ! -x "$TC/dec" ]; then
  W=$TC.$$; mkdir -p "$W"
  ( cd "$W" && as --64 "$FIRST/seed.s" -o seed.o && ld seed.o -o seed && ./seed "$FIRST/stage1.vtra" -o stage_a \
    && sh "$(printf '%s' "$(cd "$SEEDS" && pwd)/v_0_0_1/x86_64/LINUX/assemble.sh" | sed 's|^\(.*\)/vetra/vdk/|\1/.dmp/.scripts/vdk/|')" "$W/second.vtra" && ./stage_a second.vtra -o second \
    && ./second "$SRC2" -o dec_a && ./dec_a "$SRC2" -o dec ) >/dev/null
  rm -rf "$TC"; mv "$W" "$TC"
fi
W=$TMP/compl_build_$$; mkdir -p "$W"; trap 'rm -rf "$W"' EXIT
# line 1 of a source file says how an executor runs it ("# [$sync]: [$all]" or "# [$async]: [$all]"). A joined unit has a tag on its first
# line, and every part keeps its own tag line, which then marks the text up to the next one; a part without a tag gets the tag of the unit,
# so that it does not take the tag of the part before it
TAG='# [$sync]: [$all]'
join() {
  printf '%s\n' "$TAG" > "$2"
  for p in $(parts "$1"); do
    case $(sed -n 1p "$HERE/$p") in
      '# [$sync]: [$all]'* | '# [$async]: [$all]'*) ;;
      *) printf '%s\n' "$TAG" >> "$2" ;;
    esac
    cat "$HERE/$p" >> "$2"; printf '\n' >> "$2"
  done
}
# the units: compl is the parts of vpi.vtra; pbc is the build list of pbc/command/vpi.vtra (its own list: the shared container files and the base, then its back ends)
join_pbc() {
  printf '%s\n' "$TAG" > "$2"
  sed -n -E 's/^\$module: ([^;#]+);[[:space:]]*(#[[:space:]]*(both|boot|full|slim|lower|native))?[[:space:]]*$/\1 \3/p' "$HERE/../pbc/command/vpi.vtra" | while read -r p t; do
    [ -z "$t" ] && t=both
    case $t in both|slim) ;; "$1") ;; *) continue ;; esac
    case $p in *.vtra) f="$HERE/../pbc/command/$p" ;; *) f="$HERE/../pbc/command/$p.vtra" ;; esac
    case $(sed -n 1p "$f") in
      '# [$sync]: [$all]'* | '# [$async]: [$all]'*) ;;
      *) printf '%s\n' "$TAG" >> "$2" ;;
    esac
    cat "$f" >> "$2"; printf '\n' >> "$2"
  done
}
tail_of() { printf '$fn: prelude_path() -> ptr { $ret "%s/prelude.vtra"; }\n' "$HERE" >> "$1"; }
# BOOT_PARTS=full makes the first stage read every part (the default is the parts marked both and boot)
join "${BOOT_PARTS:-boot}" "$W/compl.vtra";      tail_of "$W/compl.vtra"
join_pbc "${BOOT_PARTS:-boot}" "$W/pbc.vtra";    tail_of "$W/pbc.vtra"
join full "$W/full.vtra";       tail_of "$W/full.vtra"
join_pbc full "$W/pbc_full.vtra"; tail_of "$W/pbc_full.vtra"
# the first compilers: the seed compiler (or COMPL_BOOT) builds compl and pbc from the boot parts
if [ -n "${COMPL_BOOT:-}" ]; then FIRST="$COMPL_BOOT --seed-dialect --profile=release"; else FIRST="$TC/dec"; fi
$FIRST "$W/compl.vtra" -o "$W/boot"
$FIRST "$W/pbc.vtra" -o "$W/pbc_boot"
# one stage: $1 compl, $2 pbc, $3 the next compl, $4 the next pbc (a unit is turned into a container by compl, then into the program by pbc)
stage() {
  "$1" --seed-dialect --profile=release --emit-vbf "$W/$3.vbf" "$W/full.vtra" -o "$W/$3.vbf"
  "$2" --profile=release "$W/$3.vbf" -o "$W/$3"
  "$1" --seed-dialect --profile=release --emit-vbf "$W/$4.vbf" "$W/pbc_full.vtra" -o "$W/$4.vbf"
  "$2" --profile=release "$W/$4.vbf" -o "$W/$4"
}
# stage2 was built by the bootstrap compiler and its pbc; stage3 and stage4 are built by compilers whose back end reads the core, so the fixpoint is
# stage3 == stage4 for both programs
stage "$W/boot" "$W/pbc_boot" stage2 pbc_stage2
stage "$W/stage2" "$W/pbc_stage2" stage3 pbc_stage3
stage "$W/stage3" "$W/pbc_stage3" stage4 pbc_stage4
cmp -s "$W/stage3" "$W/stage4" || { echo "compl: the compiler does not rebuild itself byte for byte" >&2; exit 1; }
cmp -s "$W/pbc_stage3" "$W/pbc_stage4" || { echo "pbc: the program does not rebuild itself byte for byte" >&2; exit 1; }
cp "$W/stage3" "$OUT"
CORE=${PBC_OUT:-$(dirname "$OUT")/pbc_core}
cp "$W/pbc_stage3" "$CORE"
# the whole program of pbc (the core above plus the lowering and the container of mvc): vetrac/pbc/build_pbc.sh, written beside the output as pbc
[ "${PBC_CORE_ONLY:-}" = 1 ] || sh "$(cd "$(dirname "$0")" && pwd)/../vetrac/pbc/build_pbc.sh" "$(dirname "$OUT")/pbc" "$OUT" "$CORE"
