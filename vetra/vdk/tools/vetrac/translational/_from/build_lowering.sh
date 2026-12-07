#!/bin/sh
# build_lowering.sh <output_bin> <compl_bin>
# Builds vtra_lower (foreign front ends + VBF -> C + VBF -> Chip Assembly)
set -eu
OUT_BIN="${1:?usage: build_lowering.sh <output> <compl>}"
COMPL="${2:?usage: build_lowering.sh <output> <compl>}"
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
TRL_DIR=$(cd "$SCRIPT_DIR/.." && pwd)
COMPL_DIR=$(cd "$TRL_DIR/../compl" && pwd)
TMP_SRC="${TMPDIR:-/tmp}/vtra_lower_build.$$.vtra"
TAG='# [$sync]: [$all]'

cleanup() { rm -f "$TMP_SRC"; }
trap cleanup EXIT

printf '%s\n$lang: 6;\n' "$TAG" > "$TMP_SRC"

for p in $(tr -d '\r' < "$COMPL_DIR/vpi.vtra" | sed -n -E "s/^\\\$module: ([^;]+);[[:space:]]*#[[:space:]]*(both|full)[[:space:]]*\$/\\1/p"); do
  printf '%s\n' "$TAG" >> "$TMP_SRC"
  if [ "$p" = "driver.vtra" ]; then
    tr -d '\r' < "$COMPL_DIR/$p" | sed 's/^\$fn: main(/\$fn: compl_main(/' >> "$TMP_SRC"
  else
    tr -d '\r' < "$COMPL_DIR/$p" >> "$TMP_SRC"
  fi
  printf '\n' >> "$TMP_SRC"
done
printf '$fn: prelude_path() -> ptr { $ret "%s/prelude.vtra"; }\n' "$COMPL_DIR" >> "$TMP_SRC"

emit_pkg() {
  (
    dir="$1"
    for m in $(tr -d '\r' < "$dir/vpi.vtra" | sed -n -E 's/^\$pub \$module: ([^;]+);.*/\1/p'); do
      if [ -f "$dir/$m/vpi.vtra" ]; then
        emit_pkg "$dir/$m"
      elif [ -f "$dir/$m.vtra" ]; then
        printf '%s\n' "$TAG" >> "$TMP_SRC"
        tr -d '\r' < "$dir/$m.vtra" >> "$TMP_SRC"
        printf '\n' >> "$TMP_SRC"
      fi
    done
  )
}

emit_pkg "$TRL_DIR/_from/base"
emit_pkg "$TRL_DIR/_to"
for sub in llvm_ir c_tree java_class rust_mir go_source command; do
  emit_pkg "$TRL_DIR/_from/$sub"
done

"$COMPL" --seed-dialect --profile=release "$TMP_SRC" -o "$OUT_BIN"
