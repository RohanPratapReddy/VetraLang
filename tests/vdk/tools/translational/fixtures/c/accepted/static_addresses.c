struct node { int value; struct node *next; const char *label; };
static int cells[8] = { 1, 2, 3, 4, 5, 6, 7, 8 };
static struct node c, b, a;
static struct node a = { 1, &b, "first" };
static struct node b = { 2, &c, "second" };
static struct node c = { 3, 0, "third" };
int *third = &cells[2];
int *past = cells + 8;
int *middle = &cells[7] - 3;
int *start = cells;
long *nothing = 0;
int *field = &c.value;
const char *words[] = { "one", "two", "three" };
const char *letter = "abcdef" + 2;
static int sum_list(void) { int s = 0; for (struct node *n = &a; n; n = n->next) { s = s * 10 + n->value; s += n->label[0]; } return s; }
int main(void) {
    static int *cursor = &cells[1];
    int h = sum_list();
    h = h * 7 + *third + (int)(past - start) + *middle + *field + *cursor++;
    h += *cursor + letter[0];
    for (int i = 0; i < 3; i++) h = h * 3 + words[i][1];
    *third = 40;
    h += cells[2];
    return h % 251;
}
