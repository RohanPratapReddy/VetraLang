#!/bin/sh
# gen/atomic_threads.sh : writes the cases of the category atomic_threads: programs that start threads with the raw clone system call ($sys_call(56, ...) with
# CLONE_VM | CLONE_FS | CLONE_FILES | CLONE_SIGHAND | CLONE_THREAD | CLONE_SYSVSEM and a mapped stack) and hammer the atomic intrinsics from them. Every
# program ends with status 0 only when the shared cells hold the exact totals; the totals are computed here with shell arithmetic (threads times iterations
# modulo the width, bit masks, lock protected plain counters). REGEN_CHECK=1 verifies the committed files.
# Usage: sh gen/atomic_threads.sh | REGEN_CHECK=1 sh gen/atomic_threads.sh
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
DEST=$HERE/../cases/atomic_threads
if [ -n "${REGEN_CHECK:-}" ]; then
    OUT=$(mktemp -d "${TMPDIR:-/tmp}/atomic_threads.XXXXXX") || exit 99
    trap 'rm -rf "$OUT"' EXIT
else
    OUT=$DEST
fi
# scaffold: the shared cells live in the buffer shared (cell 0 at +0, the done counter at +8, the worker numbers at +16, plain counter at +32, lock at +40)
scaffold() {
cat <<'EOS'
$lang: 3;
$buf[uint8:4096] shared;
$fn:"spawn"(int64 stack) -> int64 {
    $if ($sys_call(56, 0x50F00, stack, 0, 0, 0) == 0) {
        worker();
        $sys_call(60, 0);
    }
    $ret 0;
}
$fn:"stack_new"() -> int64 {
    $var: int64 base <- $sys_call(9, 0, 65536, 3, 34, -1, 0);
    $ret base + 65536 - 64;
}
$fn:"launch"(int64 count) -> int64 {
    $var: int64 i <- 0;
    $while (i < count) {
        spawn(stack_new());
        i <- i + 1;
    }
    $while (atomic_load_u64(shared + 8) != count) {
        cpu_pause();
    }
    $ret 0;
}
$fn:"finish"() -> int64 {
    atomic_fetch_add_u64(shared + 8, 1);
    $ret 0;
}
EOS
}
THREADS=4
ITER=25000
case_counter() { # width name
    w=$1; wn=$2
    case $w in 1) mod=256 ;; 2) mod=65536 ;; 4) mod=4294967296 ;; *) mod=0 ;; esac
    total=$((THREADS * ITER)); [ "$mod" != 0 ] && total=$((total % mod))
    { scaffold
      printf '$fn:"worker"() -> int64 {\n    $var: int64 i <- 0;\n    $while (i < %d) {\n        atomic_fetch_add_%s(shared, 1);\n        i <- i + 1;\n    }\n    finish();\n    $ret 0;\n}\n' "$ITER" "$wn"
      printf '$fn:"main"() -> int64 {\n    launch(%d);\n    $if (atomic_load_%s(shared) != %d) { $ret 1; }\n    $ret 0;\n}\n' "$THREADS" "$wn" "$total"
    } > "$OUT/generated_four_threads_add_to_one_${wn}_cell.vtra"
    # fetch_sub from a full counter down to its expected value
    start=$(( (THREADS * ITER + 7) )); left=7
    { scaffold
      printf '$fn:"worker"() -> int64 {\n    $var: int64 i <- 0;\n    $while (i < %d) {\n        atomic_fetch_sub_%s(shared, 1);\n        i <- i + 1;\n    }\n    finish();\n    $ret 0;\n}\n' "$ITER" "$wn"
      printf '$fn:"main"() -> int64 {\n    atomic_store_%s(shared, %d);\n    launch(%d);\n    $if (atomic_load_%s(shared) != %d) { $ret 1; }\n    $ret 0;\n}\n' "$wn" "$(( start % (mod == 0 ? 4611686018427387904 : mod) ))" "$THREADS" "$wn" "$left"
    } > "$OUT/generated_four_threads_subtract_from_one_${wn}_cell.vtra"
    # compare-exchange retry loop increments
    { scaffold
      printf '$fn:"worker"() -> int64 {\n    $var: int64 i <- 0;\n    $while (i < %d) {\n        $while (1) {\n            $var: uint64 old <- atomic_load_%s(shared) as uint64;\n            $if (atomic_compare_exchange_ok_%s(shared, old, old + 1)) { $break; }\n            cpu_pause();\n        }\n        i <- i + 1;\n    }\n    finish();\n    $ret 0;\n}\n' "$((ITER / 5))" "$wn" "$wn"
      printf '$fn:"main"() -> int64 {\n    launch(%d);\n    $if (atomic_load_%s(shared) != %d) { $ret 1; }\n    $ret 0;\n}\n' "$THREADS" "$wn" "$(( THREADS * (ITER / 5) % (mod == 0 ? 4611686018427387904 : mod) ))"
    } > "$OUT/generated_four_threads_retry_compare_exchange_on_${wn}_cell.vtra"
    # the 8 bit cell next to another cell keeps its neighbour: exchange of the neighbour by one thread never changes this cell
}
case_counter 1 u8
case_counter 2 u16
case_counter 4 u32
case_counter 8 u64
# bit masks: each worker owns one bit
{ scaffold
  printf '$fn:"worker"() -> int64 {\n    $var: int64 k <- atomic_fetch_add_u64(shared + 16, 1) as int64;\n    $var: int64 i <- 0;\n    $while (i < 1000) {\n        atomic_fetch_or_u32(shared, 1 <&s k);\n        atomic_fetch_and_u32(shared + 4, ~(1 <&s k));\n        atomic_fetch_xor_u32(shared + 24, 255);\n        i <- i + 1;\n    }\n    finish();\n    $ret 0;\n}\n'
  printf '$fn:"main"() -> int64 {\n    atomic_store_u32(shared + 4, 4294967295);\n    launch(%d);\n    $if (atomic_load_u32(shared) != %d) { $ret 1; }\n    $if (atomic_load_u32(shared + 4) != %d) { $ret 2; }\n    $if (atomic_load_u32(shared + 24) != 0) { $ret 3; }\n    $ret 0;\n}\n' "$THREADS" "$(( (1 << THREADS) - 1 ))" "$(( 4294967295 & ~((1 << THREADS) - 1) ))"
} > "$OUT/generated_each_thread_sets_and_clears_its_own_bit.vtra"
# a spin lock from compare-exchange and a release store protecting a plain counter
{ scaffold
  printf '$fn:"worker"() -> int64 {\n    $var: int64 i <- 0;\n    $while (i < 20000) {\n        $while (atomic_compare_exchange_u32(shared + 40, 0, 1) != 0) {\n            cpu_pause();\n        }\n        store_i64(shared + 32, load_i64(shared + 32) + 1);\n        atomic_store_release_u32(shared + 40, 0);\n        i <- i + 1;\n    }\n    finish();\n    $ret 0;\n}\n'
  printf '$fn:"main"() -> int64 {\n    launch(%d);\n    $if (load_i64(shared + 32) != %d) { $ret 1; }\n    $ret 0;\n}\n' "$THREADS" "$((THREADS * 20000))"
} > "$OUT/generated_spin_lock_keeps_a_plain_counter_exact.vtra"
# a ticket lock from fetch_add
{ scaffold
  printf '$fn:"worker"() -> int64 {\n    $var: int64 i <- 0;\n    $while (i < 20000) {\n        $var: uint32 ticket <- atomic_fetch_add_u32(shared + 40, 1);\n        $while (atomic_load_u32(shared + 44) != ticket) {\n            cpu_pause();\n        }\n        store_i64(shared + 32, load_i64(shared + 32) + 1);\n        atomic_fetch_add_u32(shared + 44, 1);\n        i <- i + 1;\n    }\n    finish();\n    $ret 0;\n}\n'
  printf '$fn:"main"() -> int64 {\n    launch(%d);\n    $if (load_i64(shared + 32) != %d) { $ret 1; }\n    $ret 0;\n}\n' "$THREADS" "$((THREADS * 20000))"
} > "$OUT/generated_ticket_lock_keeps_a_plain_counter_exact.vtra"
# exchange hands a token around: the sum of everything received equals the sum of everything handed in
{ scaffold
  printf '$fn:"worker"() -> int64 {\n    $var: int64 k <- atomic_fetch_add_u64(shared + 16, 1) as int64;\n    $var: int64 i <- 0;\n    $while (i < 10000) {\n        $var: uint64 got <- atomic_exchange_u64(shared, 1);\n        atomic_fetch_add_u64(shared + 56, got);\n        i <- i + 1;\n    }\n    finish();\n    $ret k * 0;\n}\n'
  printf '$fn:"main"() -> int64 {\n    atomic_store_u64(shared, 1);\n    launch(%d);\n    $var: uint64 sum <- atomic_load_u64(shared + 56);\n    $var: uint64 last <- atomic_load_u64(shared);\n    $if (sum + last != %d) { $ret 1; }\n    $ret 0;\n}\n' "$THREADS" "$((THREADS * 10000 + 1))"
} > "$OUT/generated_exchange_conserves_the_token.vtra"
# release and acquire message passing between the main thread and one worker
{ scaffold
  cat <<'EOS'
$fn:"worker"() -> int64 {
    $var: int64 i <- 0;
    $while (i < 2000) {
        $while (atomic_load_acquire_u32(shared + 128) != i) {
            cpu_pause();
        }
        store_i64(shared + 64, i * 3 + 1);
        store_i64(shared + 72, i * 5 + 2);
        atomic_store_release_u32(shared + 132, i + 1);
        i <- i + 1;
    }
    finish();
    $ret 0;
}
$fn:"main"() -> int64 {
    $var: int64 i <- 0;
    spawn(stack_new());
    $while (i < 2000) {
        atomic_store_release_u32(shared + 128, i);
        $while (atomic_load_acquire_u32(shared + 132) != i + 1) {
            cpu_pause();
        }
        $if (load_i64(shared + 64) != i * 3 + 1) { $ret 1; }
        $if (load_i64(shared + 72) != i * 5 + 2) { $ret 2; }
        i <- i + 1;
    }
    $ret 0;
}
EOS
} > "$OUT/generated_release_acquire_hand_over_of_two_words.vtra"
# futex: the parent sleeps until the worker stores the flag and wakes it
{ scaffold
  cat <<'EOS'
$fn:"worker"() -> int64 {
    $var: int64 i <- 0;
    $while (i < 2000000) {
        i <- i + 1;
    }
    atomic_store_u32(shared + 128, 1);
    $sys_call(202, shared + 128, 1, 1, 0, 0, 0);
    finish();
    $ret 0;
}
$fn:"main"() -> int64 {
    spawn(stack_new());
    $while (atomic_load_u32(shared + 128) == 0) {
        $sys_call(202, shared + 128, 0, 0, 0, 0, 0);
    }
    $sys_write(1, "woke\n", 5);
    $ret 0;
}
EOS
} > "$OUT/generated_futex_wait_wakes_when_the_worker_stores_and_wakes.vtra"
printf 'woke\n' > "$OUT/generated_futex_wait_wakes_when_the_worker_stores_and_wakes.out"
if [ -n "${REGEN_CHECK:-}" ]; then
    bad=0
    for f in "$OUT"/*; do cmp -s "$f" "$DEST/$(basename "$f")" || { echo "FAIL atomic_threads/$(basename "$f"): differs from the generator"; bad=1; }; done
    exit $bad
fi
