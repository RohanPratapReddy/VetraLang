/* The Linux system calls the C halves need, written directly so that nothing of a C library is linked: x86_64, and the shared table of
   ARM64 and RISC-V 64. */
typedef unsigned long long u64;
typedef long long i64;

#if defined(__x86_64__)
enum { N_READ = 0, N_WRITE = 1, N_CLOSE = 3, N_MMAP = 9, N_MPROTECT = 10, N_FORK = 57, N_WAIT = 61, N_EXIT = 231, N_DUP = 292, N_PIPE = 293 };
static long system_call(long number, long a, long b, long c, long d, long e, long f) {
    long r;
    register long r10 __asm__("r10") = d;
    register long r8 __asm__("r8") = e;
    register long r9 __asm__("r9") = f;
    __asm__ volatile("syscall" : "=a"(r) : "a"(number), "D"(a), "S"(b), "d"(c), "r"(r10), "r"(r8), "r"(r9) : "rcx", "r11", "memory");
    return r;
}
static long make_process(void) { return system_call(N_FORK, 0, 0, 0, 0, 0, 0); }
#elif defined(__aarch64__)
enum { N_READ = 63, N_WRITE = 64, N_CLOSE = 57, N_MMAP = 222, N_MPROTECT = 226, N_CLONE = 220, N_WAIT = 260, N_EXIT = 94, N_DUP = 24, N_PIPE = 59 };
static long system_call(long number, long a, long b, long c, long d, long e, long f) {
    register long x8 __asm__("x8") = number;
    register long x0 __asm__("x0") = a;
    register long x1 __asm__("x1") = b;
    register long x2 __asm__("x2") = c;
    register long x3 __asm__("x3") = d;
    register long x4 __asm__("x4") = e;
    register long x5 __asm__("x5") = f;
    __asm__ volatile("svc #0" : "+r"(x0) : "r"(x8), "r"(x1), "r"(x2), "r"(x3), "r"(x4), "r"(x5) : "memory");
    return x0;
}
static long make_process(void) { return system_call(N_CLONE, 17, 0, 0, 0, 0, 0); }
#elif defined(__riscv) && __riscv_xlen == 64
enum { N_READ = 63, N_WRITE = 64, N_CLOSE = 57, N_MMAP = 222, N_MPROTECT = 226, N_CLONE = 220, N_WAIT = 260, N_EXIT = 94, N_DUP = 24, N_PIPE = 59 };
static long system_call(long number, long a, long b, long c, long d, long e, long f) {
    register long a7 __asm__("a7") = number;
    register long a0 __asm__("a0") = a;
    register long a1 __asm__("a1") = b;
    register long a2 __asm__("a2") = c;
    register long a3 __asm__("a3") = d;
    register long a4 __asm__("a4") = e;
    register long a5 __asm__("a5") = f;
    __asm__ volatile("ecall" : "+r"(a0) : "r"(a7), "r"(a1), "r"(a2), "r"(a3), "r"(a4), "r"(a5) : "memory");
    return a0;
}
static long make_process(void) { return system_call(N_CLONE, 17, 0, 0, 0, 0, 0); }
#else
#error "the target of this test is x86_64, ARM64 or RISC-V 64"
#endif

static void leave(long status) { for (;;) system_call(N_EXIT, status, 0, 0, 0, 0, 0); }
/* readable and writable memory that the processes made later see too */
static char *shared_memory(long bytes) {
    long r = system_call(N_MMAP, 0, bytes, 3, 0x21, -1, 0);
    if (r < 0 && r > -4096) leave(70);
    return (char *)r;
}
/* the exit status of a child, or 128 and the signal that ended it */
static long wait_for(long child) {
    int status = 0;
    long r;
    do r = system_call(N_WAIT, child, (long)&status, 0, 0, 0, 0); while (r == -4);
    if (r < 0) return -1;
    if (status & 127) return 128 + (status & 127);
    return (status >> 8) & 255;
}
static long text_size(const char *s) { long n = 0; while (s[n]) n++; return n; }
static void say(const char *s) { system_call(N_WRITE, 1, (long)s, text_size(s), 0, 0, 0); }
static void say_number(i64 v) {
    char t[24];
    int k = 23;
    u64 x = v < 0 ? 0 - (u64)v : (u64)v;
    t[k] = 0;
    do { t[--k] = (char)('0' + x % 10); x /= 10; } while (x);
    if (v < 0) t[--k] = '-';
    say(t + k);
}
