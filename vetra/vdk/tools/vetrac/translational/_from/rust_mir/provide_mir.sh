#!/bin/sh
# The provider step in front of the Rust front end: rust_mir/provide_mir.sh <input.rs> <output.mir> [rustc options]
# Runs the rustc binary of the toolchain (never a proxy and never cargo, which would run build scripts) and writes the textual MIR dump of
# the one crate. Nothing of the crate is executed.
set -eu
RUSTC=${RUSTC:-$(rustc --print sysroot)/bin/rustc}
IN=${1:?usage: provide_mir.sh <input.rs> <output.mir> [rustc options]}
OUT=${2:?usage: provide_mir.sh <input.rs> <output.mir> [rustc options]}
shift 2
"$RUSTC" --edition 2021 -C panic=abort -C opt-level=0 -C debuginfo=0 -C codegen-units=1 --emit=mir "$@" -o "$OUT" "$IN"
