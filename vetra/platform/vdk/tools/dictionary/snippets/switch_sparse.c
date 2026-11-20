#include <stdint.h>
#include <stddef.h>

int sparse_switch(int x) { switch (x) { case 3: return 1; case 100: return 2; case 5000: return 3; case 77777: return 4; case -9: return 5; default: return 0; } }
int char_class(unsigned char c) { switch (c) { case 'a': case 'e': case 'i': case 'o': case 'u': return 1; case ' ': case '\t': case '\n': return 2; default: return 0; } }
