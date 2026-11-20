#include <stdint.h>
#include <stddef.h>

int dense_switch(int x) { switch (x) { case 0: return 11; case 1: return 22; case 2: return 5; case 3: return 99; case 4: return 7; case 5: return 31; case 6: return 64; case 7: return 2; default: return -1; } }
void sink(int);
void dense_effects(int x) { switch (x) { case 0: sink(1); break; case 1: sink(3); break; case 2: sink(5); break; case 3: sink(7); break; case 4: sink(9); break; case 5: sink(11); break; default: sink(0); } }
