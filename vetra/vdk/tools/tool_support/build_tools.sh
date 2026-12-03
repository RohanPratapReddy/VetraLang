#!/bin/sh
# builds the command line tools of this folder: build_tools.sh <compiler> <new or existing output folder>, one compiler process at a time
set -eu
[ $# -eq 2 ] || { echo "usage: build_tools.sh <compiler> <output folder>" >&2; exit 2; }
compiler=$1
out=$2
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
mkdir -p -- "$out"
# the tools that link the digest need the release profile (see digest.vtra)
for tool in var vpackage; do
    "$compiler" --profile=release "$root/$tool/$tool.vtra" -o "$out/$tool"
done
for tool in vfmt vlint vetradoc vtest; do
    "$compiler" "$root/$tool/$tool.vtra" -o "$out/$tool"
done
