/* a C unit for the comparison of linkers: calls, a jump table or its comparisons, initialised, zeroed and constant data */
int shared_total;
int small_value = 5;
static const int table[8] = {1, 2, 3, 4, 5, 6, 7, 8};
int *const pointers[2] = {&shared_total, &small_value};
extern unsigned step(unsigned);
unsigned c_helper(unsigned i) {
    switch (i & 7) {
    case 0: return step(i) + 1;
    case 1: return step(i) * 3;
    case 2: shared_total += i; return 2;
    case 3: return *pointers[i & 1];
    case 4: return small_value;
    case 5: return 100;
    default: return table[i & 7];
    }
}
