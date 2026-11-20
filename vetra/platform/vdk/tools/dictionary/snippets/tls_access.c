#include <stdint.h>
#include <stddef.h>

__thread int tls_counter;
__thread uint64_t tls_block[4];
extern __thread int tls_external;
int tls_read(void) { return tls_counter; }
void tls_write(int v) { tls_counter = v; }
uint64_t tls_index(size_t i) { return tls_block[i & 3]; }
int tls_read_external(void) { return tls_external; }
