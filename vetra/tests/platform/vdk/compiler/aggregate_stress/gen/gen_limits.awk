# gen_limits.awk : programs at the documented limits and hostile inputs (very deep, very wide, very long). Variables: OUT, PRELUDE, CORRUPT.
# Case kinds written (one file per kind, NAME.vtra beside it): NAME.out expected program output; NAME.rej exact diagnostic; NAME.rejmsg a diagnostic
# whose tag and text are fixed and whose line is not (TAG TAB MESSAGE); NAME.tol the compiler may accept or reject (a well formed one line diagnostic),
# it must never crash, hang or leave an output file behind after a rejection. Limits come from level_one_c_grammar.md section 5.
function w(file, text) { printf "%s", text > file; close(file) }
function ostore(f, s) { if (CORRUPT != "" && !CDONE) { s = s "x"; CDONE = 1 } printf "%s", s > f }
function getline_all(f,   l) { PRE = ""; while ((getline l < f) > 0) PRE = PRE l "\n"; close(f) }
function rep(s, n,   r, i) { r = ""; for (i = 0; i < n; i++) r = r s; return r }
function okcase(name, src, out) { w(OUT "/" name ".vtra", PRE src); ostore(OUT "/" name ".out", out); close(OUT "/" name ".out") }
function rejcase(name, src, line, tag, msg) { w(OUT "/" name ".vtra", src); w(OUT "/" name ".rej", tag "\t-\t" line "\t" msg "\n") }
function msgcase(name, src, tag, msg) { w(OUT "/" name ".vtra", src); w(OUT "/" name ".rejmsg", tag "\t" msg "\n") }
function tolcase(name, src) { w(OUT "/" name ".vtra", src); w(OUT "/" name ".tol", "tolerant\n") }
function chain(n, pre,   s, i) { # structs C0 { int64 v; } C1 { C0 x; } ...
    s = "$struct:C0 { int64 v; }\n"
    for (i = 1; i < n; i++) s = s "$struct:C" i " { C" (i - 1) " x; }\n"
    return s
}
function rchain(n,   s, i) { s = ""; for (i = n - 1; i >= 1; i--) s = s "$struct:C" i " { C" (i - 1) " x; }\n"; return s "$struct:C0 { int64 v; }\n" }
function fieldchain(n,   s, i) { s = ""; for (i = 1; i < n; i++) s = s ".x"; return s }
function litchain(n,   s, i) { s = "C0 { v: 41 }"; for (i = 1; i < n; i++) s = "C" i " { x: " s " }"; return s }
BEGIN {
    getline_all(PRELUDE)
    # static initializers at the limit: 65536 stored words accepted, 65537 rejected at the name of the static
    okcase("static_words_at_the_limit_repeat", "$static: Arr[int64:65536] big <- [3; 65536];\n$fn:\"main\"() -> int64 {\n    big[65535] <- big[65535] + 1;\n    put_i64(big[0]); put_sp(); put_i64(big[65535]); put_nl();\n    $ret 0;\n}\n", "3 4\n")
    rejcase("static_words_over_the_limit_repeat", "$static: Arr[int64:65537] big <- [3; 65537];\n$fn:\"main\"() -> int64 { $ret 0; }\n", 1, "ERR_BOOT_001", "static initializer is too large")
    s = "$struct:Q { int64 a; int64 b; }\n$static: Arr[Q:32768] g <- [" ; for (i = 0; i < 32768; i++) s = s (i ? ", " : "") "Q { a: 1, b: " (i + 1) " }"; s = s "];\n"
    okcase("static_struct_words_at_the_limit", s "$fn:\"main\"() -> int64 {\n    put_i64(g[0].a); put_sp(); put_i64(g[32767].b); put_sp(); put_i64(g[100].b); put_nl();\n    $ret 0;\n}\n", "1 32768 101\n")
    s = "$struct:Q { int64 a; int64 b; }\n$static:\n    Arr[Q:32769]\n    g <- [" ; for (i = 0; i < 32769; i++) s = s (i ? ", " : "") "Q { a: 1, b: " (i + 1) " }"; s = s "];\n$fn:\"main\"() -> int64 { $ret 0; }\n"
    rejcase("static_struct_words_over_the_limit", s, 4, "ERR_BOOT_001", "static initializer is too large")
    # zero words are not stored: a large zero array is accepted and stays zero (an explicit zero fill counts nothing)
    okcase("static_zero_words_are_free", "$static: Arr[int64:100000] z <- [0; 100000];\n$static: Arr[int64:65536] one <- [1; 65536];\n$fn:\"main\"() -> int64 {\n    z[99999] <- z[99999] + 5;\n    put_i64(z[0]); put_sp(); put_i64(z[99999]); put_sp(); put_i64(one[7]); put_nl();\n    $ret 0;\n}\n", "0 5 1\n")
    okcase("static_struct_with_zero_tail", "$struct:Z { int64 a; Arr[int64:100000] z; int64 b; }\n$static: Z zz <- Z { a: 5, z: [0; 100000], b: 6 };\n$fn:\"main\"() -> int64 {\n    zz.z[99999] <- 9;\n    put_i64(zz.a); put_sp(); put_i64(zz.b); put_sp(); put_i64(zz.z[99999]); put_nl();\n    $ret 0;\n}\n", "5 6 9\n")
    # frame limits
    okcase("frame_struct_at_the_limit", "$struct:S { Arr[uint8:65536] d; }\n$fn:\"main\"() -> int64 {\n    $var: S s;\n    s.d[0] <- 9; s.d[65535] <- 8;\n    $var: S t <- s;\n    put_i64(t.d[0] as int64); put_sp(); put_i64(t.d[65535] as int64); put_nl();\n    $ret 0;\n}\n", "9 8\n")
    rejcase("frame_struct_over_the_limit", "$struct:S { Arr[uint8:65537] d; }\n$fn:\"main\"() -> int64 {\n    $var: S s;\n    $ret 0;\n}\n", 3, "ERR_BOOT_001", "a struct in a function frame is limited to 65536 bytes; declare a $static")
    rejcase("frame_array_over_the_limit", "$fn:\"main\"() -> int64 {\n    $var: Arr[uint8:65537] a;\n    $ret 0;\n}\n", 2, "ERR_BOOT_001", "an array in a function frame is limited to 65536 bytes; declare a $buf")
    msgcase("frame_literal_temporary_over_the_limit", "$struct:S { Arr[uint8:65537] d; }\n$fn:\"f\"(S s) -> int64 { $ret 0; }\n$fn:\"main\"() -> int64 {\n    $ret f(S { d: [1; 65537] });\n}\n", "ERR_BOOT_001", "a struct in a function frame is limited to 65536 bytes; declare a $static")
    msgcase("struct_size_over_the_object_limit", "$struct:Huge { Arr[uint8:4294967295] a; uint8 b; }\n$fn:\"main\"() -> int64 { $ret 0; }\n", "ERR_BOOT_001", "E1044 struct is larger than the maximum object size")
    # function pointer types and calls at 255
    s = "$fn:\"f\"("; for (i = 1; i <= 255; i++) s = s (i > 1 ? ", " : "") "int64 p" i; s = s ") -> int64 {\n    $ret p1 + p128 * 2 + p255 * 3;\n}\n$fn:\"main\"() -> int64 {\n    $var: $fn("; for (i = 1; i <= 255; i++) s = s (i > 1 ? ", " : "") "int64"; s = s ") -> int64 p <- &f;\n    put_i64(p("; for (i = 1; i <= 255; i++) s = s (i > 1 ? ", " : "") i; s = s ")); put_nl();\n    $ret 0;\n}\n"
    okcase("fnptr_type_with_all_parameters", s, (1 + 128 * 2 + 255 * 3) "\n")
    s = "$fn:\"main\"() -> int64 {\n    $var: $fn("; for (i = 1; i <= 256; i++) s = s (i > 1 ? ", " : "") "int64"; s = s ") -> int64 p;\n    $ret 0;\n}\n"
    msgcase("fnptr_type_with_too_many_parameters", s, "ERR_BOOT_001", "more than 255 parameters")
    s = "$fn:\"f\"(int64 a) -> int64 { $ret a; }\n$fn:\"main\"() -> int64 {\n    $ret f("; for (i = 1; i <= 256; i++) s = s (i > 1 ? ", " : "") i; s = s ");\n}\n"
    msgcase("call_with_too_many_arguments", s, "ERR_BOOT_001", "more than 255 call arguments")
    # nesting: depth well inside the limit works, far beyond it is the nesting diagnostic of tag 2
    n = 500
    okcase("nest_parentheses_inside", "$fn:\"main\"() -> int64 {\n    put_i64(" rep("(", n) "41" rep(")", n) " + 1); put_nl();\n    $ret 0;\n}\n", "42\n")
    msgcase("nest_parentheses_far_beyond", "$fn:\"main\"() -> int64 {\n    $ret " rep("(", 6000) "1" rep(")", 6000) ";\n}\n", "ERR_BOOT_002", "nesting too deep")
    okcase("nest_struct_by_value_inside", chain(400) "$fn:\"main\"() -> int64 {\n    $var: C399 s;\n    s" fieldchain(400) ".v <- 17;\n    $var: C399 t <- s;\n    put_i64(t" fieldchain(400) ".v); put_sp(); put_i64($sizeof(C399)); put_nl();\n    $ret 0;\n}\n", "17 8\n")
    okcase("nest_struct_forward_chain_any_depth", chain(5000) "$fn:\"main\"() -> int64 {\n    put_i64($sizeof(C4999)); put_nl();\n    $ret 0;\n}\n", "8\n")
    okcase("nest_struct_reverse_declaration_inside", rchain(300) "$fn:\"main\"() -> int64 {\n    $var: C299 s;\n    s" fieldchain(300) ".v <- 5;\n    put_i64(s" fieldchain(300) ".v); put_sp(); put_i64($sizeof(C299)); put_nl();\n    $ret 0;\n}\n", "5 8\n")
    msgcase("nest_struct_reverse_declaration_far_beyond", rchain(5000) "$fn:\"main\"() -> int64 { $ret 0; }\n", "ERR_BOOT_002", "nesting too deep")
    okcase("nest_literal_inside", chain(150) "$fn:\"main\"() -> int64 {\n    $var: C149 s <- " litchain(150) ";\n    put_i64(s" fieldchain(150) ".v); put_nl();\n    $ret 0;\n}\n", "41\n")
    tolcase("nest_literal_far_beyond", chain(60) "$fn:\"main\"() -> int64 {\n    $var: C59 s <- " rep("C59 { x: ", 3000) "1" rep(" }", 3000) ";\n    $ret 0;\n}\n")
    tolcase("nest_array_literal_far_beyond", "$fn:\"main\"() -> int64 {\n    $var: Arr[int64:1] a <- " rep("[", 4000) "1" rep("]", 4000) ";\n    $ret 0;\n}\n")
    tolcase("nest_array_type_far_beyond", "$fn:\"main\"() -> int64 {\n    $var: " rep("Arr[", 3000) "int64:1" rep(":1]", 3000) " a;\n    $ret 0;\n}\n")
    tolcase("nest_fnptr_type_far_beyond", "$fn:\"main\"() -> int64 {\n    $var: " rep("$fn(", 3000) "int64" rep(") -> int64", 3000) " p;\n    $ret 0;\n}\n")
    tolcase("nest_call_arguments_far_beyond", "$fn:\"f\"(int64 a) -> int64 { $ret a; }\n$fn:\"main\"() -> int64 {\n    $ret " rep("f(", 4000) "1" rep(")", 4000) ";\n}\n")
    tolcase("nest_blocks_far_beyond", "$fn:\"main\"() -> int64 {\n" rep("$if (1 == 1) {\n", 3000) "$ret 1;\n" rep("}\n", 3000) "$ret 0;\n}\n")
    # wide: many fields, many variants, many parameters, very long literals
    s = "$struct:Wide {\n"; for (i = 0; i < 8000; i++) s = s "    int64 f" i ";\n"; s = s "}\n"
    okcase("wide_struct_of_many_fields", s "$fn:\"main\"() -> int64 {\n    $var: Wide w;\n    w.f0 <- 1; w.f7999 <- 2;\n    $var: Wide v <- w;\n    put_i64(v.f0 + v.f7999); put_sp(); put_i64($sizeof(Wide)); put_nl();\n    $ret 0;\n}\n", "3 64000\n")
    s = "$struct:Wide {\n"; for (i = 0; i < 40000; i++) s = s "    int64 f" i ";\n"; s = s "}\n$fn:\"main\"() -> int64 { $ret 0; }\n"
    tolcase("wide_struct_beyond_the_symbol_table", s)
    s = "$enum: Many {\n"; for (i = 0; i < 40000; i++) s = s "    V" i ",\n"; s = s "}\n$fn:\"main\"() -> int64 { $ret 0; }\n"
    tolcase("wide_enum_beyond_the_symbol_table", s)
    s = "$enum: Many : uint16 {\n"; for (i = 0; i < 20000; i++) s = s "    V" i ",\n"; s = s "}\n$fn:\"main\"() -> int64 {\n    put_i64(Many::V19999 as int64); put_nl();\n    $ret 0;\n}\n"
    tolcase("wide_enum_many_variants", s)
    s = "$fn:\"f\"("; for (i = 1; i <= 5000; i++) s = s (i > 1 ? ", " : "") "int64 p" i; s = s ") -> int64 { $ret 0; }\n$fn:\"main\"() -> int64 { $ret 0; }\n"
    rejcase("wide_parameters_five_thousand", s, 1, "ERR_BOOT_001", "more than 255 parameters")
    s = "$fn:\"main\"() -> int64 {\n    $var: Arr[int64:20000] a <- ["; for (i = 0; i < 20000; i++) s = s (i ? "," : "") i; s = s "];\n    $ret 0;\n}\n"
    tolcase("wide_array_literal_over_the_frame_limit", s)
    s = "$fn:\"main\"() -> int64 {\n    $var: Arr[int64:8192] a <- ["; for (i = 0; i < 8192; i++) s = s (i ? "," : "") i; s = s "];\n    put_i64(a[8191]); put_sp(); put_i64(a[4000]); put_nl();\n    $ret 0;\n}\n"
    okcase("wide_array_literal_at_the_frame_limit", s, "8191 4000\n")
    s = "$fn:\"main\"() -> int64 {\n    $var: int64 t <- 0;\n"; for (i = 0; i < 6000; i++) s = s "    $var: Arr[int64:1] a" i " <- [" i "];\n"; s = s "    $ret 0;\n}\n"
    tolcase("wide_many_array_locals", s)
    tolcase("long_identifier_sixty_one", "$struct:" rep("a", 61) " { int64 x; }\n$fn:\"main\"() -> int64 { $ret 0; }\n")
    rejcase("long_identifier_in_a_variant", "$enum: E { " rep("v", 61) " }\n$fn:\"main\"() -> int64 { $ret 0; }\n", 1, "ERR_BOOT_001", "identifier longer than 60 bytes")
    # garbage and truncation specials
    w(OUT "/garbage_nul_in_a_struct.vtra", "$struct:S { int64 a; \000 }\n$fn:\"main\"() -> int64 { $ret 0; }\n")
    w(OUT "/garbage_nul_in_a_struct.tol", "tolerant\n")
    w(OUT "/garbage_high_bytes_in_a_literal.vtra", "$struct:S { int64 a; }\n$fn:\"main\"() -> int64 { $var: S s <- S { a: \377\376 }; $ret 0; }\n")
    w(OUT "/garbage_high_bytes_in_a_literal.tol", "tolerant\n")
}
