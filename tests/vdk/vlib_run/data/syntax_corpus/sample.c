#include <stdio.h>
#include "local.h"
#define MAX(a, b) ((a) > (b) ? (a) : (b))
#define LONG_MACRO \
    do { x++; } while (0)

/* block
   comment */
typedef struct node {
    int value;
    struct node *next;
} node_t;

static const unsigned long table[] = { 0x1F, 077, 10UL, 1.5f, .5, 1e10, 'a', '\n', '\x41' };

// line comment
int main(int argc, char **argv) {
    char *s = "hello\tworld\n\x41\\";
    wchar_t *w = L"wide";
    int i;
    for (i = 0; i < argc; i++) {
        if (argv[i] != NULL && i >= 1 || !s) {
            printf("%s %d\n", argv[i], i);
        } else {
            break;
        }
    }
    return a ? b : c << 2;
}

static void helper(void)
{
    node_t *p = malloc(sizeof(*p));
    p->next = NULL;
    switch (p->value) { case 1: break; default: return; }
}
