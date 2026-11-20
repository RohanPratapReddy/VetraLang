#!/bin/sh
# extract_messages.sh : derive the table of every diagnostic of the primitive compiler.
#
# Inputs  (read only):  platform/vdk/seed/src/*.inc            fixed messages (FAIL, SYNTAX, NAMEERR) and the string
#                                                                 pieces of composed messages (anchors, see TEMPLATES below)
#                       tests/platform/vdk/seed/diag/diag.tbl            <case> <tag> <line>
#                       tests/platform/vdk/seed/diag/golden/<case>.msg   exact message text of every case
# Output: platform/vdk/compiler/spec/primitive_messages.table  (tab separated, sorted, deterministic)
#
# Usage:  sh extract_messages.sh [--check] [--out FILE] [--stdout]
#   (no option)  regenerate platform/vdk/compiler/spec/primitive_messages.table, then run the consistency check on it
#   --check      regenerate into a scratch file, require it to equal the committed table, run the consistency check
#   --out FILE   write to FILE instead of the default
#   --stdout     print the table, no consistency check
#   env PRIMITIVE=<release binary>   additionally require every fixed message string to occur in that binary
# Consistency check: every golden message is a row (same tag) or an instance of a template row; every row marked as
# covered by goldens occurs in them; rows without a golden are counted and listed with --verbose via VERBOSE=1.
# POSIX sh + awk + coreutils only.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
SRC=$VETRA/platform/vdk/seed/src
DIAG=$VETRA/tests/platform/vdk/seed/diag
DEFAULT_OUT=$VETRA/platform/vdk/compiler/spec/primitive_messages.table
MODE=write
OUT=$DEFAULT_OUT
while [ $# -gt 0 ]; do
    case $1 in
        --check) MODE=check ;;
        --stdout) MODE=stdout ;;
        --out) shift; OUT=$1 ;;
        *) echo "usage: extract_messages.sh [--check] [--out FILE] [--stdout]" >&2; exit 2 ;;
    esac
    shift
done
case ${TMPDIR:-} in "") TMPDIR=/tmp ;; esac
W=$(mktemp -d "$TMPDIR/extract-messages.XXXXXX") || exit 99
trap 'rm -rf "$W"' EXIT
trap 'exit 130' INT TERM
export LC_ALL=C

[ -d "$SRC" ] && [ -f "$DIAG/diag.tbl" ] && [ -d "$DIAG/golden" ] || { echo "extract_messages: inputs not found under $VETRA" >&2; exit 99; }

