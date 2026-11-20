#include <stdint.h>
#include <stddef.h>

uint32_t load_relaxed(uint32_t *p) { return __atomic_load_n(p, __ATOMIC_RELAXED); }
uint32_t load_acquire(uint32_t *p) { return __atomic_load_n(p, __ATOMIC_ACQUIRE); }
uint32_t load_seqcst(uint32_t *p) { return __atomic_load_n(p, __ATOMIC_SEQ_CST); }
void store_relaxed(uint32_t *p, uint32_t v) { __atomic_store_n(p, v, __ATOMIC_RELAXED); }
void store_release(uint32_t *p, uint32_t v) { __atomic_store_n(p, v, __ATOMIC_RELEASE); }
void store_seqcst(uint32_t *p, uint32_t v) { __atomic_store_n(p, v, __ATOMIC_SEQ_CST); }
uint64_t load_dword_acquire(uint64_t *p) { return __atomic_load_n(p, __ATOMIC_ACQUIRE); }
