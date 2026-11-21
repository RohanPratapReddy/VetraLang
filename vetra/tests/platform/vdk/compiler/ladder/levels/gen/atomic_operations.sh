#!/bin/sh
# gen/atomic_operations.sh : writes the generated cases of the category atomic_operations (generated_<operation>_<width>.vtra, generated_ordered_<width>.vtra and
# the .rc files, all expecting exit status 0). Every case checks, for each pair of boundary values of the width, the value an atomic operation returns, the
# value left in the cell and that the bytes of the 64 bit slot above the width keep a sentinel. Every expected value is computed here with 64 bit shell
# arithmetic, never by the compiler. REGEN_CHECK=1 verifies the committed files.
# Usage: sh gen/atomic_operations.sh | REGEN_CHECK=1 sh gen/atomic_operations.sh
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
DEST=$HERE/../cases/atomic_operations
if [ -n "${REGEN_CHECK:-}" ]; then
    OUT=$(mktemp -d "${TMPDIR:-/tmp}/atomic_operations.XXXXXX") || exit 99
    trap 'rm -rf "$OUT"' EXIT
else
    OUT=$DEST
fi
MAXS=9223372036854775807
MINS=$((-MAXS - 1))
# masks and boundary values (signed shell integers; printed as unsigned or signed decimal)
width_mask() { case $1 in 1) echo 255 ;; 2) echo 65535 ;; 4) echo 4294967295 ;; *) echo -1 ;; esac; }
values_of() { # width -> the seven boundary values
    m=$(width_mask "$1")
    if [ "$1" = 8 ]; then s=$MAXS; h=$MINS; else s=$((m >> 1)); h=$((s + 1)); fi
    echo "0 1 $m $s $h $((6148914691236517205 & m)) $((-6148914691236517206 & m))"
}
u() { printf '%u' "$1"; }      # unsigned decimal of a 64 bit pattern
name_of() { case $1 in 1) echo u8 ;; 2) echo u16 ;; 4) echo u32 ;; *) echo u64 ;; esac; }
header() { printf '$lang: 3;\n$buf[uint8:64] cell;\n$fn:"main"() -> int64 {\n    $var: ptr p <- cell;\n'; }
for w in 1 2 4 8; do
    wn=$(name_of "$w"); m=$(width_mask "$w"); vals=$(values_of "$w")
    for op in add sub and or xor exchange cas casok; do
        f=$OUT/generated_${op}_$wn
        { header
          n=0
          for a in $vals; do for b in $vals; do
              n=$((n + 1))
              case $op in
                  add) new=$(( (a + b) & m )) ;; sub) new=$(( (a - b) & m )) ;; and) new=$(( a & b & m )) ;;
                  or) new=$(( (a | b) & m )) ;; xor) new=$(( (a ^ b) & m )) ;; exchange) new=$(( b & m )) ;;
                  cas) if [ $((a & m)) = $((b & m)) ]; then new=$(( (a + 1) & m )); else new=$a; fi ;;
                  casok) if [ $((a & m)) = $((b & m)) ]; then new=$(( (a + 1) & m )); else new=$a; fi ;;
              esac
              slot=$(( (-1 & ~m) | new ))
              printf '    store_i64(p, -1);\n    atomic_store_%s(p, %s);\n' "$wn" "$(u "$a")"
              case $op in
                  add|sub|and|or|xor) call="atomic_fetch_${op}_$wn(p, $(u "$b"))"; printf '    $if (%s != %s) { $ret %d; }\n' "$call" "$(u "$a")" "$n" ;;
                  exchange) printf '    $if (atomic_exchange_%s(p, %s) != %s) { $ret %d; }\n' "$wn" "$(u "$b")" "$(u "$a")" "$n" ;;
                  cas) printf '    $if (atomic_compare_exchange_%s(p, %s, %s) != %s) { $ret %d; }\n' "$wn" "$(u "$b")" "$(u $(( (a + 1) & m )))" "$(u "$a")" "$n" ;;
                  casok)
                      if [ $((a & m)) = $((b & m)) ]; then
                          printf '    $if (atomic_compare_exchange_ok_%s(p, %s, %s) == false) { $ret %d; }\n' "$wn" "$(u "$b")" "$(u $(( (a + 1) & m )))" "$n"
                      else
                          printf '    $if (atomic_compare_exchange_ok_%s(p, %s, %s)) { $ret %d; }\n' "$wn" "$(u "$b")" "$(u $(( (a + 1) & m )))" "$n"
                      fi ;;
              esac
              printf '    $if (atomic_load_%s(p) != %s) { $ret %d; }\n' "$wn" "$(u "$new")" "$n"
              printf '    $if (load_i64(p) != %d) { $ret %d; }\n' "$slot" "$n"
          done; done
          printf '    $ret 0;\n}\n'
        } > "$f.vtra"
        : > "$f.rc"; rm -f "$f.rc"
    done
    # the orderings of loads and stores
    f=$OUT/generated_ordered_$wn
    { header
      n=0
      for a in $vals; do
          n=$((n + 1))
          for st in store store_release store_relaxed; do
              for ld in load load_acquire load_relaxed; do
                  printf '    store_i64(p, -1);\n    atomic_%s_%s(p, %s);\n' "$st" "$wn" "$(u "$a")"
                  printf '    $if (atomic_%s_%s(p) != %s) { $ret %d; }\n' "$ld" "$wn" "$(u "$a")" "$n"
                  printf '    $if (load_i64(p) != %d) { $ret %d; }\n' "$(( (-1 & ~m) | a ))" "$n"
              done
          done
      done
      printf '    $ret 0;\n}\n'
    } > "$f.vtra"
done
# hostile: sixty nested fetch-adds, each adding the result of the inner one to the same cell (a Fibonacci recurrence); the value and the cell are simulated here
depth=60; cellv=0; v=1; k=0
while [ $k -lt $depth ]; do old=$cellv; cellv=$((cellv + v)); v=$old; k=$((k + 1)); done
{ header
  printf "    \$if ("
  i=0; while [ $i -lt $depth ]; do printf "atomic_fetch_add_u64(p, "; i=$((i + 1)); done
  printf "1"
  i=0; while [ $i -lt $depth ]; do printf ")"; i=$((i + 1)); done
  printf " != %d) { \$ret 1; }\n" "$v"
  printf "    \$if (atomic_load_u64(p) != %d) { \$ret 2; }\n    \$ret 0;\n}\n" "$cellv"
} > "$OUT/generated_hostile_sixty_nested_fetch_adds.vtra"
if [ -n "${REGEN_CHECK:-}" ]; then
    bad=0
    for f in "$OUT"/*; do cmp -s "$f" "$DEST/$(basename "$f")" || { echo "FAIL atomic_operations/$(basename "$f"): differs from the generator"; bad=1; }; done
    exit $bad
fi
