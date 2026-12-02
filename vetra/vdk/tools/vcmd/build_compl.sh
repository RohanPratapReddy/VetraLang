#!/bin/sh
# Builds the main compiler: vcmd/build_compl.sh [output]. The first compiler is built by the decoupled seed compiler from the boot parts of vpi.vtra (the seed
# reads at most 512 KiB of source, so DCVBF is left out); that compiler then builds the full compiler from the full parts of vpi.vtra, and the full compiler builds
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
: > "$W/compl.vtra"
parts boot | while read -r p; do
  cat "$HERE/$p" >> "$W/compl.vtra"; printf '\n' >> "$W/compl.vtra"
done
# the prelude is read from its source file at run time; the compiler knows where it was built from
printf '$fn: prelude_path() -> ptr { $ret "%s/prelude.vtra"; }\n' "$HERE" >> "$W/compl.vtra"
"$TC/dec" "$W/compl.vtra" -o "$W/boot"
# the full compiler: the full parts of vpi.vtra, built with the bootstrap compiler in the first-stage dialect
: > "$W/full.vtra"
parts full | while read -r p; do
  cat "$HERE/$p" >> "$W/full.vtra"; printf '\n' >> "$W/full.vtra"
done
printf '$fn: prelude_path() -> ptr { $ret "%s/prelude.vtra"; }\n' "$HERE" >> "$W/full.vtra"
"$W/boot" --seed-dialect --profile=release "$W/full.vtra" -o "$W/stage2"
# stage2 was built by the bootstrap compiler (function section back end); stage3 and stage4 are built by compilers whose back end reads the core, so
# the fixpoint is stage3 == stage4
"$W/stage2" --seed-dialect --profile=release "$W/full.vtra" -o "$W/stage3"
"$W/stage3" --seed-dialect --profile=release "$W/full.vtra" -o "$W/stage4"
cmp -s "$W/stage3" "$W/stage4" || { echo "compl: the compiler does not rebuild itself byte for byte" >&2; exit 1; }
cp "$W/stage3" "$OUT"
