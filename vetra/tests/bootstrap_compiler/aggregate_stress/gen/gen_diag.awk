# gen_diag.awk : every diagnostic that exists at language level 1c (and the lower-level messages that an aggregate construct can raise), triggered by a
# template at a random depth into the file (blank lines and comments in front) and again inside an imported unit in a subdirectory (the file column).
# Variables: OUT, COUNT (padding rounds per template), SEED0. Oracle: the line of the line carrying the marker `>>` of the template (hand placed on
# the token that the line rule of level_one_c_diagnostics.md names), plus the padding; tag and message text are copied from the same document.
# Each case writes NAME.vtra and NAME.rej (TAG TAB FILE TAB LINE TAB MESSAGE); the unit variant writes NAME.case/main.vtra with lib/unit.vtra.
function add(key, tag, msg, src) { NK++; K[NK] = key; TG[NK] = tag; MS[NK] = msg; SR[NK] = src }
function emit(idx, round,   lines, n, i, pad, p, out, line, l, seg, unit) {
    pad = rnd(30); out = ""; p = 0
    for (i = 0; i < pad; i++) { c = rnd(3); out = out (c == 0 ? "" : c == 1 ? "# padding\n" : "/? block\n   comment ?/\n"); }
    # count lines of the padding
    n = gsub(/\n/, "\n", out)
    split(SR[idx], lines, "\n")
    for (i = 1; i in lines; i++) {
        l = lines[i]
        if (substr(l, 1, 2) == ">>") { l = substr(l, 3); target = n + 1 }
        out = out l "\n"; n++
    }
    return out SUBSEP target
}
function w(file, text) { printf "%s", text > file; close(file) }
BEGIN {
    srnd(SEED0)
    S1 = "$struct:P { int64 x; int64 y; }\n"
    add("struct_empty", 1, "a struct needs at least one field", "$fn:\"main\"() -> int64 { $ret 0; }\n>>$struct:Empty { }\n")
    add("struct_recursive", 1, "a struct cannot contain itself by value; use a typed pointer", "$struct:A {\n    int64 x;\n>>    A inner;\n}\n$fn:\"main\"() -> int64 { $ret 0; }\n")
    add("struct_recursive_mutual", 1, "a struct cannot contain itself by value; use a typed pointer", "$struct:A {\n    int64 x;\n    B inner;\n}\n$struct:B {\n>>    A back;\n}\n$fn:\"main\"() -> int64 { $ret 0; }\n")
    add("struct_size", 1, "E1044 struct is larger than the maximum object size", ">>$struct:Huge { Arr[uint8:4294967295] a; uint8 b; }\n$fn:\"main\"() -> int64 { $ret 0; }\n")
    add("struct_frame", 1, "a struct in a function frame is limited to 65536 bytes; declare a $static", "$struct:S { Arr[uint8:65537] d; }\n$fn:\"main\"() -> int64 {\n    $var: S\n>>    s;\n    $ret 0;\n}\n")
    add("struct_operand_binary", 1, "a struct cannot be an operand of this operator", S1 "$fn:\"main\"() -> int64 {\n    $var: P a;\n    $ret a\n>>        + 1;\n}\n")
    add("struct_operand_compare", 1, "a struct cannot be an operand of this operator", S1 "$fn:\"main\"() -> int64 {\n    $var: P a;\n    $var: P b;\n    $if (a\n>>        == b) { $ret 1; }\n    $ret 0;\n}\n")
    add("literal_field_missing", 1, "struct literal does not set every field", S1 "$fn:\"main\"() -> int64 {\n    $var: P p <- P { x: 1,\n>>    };\n    $ret 0;\n}\n")
    add("literal_field_duplicate", 1, "struct literal sets a field twice", S1 "$fn:\"main\"() -> int64 {\n    $var: P p <- P { x: 1,\n>>        x: 2, y: 3 };\n    $ret 0;\n}\n")
    add("literal_array_length", 1, "array literal length does not match the array type", "$fn:\"main\"() -> int64 {\n    $var: Arr[int64:3] a <-\n>>        [1, 2];\n    $ret 0;\n}\n")
    add("literal_array_context", 1, "an array literal needs a declared array type", "$fn:\"main\"() -> int64 {\n    $var: x <-\n>>        [1, 2];\n    $ret 0;\n}\n")
    add("literal_repeat_element", 1, "a repeated array literal needs a scalar element", S1 "$fn:\"main\"() -> int64 {\n    $var: P p;\n    $var: Arr[P:2] a <-\n>>        [p; 2];\n    $ret 0;\n}\n")
    add("literal_repeat_count", 1, "repeat count must be a constant of at least 1", "$fn:\"main\"() -> int64 {\n    $var: int64 n <- 2;\n    $var: Arr[int64:2] a <- [0;\n>>        n];\n    $ret 0;\n}\n")
    add("literal_repeat_zero", 1, "repeat count must be a constant of at least 1", "$fn:\"main\"() -> int64 {\n    $var: Arr[int64:2] a <- [0;\n>>        0];\n    $ret 0;\n}\n")
    add("static_initializer_call", 1, "a static initializer must be a constant", "$fn:\"f\"() -> int64 { $ret 1; }\n$static: int64 x <-\n>>    f();\n$fn:\"main\"() -> int64 { $ret 0; }\n")
    add("static_initializer_variable", 1, "a static initializer must be a constant", "$static: int64 y <- 4;\n$static: int64 x <-\n>>    y;\n$fn:\"main\"() -> int64 { $ret 0; }\n")
    add("static_initializer_element", 1, "a static initializer must be a constant", "$static: int64 y <- 4;\n$static: Arr[int64:2] x <- [1,\n>>    y];\n$fn:\"main\"() -> int64 { $ret 0; }\n")
    add("static_initializer_size", 1, "static initializer is too large", "$static:\n    Arr[int64:65537]\n>>    big <- [1; 65537];\n$fn:\"main\"() -> int64 { $ret 0; }\n")
    add("call_value", 1, "called value is not a function pointer", "$fn:\"main\"() -> int64 {\n    $var: int64 x <- 3;\n    $ret x\n>>        (3);\n}\n")
    add("main_result", 1, "main cannot return a struct or array", S1 "$fn:\"main\"() -> \n>>    P {\n    $ret P { x: 1, y: 2 };\n}\n")
    add("enum_empty", 1, "an enum needs at least one variant", "$fn:\"main\"() -> int64 { $ret 0; }\n>>$enum: E { }\n")
    add("enum_variant_duplicate", 1, "duplicate enum variant", "$enum: E { A,\n>>    A }\n$fn:\"main\"() -> int64 { $ret 0; }\n")
    add("enum_value_duplicate", 1, "enum variants must have distinct values", "$enum: E { A = 1,\n>>    B = 1 }\n$fn:\"main\"() -> int64 { $ret 0; }\n")
    add("enum_value_range", 1, "enum value does not fit the underlying type", "$enum: E : uint8 { A =\n>>    256 }\n$fn:\"main\"() -> int64 { $ret 0; }\n")
    add("enum_value_range_negative", 1, "enum value does not fit the underlying type", "$enum: E : int8 { A <-\n>>    -129 }\n$fn:\"main\"() -> int64 { $ret 0; }\n")
    add("enum_underlying", 1, "enum underlying type must be an integer type", "$enum: E :\n>>    bool { A }\n$fn:\"main\"() -> int64 { $ret 0; }\n")
    add("enum_variant_unknown", 1, "unknown enum variant", "$enum: E { A }\n$fn:\"main\"() -> int64 {\n    $var: E e <- E::\n>>        Z;\n    $ret 0;\n}\n")
    add("enum_operator", 1, "an enum value takes only == and !=; cast it with as to use another operator", "$enum: E { A, B }\n$fn:\"main\"() -> int64 {\n    $var: E e <- E::A;\n    $if (e\n>>        < E::B) { $ret 1; }\n    $ret 0;\n}\n")
    add("enum_operator_integer", 1, "an enum value takes only == and !=; cast it with as to use another operator", "$enum: E { A, B }\n$fn:\"main\"() -> int64 {\n    $var: E e <- E::A;\n    $if (e\n>>        == 1) { $ret 1; }\n    $ret 0;\n}\n")
    add("enum_name_value", 1, "an enum name is not a value", "$enum: E { A }\n$fn:\"main\"() -> int64 {\n    $ret\n>>        E;\n}\n")
    add("switch_enum_label", 1, "case label is not a variant of the switched enum", "$enum: E { A, B }\n$enum: F { A, B }\n$fn:\"main\"() -> int64 {\n    $var: E e <- E::A;\n    $switch (e) {\n>>        $case F::A: { $ret 1; }\n        else: { $ret 2; }\n    }\n    $ret 0;\n}\n")
    add("switch_enum_label_integer", 1, "case label is not a variant of the switched enum", "$enum: E { A, B }\n$fn:\"main\"() -> int64 {\n    $var: E e <- E::A;\n    $switch (e) {\n>>        $case 1: { $ret 1; }\n        else: { $ret 2; }\n    }\n    $ret 0;\n}\n")
    add("switch_enum_missing", 1, "the switch does not cover every variant and has no else", "$enum: E { A, B }\n$fn:\"main\"() -> int64 {\n    $var: E e <- E::A;\n    $switch (e) {\n        $case E::A: { $ret 1; }\n>>    }\n    $ret 0;\n}\n")
    # declarations that are the last of their unit: the file column must still name the unit
    add("last_enum_empty", 1, "an enum needs at least one variant", "$fn:\"main\"() -> int64 { $ret 0; }\n>>$enum: E { }\n")
    add("last_enum_duplicate_variant", 1, "duplicate enum variant", "$fn:\"main\"() -> int64 { $ret 0; }\n$enum: E { A,\n>>    A }\n")
    add("last_enum_duplicate_value", 1, "enum variants must have distinct values", "$fn:\"main\"() -> int64 { $ret 0; }\n$enum: E { A = 1,\n>>    B = 1 }\n")
    add("last_enum_range", 1, "enum value does not fit the underlying type", "$fn:\"main\"() -> int64 { $ret 0; }\n$enum: E : uint8 { A =\n>>    256 }\n")
    add("last_enum_underlying", 1, "enum underlying type must be an integer type", "$fn:\"main\"() -> int64 { $ret 0; }\n$enum: E :\n>>    bool { A }\n")
    add("last_static_initializer", 1, "a static initializer must be a constant", "$fn:\"main\"() -> int64 { $ret 0; }\n$static: int64 y <- 1;\n$static: int64 x <-\n>>    y;\n")
    add("last_static_size", 1, "static initializer is too large", "$fn:\"main\"() -> int64 { $ret 0; }\n$static:\n    Arr[int64:65537]\n>>    big <- [1; 65537];\n")
    add("last_struct_recursive", 1, "a struct cannot contain itself by value; use a typed pointer", "$fn:\"main\"() -> int64 { $ret 0; }\n$struct:A {\n>>    A inner;\n}\n")
    # lower-level messages that aggregate constructs reach
    add("type_mismatch_struct_zero", 1, "E1000 type mismatch", S1 "$fn:\"main\"() -> int64 {\n    $var: P p <-\n>>        0;\n    $ret 0;\n}\n")
    add("type_mismatch_other_struct", 1, "E1000 type mismatch", S1 "$struct:Q { int64 x; int64 y; }\n$fn:\"main\"() -> int64 {\n    $var: P p;\n    $var: Q q;\n    p <-\n>>        q;\n    $ret 0;\n}\n")
    add("type_mismatch_enum_integer", 1, "E1000 type mismatch", "$enum: E { A }\n$fn:\"main\"() -> int64 {\n    $var: E e <- E::A;\n    e <-\n>>        1;\n    $ret 0;\n}\n")
    add("unknown_struct_field", 1, "unknown struct field", S1 "$fn:\"main\"() -> int64 {\n    $var: P p;\n    $ret p.\n>>        z;\n}\n")
    add("unknown_name", 1, "unknown name", "$fn:\"main\"() -> int64 {\n    $ret\n>>        nothere;\n}\n")
    add("wrong_arguments", 1, "wrong number of arguments in call", S1 "$fn:\"f\"(P p) -> int64 { $ret p.x; }\n$fn:\"main\"() -> int64 {\n    $var: P p;\n    $ret f(p,\n>>        p);\n}\n")
    add("struct_name_value", 1, "a struct name is not a value", S1 "$fn:\"main\"() -> int64 {\n    $var: int64 x <-\n>>        P;\n    $ret 0;\n}\n")
    add("function_name_value", 1, "a function name is not a value (call it with arguments)", "$fn:\"f\"() -> int64 { $ret 1; }\n$fn:\"main\"() -> int64 {\n    $var: int64 x <-\n>>        f;\n    $ret 0;\n}\n")
    add("invalid_cast_enum", 1, "invalid cast", "$enum: E { A }\n$fn:\"main\"() -> int64 {\n    $var: int64 x <- 0;\n    $var: E e <- x\n>>        as E;\n    $ret 0;\n}\n")
    # print the number of templates and generate
    for (idx = 1; idx <= NK; idx++) {
        for (r = 0; r < COUNT; r++) {
            res = emit(idx, r); split(res, pr, SUBSEP)
            base = OUT "/diag_" K[idx] "_" r
            w(base ".vtra", pr[1])
            w(base ".rej", "ERR_BOOT_00" TG[idx] "\t-\t" pr[2] "\t" MS[idx] "\n")
            ub = OUT "/diag_unit_" K[idx] "_" r ".case"
            system("mkdir -p " ub "/lib")
            w(ub "/main.vtra", "$import: ./lib/unit;\n")
            w(ub "/lib/unit.vtra", pr[1])
            w(ub "/main.rej", "ERR_BOOT_00" TG[idx] "\tlib/unit.vtra\t" pr[2] "\t" MS[idx] "\n")
        }
    }
}
