#!/bin/sh
# Generates the data of the stage 0 instruction encoder and of its construct emitter classes:
#   seed/src/encoder_tables.inc       from encoder_forms_*.table
#   seed/src/emitter_forms_data.inc   from encoder_classes.table (needs the forms)
# Usage: sh gen_encoder_tables.sh [seed-src-dir]
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
SRC=${1:-$HERE/../seed/src}
awk -v mode=table -f "$HERE/encoder_forms.awk" "$HERE"/encoder_forms_*.table > "$SRC/encoder_tables.inc.tmp"
mv "$SRC/encoder_tables.inc.tmp" "$SRC/encoder_tables.inc"
awk -v mode=classes -v classfile="$HERE/encoder_classes.table" -f "$HERE/encoder_forms.awk" "$HERE"/encoder_forms_*.table > "$SRC/emitter_forms_data.inc.tmp"
mv "$SRC/emitter_forms_data.inc.tmp" "$SRC/emitter_forms_data.inc"
