#include <stdint.h>
#include <stddef.h>

void *jump_buffer[5];
int save_point(void) { return __builtin_setjmp(jump_buffer); }
void jump_back(void) { __builtin_longjmp(jump_buffer, 1); }
