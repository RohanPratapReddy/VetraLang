# missing_lists.awk : writes the match.missing cases of the category match_exhaustiveness (language level 2, feature exhaustiveness). Every case is a
# rejected program NAME.vtra with its expected line NAME.rej. The expected message is computed here from the declaration alone (spec/level_two_diagnostics.md
# section 3): the fixed text of the table row, one space, the missing cases separated by ", " (variant names in declaration order, "false" before "true",
# "_" for an integer), the whole message cut at 300 bytes with the "..." marker of the diagnostics part (a message of exactly 300 bytes is not cut); the line
# is the one of the closing brace of the match. Variables: OUT (directory).
function row() { return "the match does not cover every case and has no _ arm; missing:" }
function finish(name, nlines, list,   msg) {
    msg = row() " " list
    if (length(msg) > 300) msg = substr(msg, 1, 300) "..."
    printf "ERR_BOOT_001\t-\t%d\t%s\n", nlines, msg > (OUT "/" name ".rej"); close(OUT "/" name ".rej")
}
# the variant declaration of the shape (0 unit, 1 tuple, 2 named) and its pattern
function vdecl(nm, sh) { return sh == 0 ? nm : (sh == 1 ? nm "(int64)" : nm " { int32 f; }") }
function vpat(nm, sh) { return sh == 0 ? "E::" nm : (sh == 1 ? "E::" nm "(_)" : "E::" nm " { f: _ }") }
# enum_case(name, n, names, shapes, cover): the enum of n variants V[1..n] with shape SH[i]; COV[i] = 1 when an arm names the variant; arms in declaration
# order, or in reverse order when rev is 1
function enum_case(name, n, rev,   i, decl, arms, na, lines, list, k, first) {
    decl = ""; na = 0; list = ""
    for (i = 1; i <= n; i++) decl = decl (i > 1 ? ", " : "") vdecl(V[i], SH[i])
    printf "$enum: E { %s }\n$fn:\"f\"(E e) -> int64 {\n    $match: e {\n", decl > (OUT "/" name ".vtra")
    for (k = 1; k <= n; k++) {
        i = rev ? n + 1 - k : k
        if (COV[i]) { na++; printf "%s        %s => { $ret %d; }", (na > 1 ? ",\n" : ""), vpat(V[i], SH[i]), na > (OUT "/" name ".vtra") }
    }
    printf "\n    }\n    $ret 0;\n}\n$fn:\"main\"() -> int64 { $ret 0; }\n" > (OUT "/" name ".vtra")
    close(OUT "/" name ".vtra")
    for (i = 1; i <= n; i++) if (!COV[i]) list = list (list == "" ? "" : ", ") V[i]
    # lines: 1 enum, 2 fn, 3 match, arms 4 .. 3 + na, the closing brace 4 + na
    finish(name, 4 + na, list)
}
function setup(n, shapemode,   i) {
    for (i = 1; i <= n; i++) { V[i] = "V" i; SH[i] = shapemode == 3 ? i % 3 : shapemode; COV[i] = 0 }
}
BEGIN {
    # every proper non-empty subset of 2 to 5 variants, shapes rotating, arms in declaration order (odd masks reversed)
    for (n = 2; n <= 5; n++)
        for (m = 1; m < 2 ^ n - 1; m++) {
            setup(n, 3); bits = ""
            for (i = 1; i <= n; i++) { COV[i] = int(m / 2 ^ (i - 1)) % 2; bits = bits COV[i] }
            enum_case("generated_missing_" n "_variants_cover_" bits, n, m % 2)
        }
    # 6 variants: one covered, and all but one covered, every position; named names that are not V<i>
    for (p = 1; p <= 6; p++) {
        setup(6, 3); COV[p] = 1; enum_case("generated_missing_six_variants_only_" p "_covered", 6, 0)
        setup(6, 3); for (i = 1; i <= 6; i++) COV[i] = (i != p); enum_case("generated_missing_six_variants_all_but_" p "_covered", 6, 0)
    }
    # unit only, tuple only, named only enums of 4 variants with the first covered
    for (sh = 0; sh <= 2; sh++) { setup(4, sh); COV[1] = 1; enum_case("generated_missing_four_variants_of_shape_" sh, 4, 0) }
    # long lists: one variant covered, the message is cut at 300 bytes (the shortest list that is cut has about 40 variants)
    nl = split("20 38 39 40 41 60 100 255", L, " ")
    for (c = 1; c <= nl; c++) {
        n = L[c]; for (i = 1; i <= n; i++) { V[i] = "Variant" i; SH[i] = i % 3; COV[i] = (i == 1) }
        enum_case("generated_missing_long_list_of_" n "_variants", n, 0)
    }
    # the cut at exactly 300 and 301 bytes: variant names of tuned length (a name is a run of letters)
    for (target = 299; target <= 302; target++) {
        len = length(row()) + 1; n = 1; V[1] = "First"; SH[1] = 0; COV[1] = 1
        while (1) {
            n++
            rest = target - len - (n > 2 ? 2 : 0)
            nm = (rest > 14) ? "Name" n "xxxxxxxxxx" : "Q"
            if (rest <= 14) { nm = "Q"; for (i = length(nm); i < rest; i++) nm = nm "q" }
            V[n] = nm; SH[n] = 0; COV[n] = 0
            len = len + length(nm) + (n > 2 ? 2 : 0)
            if (rest <= 14) break
        }
        enum_case("generated_missing_message_of_" target "_bytes", n, 0)
    }
    # a fieldless enum (level 1c) and a scrutinee of type &E
    for (m = 1; m <= 6; m++) {
        n = 3; bits = ""
        for (i = 1; i <= n; i++) { V[i] = "K" i; COV[i] = int(m / 2 ^ (i - 1)) % 2; bits = bits COV[i] }
        if (m == 7) continue
        name = "generated_missing_fieldless_enum_cover_" bits
        printf "$enum: E { K1, K2, K3 }\n$fn:\"f\"(E e) -> int64 {\n    $match: e {\n" > (OUT "/" name ".vtra")
        na = 0; list = ""
        for (i = 1; i <= n; i++) if (COV[i]) { na++; printf "%s        E::K%d => { $ret %d; }", (na > 1 ? ",\n" : ""), i, na > (OUT "/" name ".vtra") }
        printf "\n    }\n    $ret 0;\n}\n$fn:\"main\"() -> int64 { $ret 0; }\n" > (OUT "/" name ".vtra")
        close(OUT "/" name ".vtra")
        for (i = 1; i <= n; i++) if (!COV[i]) list = list (list == "" ? "" : ", ") "K" i
        finish(name, 4 + na, list)
    }
    # bool and integers
    name = "generated_missing_bool_only_true"
    printf "$fn:\"f\"(bool b) -> int64 {\n    $match: b {\n        true => { $ret 1; }\n    }\n    $ret 0;\n}\n$fn:\"main\"() -> int64 { $ret 0; }\n" > (OUT "/" name ".vtra"); close(OUT "/" name ".vtra")
    finish(name, 4, "false")
    name = "generated_missing_bool_only_false"
    printf "$fn:\"f\"(bool b) -> int64 {\n    $match: b {\n        false => { $ret 1; }\n    }\n    $ret 0;\n}\n$fn:\"main\"() -> int64 { $ret 0; }\n" > (OUT "/" name ".vtra"); close(OUT "/" name ".vtra")
    finish(name, 4, "true")
    nt = split("int8 int16 int32 int64 uint8 uint16 uint32 uint64", IT, " ")
    for (t = 1; t <= nt; t++) for (a = 1; a <= 3; a++) {
        name = "generated_missing_" IT[t] "_scrutinee_with_" a "_literal_arms"
        printf "$fn:\"f\"(%s n) -> int64 {\n    $match: n {\n", IT[t] > (OUT "/" name ".vtra")
        for (i = 1; i <= a; i++) printf "%s        %d => { $ret %d; }", (i > 1 ? ",\n" : ""), i, i > (OUT "/" name ".vtra")
        printf "\n    }\n    $ret 0;\n}\n$fn:\"main\"() -> int64 { $ret 0; }\n" > (OUT "/" name ".vtra"); close(OUT "/" name ".vtra")
        finish(name, 3 + a, "_")
    }
    # a scrutinee of type &E
    setup(3, 3); COV[2] = 1
    for (i = 1; i <= 3; i++) V[i] = "R" i
    name = "generated_missing_through_a_reference_scrutinee"
    printf "$enum: E { R1, R2(int64), R3 { int32 f; } }\n$fn:\"f\"(&E e) -> int64 {\n    $match: e {\n        E::R2(_) => { $ret 1; }\n    }\n    $ret 0;\n}\n$fn:\"main\"() -> int64 { $ret 0; }\n" > (OUT "/" name ".vtra"); close(OUT "/" name ".vtra")
    finish(name, 5, "R1, R3")
}
