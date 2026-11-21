# const_unit.awk : writes a constant-statement source and the expected output of probes/const_probe.vtra from the random expression model
# (gen/exprgen.awk, gen/model.awk, u64.awk loaded first). Variables: SRC, WANT (files to write), CONSTS (constants.tbl), SEED, GROUPS.
# Constants are declared in blocks: a block of up to six constants whose initializers use earlier constants of the block (and of earlier
# blocks) is written in REVERSE order, so most of them are used before their declaration and the evaluator must compute them on demand.
# The probe has no suffix or character lexing (the language-level lexer is tested by the corpus), so none is generated here.
function kindnum(k) { return KN[k] }
BEGIN {
    while ((getline line < CONSTS) > 0) { split(line, f, " "); if (f[1] ~ /^TY_[A-Z0-9]+$/ && f[2] ~ /^[0-9]+$/) T[f[1]] = f[2] + 0 }
    close(CONSTS)
    KN["int64"] = T["TY_INT64"]; KN["uint64"] = T["TY_UINT64"]; KN["uint8"] = T["TY_UINT8"]; KN["bool"] = T["TY_BOOL"]; KN["lit"] = T["TY_LIT"]
    KN["int8"] = T["TY_INT8"]; KN["int16"] = T["TY_INT16"]; KN["int32"] = T["TY_INT32"]; KN["uint16"] = T["TY_UINT16"]; KN["uint32"] = T["TY_UINT32"]
    x_init(SEED, 0, 0)
    nconst = 0; nstmt = 0
    for (g = 1; g <= GROUPS; g++) {
        nb = 1 + x_rand(6); delete BT; delete BW
        for (i = 1; i <= nb; i++) {
            root = x_make(1 + x_rand(3)); decl = x_declared(root); nconst++
            name = "K" nconst
            BT[i] = "const_kw: " decl " " name " <- " X_TEXT[root] ";"
            BW[i] = "const " name " " X_VAL[root] " " kindnum(x_aliaskind(decl))
            x_pool_add(name, x_aliaskind(decl), X_VAL[root])
        }
        for (i = nb; i >= 1; i--) { print BT[i] > SRC; print BW[i] > WANT }
        # a few plain expression statements over the pool
        ne = 1 + x_rand(3)
        for (i = 1; i <= ne; i++) {
            root = x_make(1 + x_rand(3))
            print X_TEXT[root] ";" > SRC
            print "value " X_VAL[root] " " kindnum(X_KIND[root]) > WANT
        }
    }
    close(SRC); close(WANT)
}
