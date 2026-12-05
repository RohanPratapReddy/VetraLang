#!/bin/sh
# Builds the main compiler: vcmd/build_compl.sh [output]. The seed compiler builds the first compiler from the "both" parts of vpi.vtra (everything but the formatter, which
# needs forms that only compl reads); that compiler then builds the full compiler from all parts of vpi.vtra, and the full compiler builds
# itself once more to prove the fixpoint. The toolchain (assembler seed -> first stage -> second -> decoupled compiler) is built once per source
# state and cached under $TMPDIR (default /root/.tmp).
set -eu
HERE=$(cd "$(dirname "$0")/../vetrac/compl" && pwd)
SEEDS=$HERE/../seed
OUT=${1:-$HERE/compl}
# the sources and their order are in vpi.vtra (the facade of the package): lines "$module: path;  # both|boot|full"
parts() { sed -n -E "s/^\\\$module: ([^;]+);[[:space:]]*#[[:space:]]*(both|$1)[[:space:]]*\$/\\1/p" "$HERE/vpi.vtra"; }
TMP=${TMPDIR:-/root/.tmp}
FIRST=$SEEDS/v0.0.0/x86_64/LINUX
SRC2=$SEEDS/v0.0.2/x86_64/LINUX/vetrac2.vtra
KEY=$(cat "$FIRST/seed.s" "$FIRST/stage1.vtra" "$SEEDS/v0.0.1/x86_64/LINUX/vetrac1.vtra" "$SRC2" | sha256sum | cut -c1-16)
TC=$TMP/compl_toolchain_$KEY
if [ ! -x "$TC/dec" ]; then
  W=$TC.$$; mkdir -p "$W"
  ( cd "$W" && as --64 "$FIRST/seed.s" -o seed.o && ld seed.o -o seed && ./seed "$FIRST/stage1.vtra" -o stage_a \
    && sh "$SEEDS/v0.0.1/x86_64/LINUX/assemble.sh" "$W/second.vtra" && ./stage_a second.vtra -o second \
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
join boot "$W/compl.vtra"
# the prelude is read from its source file at run time; the compiler knows where it was built from
printf '$fn: prelude_path() -> ptr { $ret "%s/prelude.vtra"; }\n' "$HERE" >> "$W/compl.vtra"
"$TC/dec" "$W/compl.vtra" -o "$W/boot"
# the full compiler: the full parts of vpi.vtra, built with the bootstrap compiler in the first-stage dialect
join full "$W/full.vtra"
printf '$fn: prelude_path() -> ptr { $ret "%s/prelude.vtra"; }\n' "$HERE" >> "$W/full.vtra"
"$W/boot" --seed-dialect --profile=release "$W/full.vtra" -o "$W/stage2"
# stage2 was built by the bootstrap compiler (function section back end); stage3 and stage4 are built by compilers whose back end reads the core, so
# the fixpoint is stage3 == stage4
"$W/stage2" --seed-dialect --profile=release "$W/full.vtra" -o "$W/stage3"
"$W/stage3" --seed-dialect --profile=release "$W/full.vtra" -o "$W/stage4"
cmp -s "$W/stage3" "$W/stage4" || { echo "compl: the compiler does not rebuild itself byte for byte" >&2; exit 1; }
cp "$W/stage3" "$OUT"
