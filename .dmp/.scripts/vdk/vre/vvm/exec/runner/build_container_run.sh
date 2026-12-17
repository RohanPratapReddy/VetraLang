#!/bin/sh
# Builds the executor of the container of compl: build_container_run.sh <compl> [output] [compl source folder]
# The reader, the verifier and the lowering of the compiler are used as a library: the compiler sources come from the folder of the
# prelude (default: vdk/tools/vetrac/compl of this tree). Use a compiler that was built from the same sources.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')
COMPL=${1:?compiler}
OUT=${2:-$HERE/container_run}
SRC=${3:-$HERE/../../../../tools/vetrac/compl}
COMPL="$COMPL" sh "$HERE/../../../../tools/vetrac/compile_native.sh" --prelude="$SRC/prelude.vtra" --profile=release --seed-dialect --compiler-library --entry=container_main "$HERE/container_run.vtra" -o "$OUT"