# ---- 1. fixed messages from the source: file<TAB>routine<TAB>tag<TAB>message --------------------------------------------
# routine = the last global (non-local) label before the use. Macro bodies and comment lines are skipped.
for f in "$SRC"/*.inc; do
    awk -v file="$(basename "$f" .inc)" '
        /^[ \t]*#/ { next }
        /^[ \t]*\.macro/ { inmac = 1; next }
        /^[ \t]*\.endm/ { inmac = 0; next }
        inmac { next }
        /^\.?[A-Za-z_][A-Za-z0-9_]*:/ { lab = $0; sub(/:.*/, "", lab); label = lab; next }
        {
            if (match($0, /^[ \t]*(FAIL[ \t]+ERR_BOOT_0[0-9][0-9],|SYNTAX|NAMEERR)[ \t]*"[^"]*"/)) {
                s = substr($0, RSTART, RLENGTH)
                tag = "ERR_BOOT_001"
                if (s ~ /FAIL/) { t = s; sub(/^[ \t]*FAIL[ \t]+/, "", t); sub(/,.*/, "", t); tag = t }
                m = s; sub(/^[^"]*"/, "", m); sub(/"$/, "", m)
                printf "%s\t%s\t%s\t%s\n", file, label, tag, m
            }
        }' "$f"
done > "$W/fixed.raw"

# ---- 2. templates: anchors must exist in the source -------------------------------------------------------------------
# format: key|tag|message template|file|anchor (a literal text that must occur in file.inc; its routine is the owner)
# format: key|tag|message template|file|anchor (literal text that must occur in file.inc)|data label whose use names the routine
cat > "$W/templates.def" <<'TPL'
diag_expected_token|ERR_BOOT_001|expected <spelling>|expressions|.asciz "expected "|.Lexpr_s_expected
diag_undefined_function|ERR_BOOT_004|function <name> is not defined|expressions|.asciz " is not defined"|.Lexpr_s_undefined
diag_undefined_function|ERR_BOOT_004|function <name> is not defined|emitter|.asciz " is not defined"|.Lfx_s_undef
diag_unsupported_type|ERR_BOOT_001|unsupported Language-1 type: <name>|declarations|.asciz "unsupported Language-1 type: "|.Ldecl_s_unsup_type
diag_open_source_failed|ERR_BOOT_006|cannot open source file: errno <n>|entry|.asciz "cannot open source file"|.Lstart_m_open
diag_read_source_failed|ERR_BOOT_006|cannot read source file: errno <n>|entry|.asciz "cannot read source file"|.Lstart_m_read
diag_create_output_failed|ERR_BOOT_006|cannot create output file: errno <n>|output|.asciz "cannot create output file"|.Lout_m_open
diag_create_output_failed|ERR_BOOT_006|cannot create output file: errno <n>|elf_writer|.asciz "cannot create output file"|.Lelf_m_open
diag_write_output_failed|ERR_BOOT_006|cannot write output file: errno <n>|output|.asciz "cannot write output file"|.Lout_m_write
diag_write_output_failed|ERR_BOOT_006|cannot write output file: errno <n>|elf_writer|.asciz "cannot write output file"|.Lelf_m_write
diag_chmod_output_failed|ERR_BOOT_006|cannot chmod output file: errno <n>|output|.asciz "cannot chmod output file"|.Lout_m_chmod
diag_close_output_failed|ERR_BOOT_006|cannot close output file: errno <n>|output|.asciz "cannot close output file"|.Lout_m_close
diag_map_arena_failed_host|ERR_BOOT_006|cannot map arena: errno <n>|arena|.asciz "cannot map arena"|.Larena_msg
diag_map_arena_failed_memory|ERR_BOOT_002|cannot map arena: errno <n>|arena|.asciz "cannot map arena"|.Larena_msg
diag_region_full_suffice|ERR_BOOT_002|<region> full; --arena-mb <k> would suffice|diagnostics|.asciz " would suffice"|.Lerr_suffice
diag_region_full_enlarges|ERR_BOOT_002|<region> full; --arena-mb <k> enlarges it|diagnostics|.asciz " enlarges it"|.Lerr_enlarges
diag_region_full_maximum|ERR_BOOT_002|<region> full; --arena-mb 64 is the maximum|diagnostics|.asciz "64 is the maximum"|.Lerr_max64
diag_symbol_table_full_maximum|ERR_BOOT_002|symbol table full (maximum 32768 live symbols)|diagnostics|.asciz " full (maximum 32768 live symbols)"|.Lerr_symmax
diag_source_too_large|ERR_BOOT_002|source is <n> bytes; --arena-mb 64 is the maximum and is not enough|diagnostics|.asciz " bytes; --arena-mb 64 is the maximum and is not enough"|.Lerr_notenough
TPL
: > "$W/templates.raw"
while IFS='|' read -r key tag msg file anchor dlabel; do
    inc=$SRC/$file.inc
    # the anchor must exist literally in the source (guards against drift of the composed strings)
    if ! grep -q -F -- "$anchor" "$inc"; then echo "extract_messages: template anchor not found in $file.inc: $anchor" >&2; exit 1; fi
    ln=$(grep -n -F -- "[rip + $dlabel]" "$inc" | head -1 | cut -d: -f1)
    if [ -z "$ln" ]; then echo "extract_messages: no use of $dlabel in $file.inc" >&2; exit 1; fi
    routine=$(awk -v n="$ln" 'NR<=n && /^\.?[A-Za-z_][A-Za-z0-9_]*:/ { l=$0; sub(/:.*/,"",l); r=l } END { print r }' "$inc")
    printf '%s\t%s\t%s\t%s\t%s\n' "$key" "$tag" "$msg" "$file" "$routine" >> "$W/templates.raw"
done < "$W/templates.def"

# ---- 3. goldens: tag<TAB>case<TAB>message ----------------------------------------------------------------------------
: > "$W/golden.raw"
while read -r name tag line; do
    [ -f "$DIAG/golden/$name.msg" ] || { echo "extract_messages: diag.tbl row without golden: $name" >&2; exit 1; }
    msg=$(head -n 1 "$DIAG/golden/$name.msg")
    printf '%s\t%s\t%s\n' "$tag" "$name" "$msg" >> "$W/golden.raw"
done < "$DIAG/diag.tbl"
for g in "$DIAG"/golden/*.msg; do
    n=$(basename "$g" .msg)
    grep -q "^$n " "$DIAG/diag.tbl" || { echo "extract_messages: golden without diag.tbl row: $n" >&2; exit 1; }
done

# ---- 4. build the table --------------------------------------------------------------------------------------------
awk -F'\t' -v W="$W" '
function slug(m,   s) {
    s = m
    gsub(/<-/, " arrow ", s); gsub(/==/, " equals_equals ", s); gsub(/\/\//, " floor_division ", s)
    gsub(/;/, " semicolon ", s); gsub(/:/, " colon ", s); gsub(/\(/, " lparen ", s); gsub(/\)/, " rparen ", s)
    gsub(/\[/, " lbracket ", s); gsub(/\]/, " rbracket ", s); gsub(/\{/, " lbrace ", s); gsub(/\}/, " rbrace ", s)
    gsub(/=/, " equals ", s); gsub(/\//, " slash ", s); gsub(/\$/, "", s); gsub(/</, " ", s); gsub(/>/, " ", s)
    s = tolower(s); gsub(/[^a-z0-9]+/, "_", s); sub(/^_+/, "", s); sub(/_+$/, "", s)
    if (length(s) > 60) { s = substr(s, 1, 60); sub(/_[^_]*$/, "", s) }
    return "diag_" s
}
function toregex(t,   r) {
    r = t
    gsub(/[][\\.^$*+?(){}|]/, "\\\\&", r)
    gsub(/<spelling>/, ".+", r); gsub(/<name>/, ".+", r); gsub(/<region>/, ".+", r); gsub(/<n>/, "[0-9]+", r); gsub(/<k>/, "[0-9]+", r)
    return "^" r "$"
}
function addsite(k, site) {
    if (!(k in sites)) sites[k] = site
    else if (index("," sites[k] ",", "," site ",") == 0) sites[k] = sites[k] "," site
}
BEGIN {
    while ((getline line < (W "/fixed.raw")) > 0) {
        split(line, a, "\t"); k = a[3] SUBSEP a[4]
        if (!(k in kind)) { kind[k] = "fixed"; tg[k] = a[3]; mg[k] = a[4]; order[++n] = k }
        addsite(k, a[1] ":" a[2])
    }
    while ((getline line < (W "/templates.raw")) > 0) {
        split(line, a, "\t"); k = a[2] SUBSEP a[3] SUBSEP a[1]
        if (!(k in kind)) { kind[k] = "template"; tg[k] = a[2]; mg[k] = a[3]; keyname[k] = a[1]; order[++n] = k; ntpl++; tk[ntpl] = k; rx[k] = toregex(a[3]) }
        addsite(k, a[4] ":" a[5])
    }
    while ((getline line < (W "/golden.raw")) > 0) {
        split(line, a, "\t"); tag = a[1]; msg = a[3]
        fk = tag SUBSEP msg
        if ((fk in kind) && kind[fk] == "fixed") { gold[fk]++; continue }
        hit = 0
        for (i = 1; i <= ntpl; i++) { t = tk[i]; if (tg[t] == tag && msg ~ rx[t]) { hit = t; break } }
        if (!hit) { printf "extract_messages: golden message has no source origin: %s %s (%s)\n", tag, msg, a[2] > "/dev/stderr"; bad = 1; continue }
        if (!(fk in kind)) { kind[fk] = "instance"; tg[fk] = tag; mg[fk] = msg; order[++n] = fk; sites[fk] = sites[hit]; parent[fk] = hit }
        gold[fk]++; gold[hit]++
    }
    for (i = 1; i <= n; i++) {
        k = order[i]
        key = (kind[k] == "template") ? keyname[k] : slug(mg[k])
        if (kind[k] == "instance") key = slug(mg[k])
        printf "%s\t%s\t%s\t%s\t%s\t%d\n", kind[k], tg[k], key, mg[k], sites[k], gold[k] + 0
    }
    if (bad) exit 1
}' /dev/null | sort -t "$(printf '\t')" -k2,2 -k1,1 -k4,4 > "$W/rows" || exit 1

# key uniqueness (a key names exactly one (tag, message))
dups=$(awk -F'\t' '{ c[$3]++ } END { for (k in c) if (c[k] > 1) print k }' "$W/rows" | sort)
if [ -n "$dups" ]; then
    echo "extract_messages: symbolic keys not unique: $dups" >&2
    exit 1
fi
{
cat <<'HDR'
# primitive_messages.table : every diagnostic of the primitive compiler (generated by platform/vdk/tools/extract_messages.sh; do not edit)
#
# One row per distinct (tag, message), tab separated, sorted by tag, kind, message:
#   kind     fixed     a constant string of the compiler source (FAIL, SYNTAX or NAMEERR use)
#            template  a message the compiler composes at run time; <spelling> a token spelling (; ( { identifier ...),
#                      <name> an identifier, <n> a decimal number, <k> a number of mebibytes, <region> a region name
#                      (source buffer, symbol table, code buffer, patch table, data buffer, region)
#            instance  a concrete message produced from a template and present in the diagnostics goldens
#   tag      ERR_BOOT_001 grammar, lexical, name, arity, redefinition, Language-1-only and dunder errors;
#            ERR_BOOT_002 capacity and nesting limits; ERR_BOOT_004 unresolved function, rel32 overflow; ERR_BOOT_006 host I/O
#   key      stable symbolic key (diag_<words>); a bootstrap compiler names its message constants after it
#   message  exact text between the tag and the " (file:line)" suffix of the diagnostic line
#   routine  source file (without .inc) and routine that raise it, ',' separated
#   goldens  number of cases of tests/platform/vdk/seed/diag whose golden message is this row (templates: all instances)
# Not in the table: the usage text (exit status 2), the runtime trap text of generated programs, the debug-only selftest lines.
# Waivers of the differential harness (capacity messages differ in text) are listed in tests/platform/vdk/compiler/differential/waivers.list.
#
HDR
cat "$W/rows"
} > "$W/table"

# ---- 5. consistency check (reads the table and the goldens again, independently of the generator above) ------------------
check() {
    tbl=$1
    awk -F'\t' -v dir="$DIAG" -v verbose="${VERBOSE:-}" '
    function toregex(t,   r) {
        r = t; gsub(/[][\\.^$*+?(){}|]/, "\\\\&", r)
        gsub(/<spelling>/, ".+", r); gsub(/<name>/, ".+", r); gsub(/<region>/, ".+", r); gsub(/<n>/, "[0-9]+", r); gsub(/<k>/, "[0-9]+", r)
        return "^" r "$"
    }
    FNR == NR && /^#/ { next }
    FNR == NR {
        rows++; kind[rows] = $1; tag[rows] = $2; msg[rows] = $4; gc[rows] = $6
        if ($1 != "template") exact[$2 SUBSEP $4] = rows
        next
    }
    { # golden.raw: tag case message
        total++
        k = $1 SUBSEP $3
        if (k in exact) { seen[exact[k]]++; next }
        for (r = 1; r <= rows; r++) if (kind[r] == "template" && tag[r] == $1 && $3 ~ toregex(msg[r])) { tseen[r]++; found = 1; break }
        if (!found) { printf "FAIL golden message missing from the table: %s %s (case %s)\n", $1, $3, $2; bad++ }
        found = 0
    }
    END {
        uncovered = 0
        for (r = 1; r <= rows; r++) {
            if (kind[r] == "instance" && !(r in seen)) { printf "FAIL instance row without golden: %s %s\n", tag[r], msg[r]; bad++ }
            if (kind[r] == "fixed" && gc[r] > 0 && !(r in seen)) { printf "FAIL row marked covered but absent from goldens: %s %s\n", tag[r], msg[r]; bad++ }
            if (kind[r] == "fixed" && gc[r] == 0 && (r in seen)) { printf "FAIL row marked uncovered but present in goldens: %s %s\n", tag[r], msg[r]; bad++ }
            if (kind[r] == "fixed" && gc[r] == 0) { uncovered++; if (verbose) printf "NOTE no golden for: %s %s\n", tag[r], msg[r] }
            if (kind[r] == "fixed" && (r in seen) && seen[r] != gc[r]) { printf "FAIL golden count differs: %s %s\n", tag[r], msg[r]; bad++ }
        }
        printf "messages: %d golden cases checked, %d table rows, %d fixed rows without a golden\n", total, rows, uncovered
        exit bad ? 1 : 0
    }' "$tbl" "$W/golden.raw"
}

# optional: every fixed message occurs in the release binary
binary_check() {
    [ -n "${PRIMITIVE:-}" ] && [ -x "$PRIMITIVE" ] || return 0
    miss=0
    while IFS="$(printf '\t')" read -r kind tag key msg rest; do
        case $kind in fixed) ;; *) continue ;; esac
        grep -a -F -q -- "$msg" "$PRIMITIVE" || { echo "FAIL message not in binary: $tag $msg"; miss=1; }
    done < "$W/rows"
    return $miss
}

case $MODE in
    stdout) cat "$W/table"; exit 0 ;;
    check)
        check "$W/table" || exit 1
        [ -f "$OUT" ] && { check "$OUT" >/dev/null || { echo "FAIL committed table fails the consistency check: $OUT"; exit 1; }; }
        binary_check || exit 1
        if [ -f "$OUT" ] && cmp -s "$W/table" "$OUT"; then echo "messages table up to date: $(grep -vc '^#' "$OUT") rows"; exit 0; fi
        echo "FAIL $OUT is missing or differs from the regenerated table"; exit 1 ;;
    write)
        check "$W/table" || exit 1
        binary_check || exit 1
        mkdir -p "$(dirname "$OUT")" && cp "$W/table" "$OUT" || exit 99
        echo "wrote $OUT: $(grep -vc '^#' "$OUT") rows"; exit 0 ;;
esac
