#!/bin/sh
# The provider step in front of the LLVM IR front end: llvm_ir/provide_module.sh <input.ll or input.bc> <output.ll>
# The installed LLVM tools assemble (text input), verify and print the module, so that the front end reads the canonical spelling of a module
# that LLVM's own verifier accepted. Only these three tools run; nothing of the module is executed. LLVM_BIN selects the tool folder.
set -eu
BIN=${LLVM_BIN:-/usr/lib/llvm-21/bin}
IN=${1:?usage: provide_module.sh <input> <output>}
OUT=${2:?usage: provide_module.sh <input> <output>}
W=${TMPDIR:-/root/.tmp}/provide_module_$$
mkdir -p "$W"; trap 'rm -rf "$W"' EXIT
if [ "$(head -c 2 "$IN")" = BC ]; then cp "$IN" "$W/module.bc"; else "$BIN/llvm-as" "$IN" -o "$W/module.bc"; fi
"$BIN/opt" -passes=verify "$W/module.bc" -o "$W/verified.bc"
"$BIN/llvm-dis" "$W/verified.bc" -o "$OUT"
