#include <stdint.h>
#include <stddef.h>

int cas_strong_seqcst(uint32_t *p, uint32_t *e, uint32_t d) { return __atomic_compare_exchange_n(p, e, d, 0, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST); }
int cas_weak_relaxed(uint32_t *p, uint32_t *e, uint32_t d) { return __atomic_compare_exchange_n(p, e, d, 1, __ATOMIC_RELAXED, __ATOMIC_RELAXED); }
int cas_strong_acqrel(uint64_t *p, uint64_t *e, uint64_t d) { return __atomic_compare_exchange_n(p, e, d, 0, __ATOMIC_ACQ_REL, __ATOMIC_ACQUIRE); }
int cas_weak_release(uint64_t *p, uint64_t *e, uint64_t d) { return __atomic_compare_exchange_n(p, e, d, 1, __ATOMIC_RELEASE, __ATOMIC_RELAXED); }
int cas_byte(uint8_t *p, uint8_t *e, uint8_t d) { return __atomic_compare_exchange_n(p, e, d, 0, __ATOMIC_ACQUIRE, __ATOMIC_ACQUIRE); }
