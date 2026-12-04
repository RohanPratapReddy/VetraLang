/* the C half of ../../compare/win64.vtra: functions and callers in the Microsoft x64 convention and in the System V one */
#include <stdint.h>

#define MS __attribute__((ms_abi))

typedef MS int64_t (*ms_mix)(int8_t, uint8_t, int16_t, uint16_t, int32_t, uint32_t, int64_t, uint64_t, int32_t);
typedef int64_t (*plain_eight)(int64_t, int64_t, int64_t, int64_t, int64_t, int64_t, int64_t, int64_t);

MS int64_t c_ms_mix(int8_t a, uint8_t b, int16_t c, uint16_t d, int32_t e, uint32_t f, int64_t g, uint64_t h, int32_t i) {
    return a + 3 * (int64_t)b + 5 * (int64_t)c + 7 * (int64_t)d + 11 * (int64_t)e + 13 * (int64_t)f + 17 * g + 19 * (int64_t)h + 23 * (int64_t)i;
}
MS int64_t c_ms_none(void) { return 77; }
MS int8_t c_ms_narrow(int64_t a) { return (int8_t)a; }
MS int64_t c_ms_frame(void) { return (int64_t)((uintptr_t)__builtin_frame_address(0) & 15); }
/* writes the 32 bytes above its return address, which every caller in this convention has to leave free */
__attribute__((naked)) MS void c_ms_scribble(void) {
    __asm__("movq $-1, 8(%rsp)\n movq $-1, 16(%rsp)\n movq $-1, 24(%rsp)\n movq $-1, 32(%rsp)\n ret");
}
MS int64_t c_ms_calls_plain(plain_eight f, int64_t base) { return f(base, 2, 3, 4, 5, 6, 7, 8); }
int64_t c_calls_ms(ms_mix f) { return f(-1, 200, -300, 40000, -5, 4000000000u, -7, 8, -9); }
/* calls a function of the Microsoft convention by hand with marks in rdi and rsi, which it has to keep */
int64_t c_keeps(ms_mix f) {
    uint64_t di, si;
    int64_t answer = (int64_t)(uintptr_t)f;
    __asm__ volatile(
        "mov %%rsp, %%r15\n sub $256, %%rsp\n and $-16, %%rsp\n sub $96, %%rsp\n"
        "movq $5, 32(%%rsp)\n movq $6, 40(%%rsp)\n movq $7, 48(%%rsp)\n movq $8, 56(%%rsp)\n movq $9, 64(%%rsp)\n"
        "mov $1, %%rcx\n mov $2, %%rdx\n mov $3, %%r8\n mov $4, %%r9\n"
        "mov $0x1111, %%rdi\n mov $0x2222, %%rsi\n"
        "call *%%rax\n mov %%r15, %%rsp\n"
        : "=D"(di), "=S"(si), "+a"(answer)
        :
        : "rcx", "rdx", "r8", "r9", "r10", "r11", "r15", "memory", "cc");
    if (di != 0x1111 || si != 0x2222) return -1;
    return answer;
}
