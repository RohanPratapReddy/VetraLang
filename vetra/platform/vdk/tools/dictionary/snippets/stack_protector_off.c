#include <stdint.h>
#include <stddef.h>

void consume(char *);
void with_buffer(void) { char buf[64]; consume(buf); }
int with_array(int i) { int a[16]; for (int k = 0; k < 16; k++) a[k] = k; return a[i & 15]; }
