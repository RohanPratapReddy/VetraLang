#!/bin/sh
# gen_elf_loader.sh [--check] : writes elf_loader.vtra (from elf_loader.tmpl) and elf_loader.expect (POSIX sh, gcc, od, awk).
# The oracle is the C compiler and the operating system: a freestanding shared object is built with gcc (the fixture below), its bytes are embedded in the test unit as an array, and every
# expected answer is printed by the SAME C source compiled into a native program and executed here (the numbers come from machine code of the C compiler, not from this library).
# The constructor of the object adds 1000 to its counter; the native program shows the same effect. With --check the generated files are compared with the committed ones.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
command -v gcc > /dev/null || { echo "SKIP(gcc)"; exit 0; }
T=$(mktemp -d "${TMPDIR:-/tmp}/elfgen.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
cat > "$T/fixture.c" <<'EOC'
typedef unsigned long u64;
u64 add_mix(u64 a, u64 b, u64 c) { return a + b * 10 + c * 100; }
u64 six(u64 a, u64 b, u64 c, u64 d, u64 e, u64 f) { return a + 2 * b + 3 * c + 4 * d + 5 * e + 6 * f; }
static u64 counter = 7;
u64 bump(u64 n) { counter += n; return counter; }
u64 get_counter(void) { return counter; }
const char greeting[] = "hello from the shared object";
u64 greeting_len(void) { u64 n = 0; while (greeting[n]) n++; return n; }
u64 fib(u64 n) { return n < 2 ? n : fib(n - 1) + fib(n - 2); }
typedef u64 (*op_fn)(u64, u64);
static u64 op_add(u64 a, u64 b) { return a + b; }
static u64 op_mul(u64 a, u64 b) { return a * b; }
op_fn const op_table[2] = { op_add, op_mul };
u64 apply(u64 i, u64 a, u64 b) { return op_table[i](a, b); }
extern u64 host_scale(u64 x);
u64 call_host(u64 x) { return host_scale(x) + 1; }
int global_arr[4] = { 1, 2, 3, 4 };
u64 sum_arr(void) { u64 s = 0; for (int i = 0; i < 4; i++) s += global_arr[i]; return s; }
void __attribute__((constructor)) init_counter(void) { counter += 1000; }
u64 take_callback(u64 (*cb)(u64, u64), u64 a, u64 b) { return cb(a, b) * 2; }
EOC
cat > "$T/harness.c" <<'EOC'
#include <stdio.h>
#include "fixture.c"
u64 host_scale(u64 x) { return x * 3; }
static u64 cb_mix(u64 a, u64 b) { return a * 100 + b; }
int main(void) {
    printf("add_mix %lu\n", add_mix(5, 6, 7));
    printf("six %lu\n", six(1, 2, 3, 4, 5, 6));
    printf("counter0 %lu\n", get_counter());
    printf("bump %lu\n", bump(10));
    printf("counter1 %lu\n", get_counter());
    printf("greeting_len %lu\n", greeting_len());
    printf("fib %lu\n", fib(20));
    printf("apply_add %lu\n", apply(0, 6, 7));
    printf("apply_mul %lu\n", apply(1, 6, 7));
    printf("call_host %lu\n", call_host(5));
    printf("sum_arr %lu\n", sum_arr());
    printf("take_callback %lu\n", take_callback(cb_mix, 3, 4));
    printf("greeting_first %d\n", greeting[0]);
    printf("global_arr2 %d\n", global_arr[2]);
    return 0;
}
EOC
gcc -shared -fPIC -nostdlib -O1 -fno-stack-protector -fno-plt -Wl,--hash-style=gnu -Wl,-z,noseparate-code -Wl,-z,norelro -Wl,--build-id=none -s -o "$T/fixture.so" "$T/fixture.c" || exit 1
gcc -O1 -I"$T" -o "$T/harness" "$T/harness.c" || exit 1
"$T/harness" > "$T/want.txt" || exit 1
SIZE=$(wc -c < "$T/fixture.so")
od -An -v -tu1 "$T/fixture.so" | tr -s ' \n' ',' | sed 's/^,//; s/,$//' > "$T/bytes.txt"
awk -v size="$SIZE" -v bf="$T/bytes.txt" -v wf="$T/want.txt" '
    BEGIN { getline bytes < bf; while ((getline l < wf) > 0) { split(l, a, " "); want[a[1]] = a[2] } }
    { line = $0
      while (match(line, /@[A-Za-z_0-9]+@/)) {
          key = substr(line, RSTART + 1, RLENGTH - 2)
          if (key == "SIZE") rep = size; else if (key == "BYTES") rep = bytes; else if (key in want) rep = want[key]; else { print "gen_elf_loader: unknown marker " key > "/dev/stderr"; exit 1 }
          line = substr(line, 1, RSTART - 1) rep substr(line, RSTART + RLENGTH)
      }
      print line }' "$HERE/elf_loader.tmpl" > "$T/elf_loader.vtra" || exit 1
awk '/chk_group\("/ { if (name != "") print "ok " name " " n; name = $0; sub(/.*chk_group\("/, "", name); sub(/".*/, "", name); n = 0; next }
     /chk_(i|u|true)\("/ && name != "" { c = $0; n += gsub(/chk_(i|u|true)\("/, "&", c) }
     END { print "ok " name " " n }' "$HERE/elf_loader.tmpl" > "$T/elf_loader.expect"
if [ "${1:-}" = "--check" ]; then
    cmp -s "$T/elf_loader.vtra" "$HERE/elf_loader.vtra" && cmp -s "$T/elf_loader.expect" "$HERE/elf_loader.expect" && { echo "gen_elf_loader: current"; exit 0; }
    echo "gen_elf_loader: DRIFT"; exit 1
fi
cp "$T/elf_loader.vtra" "$HERE/elf_loader.vtra"; cp "$T/elf_loader.expect" "$HERE/elf_loader.expect"
echo "gen_elf_loader: wrote elf_loader.vtra ($SIZE byte image)"
