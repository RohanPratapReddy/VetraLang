# doc_sections.awk : headings (level 1 to 3, outside code fences) of markdown documents to section ids, kinds and gates.
# Usage: awk -f doc_common.awk -f doc_sections.awk FILE...        (paths are given relative to the documents root so output is stable)
# Output, one tab-separated line per heading in file order:
#   id  level  line  kind  gates  tags  title
#     id     <doc stem>#<number path or slug>, see doc_common.awk
#     kind   the first tag that matches the heading text, in the order of the table below, or "normative"
#     gates  every gate of every matching tag, comma separated, or "-"
#     tags   every matching tag, comma separated, or "normative"
# Tag table (heading keyword, case-insensitive substring; "E####" means the letter E and four digits):
#   informative  table of contents, architectur, migration, cross-link, comparison, motivation, rationale     (no gate)
#   export       $export                                              G4a
#   stmac        $stmac, state machine, lifecycle                     G7
#   async        hyper-async, async, $routine, $pl, pipeline          G8
#   vmem         $vmem, __pipeline__, $tc, tier                       G9
#   simd         simd, einsum, diagconv, gpu, tensor                  G10
#   wide         int128, bigint, fhe, bignum                          G11
#   errors       error, E####                                         (no gate)
#   example      example, worked, usage                               (no gate)
# The match is a plain substring test, as specified, so "$pl" also matches "$plugin" and "tier" matches "frontier".
function has(l, list,   n, a, i) {
    n = split(list, a, "|")
    for (i = 1; i <= n; i++) if (index(l, a[i]) > 0) return 1
    return 0
}
function tag_one(name, gate, hit) {
    if (!hit) return
    tags = (tags == "") ? name : tags "," name
    if (gate != "-" && index("," gates ",", "," gate ",") == 0) gates = (gates == "") ? gate : gates "," gate
}
FNR == 1 { dc_reset() }
{
    dc_line($0)
    if (dc_kind != "head") next
    l = tolower(dc_text)
    tags = ""; gates = ""
    tag_one("informative", "-", has(l, "table of contents|architectur|migration|cross-link|comparison|motivation|rationale"))
    tag_one("export", "G4a", has(l, "$export"))
    tag_one("stmac", "G7", has(l, "$stmac|state machine|lifecycle"))
    tag_one("async", "G8", has(l, "hyper-async|async|$routine|$pl|pipeline"))
    tag_one("vmem", "G9", has(l, "$vmem|__pipeline__|$tc|tier"))
    tag_one("simd", "G10", has(l, "simd|einsum|diagconv|gpu|tensor"))
    tag_one("wide", "G11", has(l, "int128|bigint|fhe|bignum"))
    tag_one("errors", "-", has(l, "error") || l ~ /e[0-9][0-9][0-9][0-9]/)
    tag_one("example", "-", has(l, "example|worked|usage"))
    if (tags == "") tags = "normative"
    kind = tags; sub(/,.*/, "", kind)
    printf "%s\t%d\t%d\t%s\t%s\t%s\t%s\n", dc_id, dc_level, FNR, kind, (gates == "" ? "-" : gates), tags, dc_text
}
