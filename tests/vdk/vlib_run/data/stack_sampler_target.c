/* stack_sampler_target.c : two threads that spin in known call chains; built optimised, without frame pointers. Ends by itself after 30 seconds. */
#include <pthread.h>
#include <unistd.h>
volatile unsigned long sink;
volatile int stop_flag;
__attribute__((noinline)) void leaf_spin(void) { while (!stop_flag) sink++; }
__attribute__((noinline)) void middle_call(void) { leaf_spin(); sink++; }
__attribute__((noinline)) void outer_call(void) { middle_call(); sink++; }
__attribute__((noinline)) void side_leaf(void) { while (!stop_flag) sink++; }
__attribute__((noinline)) void *side_thread(void *a) { side_leaf(); return a; }
int main(void) { pthread_t t; alarm(30); pthread_create(&t, 0, side_thread, 0); outer_call(); return 0; }
