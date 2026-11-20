#!/bin/sh
# tests/platform/vdk/seed/codegen/run.sh : layer "codegen" = byte-level goldens of the emitted code (debug flag --dump-code).
# NAME.vtra is compiled with $PRIMITIVE_DEBUG ... --dump-code; stdout is the code buffer as hex.  NAME.hex holds the expected
# bytes of everything AFTER the 93-byte runtime prelude (annotated `HEX # instruction` lines, see gen_cases.awk; the
# annotations are stripped here).  The prelude itself (_start stub + rt_trap) is checked once (test "prelude").
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
t_init codegen
PRELUDE=488b3c24488d742408e84f0000004889c7b8e70000000f05bf02000000488d3518000000ba21000000b8010000000f05bf01000000b8e70000000f0576657472613a2072756e74696d652074726170202861726974686d65746963290a
PLEN=${#PRELUDE}
first=1
for src in "$HERE"/*.vtra; do
    n=$(basename "$src" .vtra)
    [ -f "$HERE/$n.hex" ] || { t_fail "$n" "no .hex golden"; continue; }
    t_exec_in "$HERE" "$PRIMITIVE_DEBUG" "$n.vtra" -o "$T_DIR/o.bin" --dump-code
    if [ "$T_RC" != 0 ]; then t_fail "$n" "compile failed rc=$T_RC: $(head -c 200 "$T_DIR/err" | tr '\n' '|')"; continue; fi
    got=$(tr -d '\n ' < "$T_DIR/out")
    want=$(sed 's/#.*//' "$HERE/$n.hex" | tr -d '\n \t' | tr 'A-F' 'a-f')
    if [ $first = 1 ]; then
        first=0
        pre=$(printf '%s' "$got" | cut -c1-"$PLEN")
        t_assert_eq prelude "$pre" "$PRELUDE"
    fi
    body=$(printf '%s' "$got" | cut -c$((PLEN + 1))-)
    if [ "$body" = "$want" ]; then t_pass "$n"
    else
        t_fail "$n" "bytes differ: want $(printf '%s' "$want" | head -c 400) got $(printf '%s' "$body" | head -c 400)"
    fi
done
t_summary
