# constants.awk : the generated cases of the category constants (driven by constants.sh). Needs u64.awk, model.awk and exprgen.awk loaded first.
# Variables: OUT (directory to write), HELPERS (file with the printing helpers), PROGRAMS (number of programs), PER (constants per program).
# Every program declares PER constants whose initializers are random constant expressions (see exprgen.awk) over literals (with suffixes and
# character literals), true/false and the earlier constants of the program; blocks are written in reverse order so that most constants are used
# before their declaration. main prints every constant as a decimal after `as int64`. The expected output comes from the awk model.
BEGIN {
    for (p = 1; p <= PROGRAMS; p++) {
        x_init(1000 + p, 1, 1)
        name = sprintf("expressions_%03d", p)
        src = OUT "/" name ".vtra"; outf = OUT "/" name ".out"
        printf "" > src; printf "" > outf
        nc = 0
        while (nc < PER) {
            nb = 1 + x_rand(5); if (nc + nb > PER) nb = PER - nc
            delete BT
            for (i = 1; i <= nb; i++) {
                root = x_make(1 + x_rand(3)); decl = x_declared(root); nc++
                nm = "V" nc
                BT[i] = "$const: " decl " " nm " <- " X_TEXT[root] ";"
                WANT[nc] = u_sdec(X_VAL[root])
                x_pool_add(nm, x_aliaskind(decl), X_VAL[root])
            }
            if (x_rand(2)) { for (i = nb; i >= 1; i--) print BT[i] >> src } else { for (i = 1; i <= nb; i++) print BT[i] >> src }
        }
        print "$fn:\"main\"() -> int64 {" >> src
        for (i = 1; i <= PER; i++) { print "    put_i64(V" i " as int64); put_nl();" >> src; print WANT[i] >> outf }
        print "    $ret 0;\n}" >> src
        while ((getline l < HELPERS) > 0) print l >> src
        close(HELPERS); close(src); close(outf)
    }
}
