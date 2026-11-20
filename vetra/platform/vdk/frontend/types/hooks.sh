#!/bin/sh
# hooks.sh FRONTEND_DIR : connects the type space of this package to the files of the other packages (declaration scan and parameters in units/declare.vtra,
# type table assembly in driver/convert.vtra, entry block prologue in items/function.vtra, memory operations as pure in emit/canon.vtra). Apply once to a fresh tree.
F=${1:?usage: hooks.sh FRONTEND_DIR}
T=$(mktemp "${TMPDIR:-/tmp}/hooks.XXXXXX") || exit 99
trap "rm -f $T" EXIT
# units/declare.vtra
awk '
/^\$fn:"cv_declare"/ {indecl=1}
indecl && /^    cv_c\[0\] <- 0;/ {print; print "    cv_struct_scan();"; indecl=0; next}
/^        e <- cv_ty_parse\(cv_c\[0\]\);$/ && !p1 {skip=1; p1=1; print "        np <- cv_decl_param(fi, np); $if (np == 99) { $ret false; }"; next}
skip { if ($0 ~ /^        cv_adv\(\); cv_adv\(\);$/) {skip=0}; next }
/^        t <- cv_type_word\(cv_c\[0\]\);$/ && p1 && !p2 {getline l2; getline l3; getline l4; getline l5;
   print "        t <- cv_ty_front(cv_c[0]);"; print "        $if (t < 0 || !cv_fr_result(t as uint64)) { cv_fail(\"result type not in the converted subset\"); $ret false; }"; print "        ret <- t as uint64; cv_c[0] <- cv_tq[0];"; p2=1; next}
{print}' $F/units/declare.vtra > $F/units/d.tmp && mv $F/units/d.tmp $F/units/declare.vtra
# driver
awk '
/^\$buf\[uint64:1024\] cv_tperm;/ {skip=1}
skip { if ($0 ~ /^\$fn:"cv_convert"/) {skip=0} else next }
{ gsub(/cv_type_order\(\)/, "cv_to_order()"); gsub(/cv_put_types\(\)/, "cv_to_put()"); gsub(/cv_tmap\(/, "cv_to_map("); print }' $F/driver/convert.vtra > $F/driver/c.tmp && mv $F/driver/c.tmp $F/driver/convert.vtra
sed -i "s/\$else \$if (imp != 0 \&\& cv_body\[i\] == '%' \&\& i + 2/\$else \$if (cv_body[i] == '%' \&\& i + 2/" $F/driver/convert.vtra
# items
sed -i 's/^    cv_block_begin(cv_newsym(), np, base);$/&\n    cv_mem_prologue(fi);/' $F/items/function.vtra
# emit: pure operations of the memory family (dead value elimination)
sed -i 's/|| cv_op_is(p, "xor") || cv_op_is(p, "not")/|| cv_op_is(p, "gep") || cv_op_is(p, "ptrcast") || cv_op_is(p, "zext") || cv_op_is(p, "sext") || cv_op_is(p, "trunc")\n        || cv_op_is(p, "xor") || cv_op_is(p, "not")/' $F/emit/canon.vtra
cat > "$T" <<'AWKEOF'
/^        \$if \(imp != 0 && cv_body\[i\] == .@. && i \+ 2 < cv_c\[2\] && \(cv_body\[i \+ 1\] == .e. \|\| cv_body\[i \+ 1\] == .x.\)/ {
 print "        $if (cv_body[i] == 64 && i + 2 < cv_c[2] && cv_body[i + 1] == 103 && cv_body[i + 2] >= 48 && cv_body[i + 2] <= 57) {"
 print "            k <- i + 2; v <- 0;"
 print "            $while (k < cv_c[2] && cv_body[k] >= 48 && cv_body[k] <= 57) { v <- v * 10 + (cv_body[k] as uint64 - 48); k += 1; }"
 print "            cv_c[1] <- q; cv_put(\"@e\"); cv_putn(cv_to_gent(v)); q <- cv_c[1];"
 print "            i <- k;"
 print "        } $else"
}
/^    \$if \(cv_fn\[0\] == 0\) \{ cv_putc/ {print "    cv_to_put_ents();"}
{print}
AWKEOF
awk -f "$T" $F/driver/convert.vtra > $F/driver/c.tmp && mv $F/driver/c.tmp $F/driver/convert.vtra
