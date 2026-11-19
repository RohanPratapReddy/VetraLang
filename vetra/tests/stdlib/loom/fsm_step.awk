# fsm_step.awk FILE : triples FROM|TO|EVENT of a step style FSM (state_name table, step function) of one loom source file
/_state_name"/ { m = 1; next }
m && /^}/ { m = 0 }
m && /\$ret "state_[a-z0-9_]*"/ {
    n = $0; sub(/.*i == /, "", n); sub(/\).*/, "", n)
    v = $0; sub(/.*\$ret "/, "", v); sub(/".*/, "", v); sub(/^state_[a-z0-9]+_/, "", v); nm[n] = toupper(v)
}
/_step"/ { s = 1; next }
s && /^}/ { s = 0 }
s && /from == [0-9]+ && loom_str_eq/ {
    f = $0; sub(/.*from == /, "", f); sub(/ .*/, "", f)
    e = $0; sub(/.*event, "/, "", e); sub(/".*/, "", e)
    t = $0; sub(/.*\*to <- /, "", t); sub(/;.*/, "", t)
    print nm[f] "|" nm[t] "|" toupper(e)
}
