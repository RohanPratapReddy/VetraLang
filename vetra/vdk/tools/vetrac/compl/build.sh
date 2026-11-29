#!/bin/sh
# Builds the main compiler with the decoupled seed compiler: compl/build.sh [output] [parts-list]. The toolchain (assembler seed -> first
# stage -> second -> decoupled compiler) is built once per source state and cached under $TMPDIR (default /root/.tmp).
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
SEEDS=$HERE/../seed
OUT=${1:-$HERE/compl}
LIST=${2:-parts.list}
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
while read -r p; do
  case "$p" in ''|'#'*) continue;; esac
  cat "$HERE/$p" >> "$W/compl.vtra"; printf '\n' >> "$W/compl.vtra"
done < "$HERE/$LIST"
# the prelude is read from its source file at run time; the compiler knows where it was built from
printf '$fn: prelude_path() -> ptr { $ret "%s/prelude.vtra"; }\n' "$HERE" >> "$W/compl.vtra"
"$TC/dec" "$W/compl.vtra" -o "$OUT"
