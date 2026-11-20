#!/bin/sh
# gen_cases.sh : (re)creates codegen/*.vtra and codegen/*.hex from gen_cases.awk.  Run it only to REGENERATE the goldens
# (`sh gen_cases.sh [OUTDIR]`, default: this directory); run.sh never calls it.  Needs only a POSIX awk.
set -eu
D=$(cd "$(dirname "$0")" && pwd)
OUT=${1:-$D}
awk -v outdir="$OUT" -f "$D/gen_cases.awk"
