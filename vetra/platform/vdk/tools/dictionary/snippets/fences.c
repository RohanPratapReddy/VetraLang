#include <stdint.h>
#include <stddef.h>

void fence_acquire(void) { __atomic_thread_fence(__ATOMIC_ACQUIRE); }
void fence_release(void) { __atomic_thread_fence(__ATOMIC_RELEASE); }
void fence_acqrel(void) { __atomic_thread_fence(__ATOMIC_ACQ_REL); }
void fence_seqcst(void) { __atomic_thread_fence(__ATOMIC_SEQ_CST); }
void fence_signal(void) { __atomic_signal_fence(__ATOMIC_SEQ_CST); }
