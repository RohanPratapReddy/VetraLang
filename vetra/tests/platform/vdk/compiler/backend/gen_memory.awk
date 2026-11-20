# gen_memory.awk : generates the grid cases of the typed memory hooks (hooks and listing in the format of memory/cases.txt) into DIR/grid.cases.
# The model here is written from the specification (ladder_templates_b.table and level_one_b_semantics.md), independent of the compiler parts;
# the listings are assembled by GNU as. Usage: awk -f gen_memory.awk -v dir=DIR
function le4(v) { return sprintf("%02x %02x %02x %02x", v % 256, int(v / 256) % 256, int(v / 65536) % 256, int(v / 16777216) % 256) }
function round16(v) { return int((v + 15) / 16) * 16 }
function reg(i) { return (i == 0 ? "rdi" : i == 1 ? "rsi" : i == 2 ? "rdx" : i == 3 ? "rcx" : i == 4 ? "r8" : "r9") }
BEGIN {
    out = dir "/grid.cases"; printf "" > out
    nc = split("1 2 127 128 255 256 32767 65535 65536 2147483646 2147483647 2147483648 4294967294 4294967295", counts, " ")
    ns = split("1 2 3 4 8 16 100 65536 2147483647", sizes, " ")
    for (i = 1; i <= nc; i++) for (j = 1; j <= ns; j++) {
        c = counts[i]; z = sizes[j]
        print "@case index_array_n" c "_size" z > out
        print "@head\nm_index_open 0\nm_index_close 0 " c " " z "\n@tail\n@asm\n@pro_raw 0\npush rax" > out
        if (c <= 2147483647) print ".bytes 48 3d " le4(c) > out; else print "movabs rcx, " c "\ncmp rax, rcx" > out
        print "jae bounds_stub" > out
        if (z != 1) print ".bytes 48 69 c0 " le4(z) > out
        print "pop rcx\nadd rax, rcx\n@epi\n@bounds\n@end" > out
    }
    for (j = 1; j <= ns; j++) {
        z = sizes[j]
        print "@case index_fat_size" z > out
        print "@head\nm_index_open 1\nm_index_close 1 0 " z "\n@tail\n@asm\n@pro_raw 0\npush rax\npush rdx\npop rdx\ncmp rax, rdx\njae bounds_stub" > out
        if (z != 1) print ".bytes 48 69 c0 " le4(z) > out
        print "pop rcx\nadd rax, rcx\n@epi\n@bounds\n@end" > out
    }
    for (j = 1; j <= ns; j++) for (v = 0; v < 4; v++) {
        z = sizes[j]; lo = (v % 2 == 0); hi = (v < 2)
        print "@case slice_size" z "_lo" lo "_hi" hi > out
        print "@head\nslots 4\nm_slice_open" > out
        if (lo) print "local_load 2" > out; else print "int 0" > out
        print "m_slice_lo" > out
        if (hi) print "local_load 3" > out; else print "m_slice_hi_default" > out
        print "m_slice_close " z "\n@tail\n@asm\n@pro_raw 32\npush rax\npush rdx" > out
        print (lo ? "mov rax, [rbp-24]" : "mov eax, 0") > out
        print "push rax" > out
        print (hi ? "mov rax, [rbp-32]" : "mov rax, [rsp+8]") > out
        print ".bytes 48 3b 44 24 08\nja bounds_stub\npop rcx\ncmp rcx, rax\nja bounds_stub\nsub rax, rcx\nmov rdx, rax\nadd rsp, 8\npop rax" > out
        if (z != 1) print ".bytes 48 69 c9 " le4(z) > out
        print "add rax, rcx\n@epi\n@bounds\n@end" > out
    }
    for (s = 0; s <= 40; s++) {
        fs = round16((s + 2) * 8)
        print "@case fat_load_slot" s > out
        print "@head\nslots " (s + 2) "\nm_fat_load " s "\n@tail\n@asm\n@pro_raw " fs "\nmov rax, [rbp" sprintf("%+d", -8 * (s + 2)) "]\nmov rdx, [rbp" sprintf("%+d", -8 * (s + 1)) "]\n@epi\n@end" > out
        print "@case fat_store_slot" s > out
        print "@head\nslots " (s + 2) "\nm_fat_store " s "\n@tail\n@asm\n@pro_raw " fs "\nmov [rbp" sprintf("%+d", -8 * (s + 2)) "], rax\nmov [rbp" sprintf("%+d", -8 * (s + 1)) "], rdx\n@epi\n@end" > out
    }
    nm = split("1 2 3 5 16 17", ms, " ")
    for (s = 0; s <= 24; s++) for (k = 1; k <= nm; k++) {
        m = ms[k]; fs = round16((s + m) * 8)
        print "@case zero_fill_slot" s "_m" m > out
        print "@head\nslots " (s + m) "\nm_zero_fill " s " " m "\n@tail\n@asm\n@pro_raw " fs "\nlea rdi, [rbp" sprintf("%+d", -8 * (s + m)) "]\nxor eax, eax\nmov ecx, " m "\nrep stosq\n@epi\n@end" > out
    }
    for (i = 1; i <= 24; i++) {
        print "@case call_arg_fat_index" i > out
        print "@head\nm_call_arg_fat " i "\n@tail\n@asm\n@pro_raw 0" > out
        if (i + 1 <= 6) print "push rax\npush rdx" > out
        else if (i == 6) print "push rax\nmov [rsp+48], rdx" > out
        else {
            d = 48 + 8 * (i - 7)
            print "mov [rsp+" d "], rax\nmov [rsp+" (d + 8) "], rdx" > out
        }
        print "@epi\n@end" > out
    }
    for (j = 0; j <= 12; j++) {
        print "@case param_fat_slot" j > out
        print "@head\nm_param_fat " j "\n@tail\n@asm\n@pro_raw " round16((j + 2) * 8) > out
        for (a = 0; a < 2; a++) {
            arg = j + a; fr = (a == 0) ? j + 1 : j
            if (arg < 6) print "mov [rbp" sprintf("%+d", -8 * (fr + 1)) "], " reg(arg) > out
            else print "mov rax, [rbp+" (16 + 8 * (arg - 6)) "]\nmov [rbp" sprintf("%+d", -8 * (fr + 1)) "], rax" > out
        }
        print "@epi\n@end" > out
    }
    for (o = 0; o <= 400; o += 8) {
        print "@case field_address_" o > out
        print "@head\nm_field_address " o "\n@tail\n@asm\n@pro_raw 0" > out
        if (o <= 127) print ".bytes 48 8d 40 " sprintf("%02x", o) > out; else print ".bytes 48 8d 80 " le4(o) > out
        print "@epi\n@end" > out
    }
}
