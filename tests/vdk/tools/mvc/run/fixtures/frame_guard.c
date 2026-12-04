/* A stack with one guard page and ordinary memory below it. The mvc half is entered near the end of that stack with frames larger than the
   guard: the process must fault in the guard and the memory below must keep its bytes. */
#include "kernel_calls.h"

enum { VICTIM = 262144, GUARD = 4096, STACK = 16384 };

/* enters the function on the given stack; when it returns the process ends with status 0 */
static void run_on(char *top, void (*entry)(void)) {
#if defined(__x86_64__)
    __asm__ volatile("mov %0, %%rsp\n\tcall *%1\n\tmov $231, %%eax\n\txor %%edi, %%edi\n\tsyscall" : : "r"(top), "r"(entry));
#elif defined(__aarch64__)
    __asm__ volatile("mov sp, %0\n\tblr %1\n\tmov x0, #0\n\tmov x8, #94\n\tsvc #0" : : "r"(top), "r"(entry));
#else
    __asm__ volatile("mv sp, %0\n\tjalr %1\n\tli a0, 0\n\tli a7, 94\n\tecall" : : "r"(top), "r"(entry));
#endif
    __builtin_unreachable();
}

/* 0 when the entry faulted and left the memory below the guard alone, 1 otherwise */
int c_guarded(void (*entry)(void), const char *name) {
    char *region = shared_memory(VICTIM + GUARD + STACK);
    for (long i = 0; i < VICTIM; i++) region[i] = (char)0xAA;
    if (system_call(N_MPROTECT, (long)(region + VICTIM), GUARD, 0, 0, 0, 0) != 0) leave(71);
    long child = make_process();
    if (child == 0) run_on(region + VICTIM + GUARD + STACK, entry);
    long status = wait_for(child);
    long changed = 0;
    for (long i = 0; i < VICTIM; i++) changed += region[i] != (char)0xAA;
    if (status == 139 && changed == 0) return 0;
    say("wrong: ");
    say(name);
    say(": status ");
    say_number(status);
    say(", bytes changed below the guard ");
    say_number(changed);
    say("\n");
    return 1;
}
