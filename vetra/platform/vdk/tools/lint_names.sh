#!/bin/sh
# lint_names.sh : naming rules over the whole vetra tree and Vetra-0 style rules over the bootstrap compiler part files (POSIX sh + awk).
#
# Usage: sh lint_names.sh [--root DIR] [--parts DIR] [--allow FILE] [--names-only | --style-only] [--deny-warnings]
#   --root   tree to check                                   (default: the vetra directory that contains this tools directory)
#   --parts  directory of part files for the style rules     (default: <root>/platform/vdk/compiler/parts)
#   --allow  exceptions file                                 (default: lint_names.allow next to this script)
# Output: one line per violation, sorted, "<path>[:<line>]: [<rule>] <message>"; exit 0 when clean, 1 on violations, 2 on usage errors.
#
# Naming rules (every path and the text of every file outside <root>/tests; binary files are skipped):
#   name-prefix  a file or folder name starts with a digit (ordinal prefixes such as 01_ or 2-)
#   name-word    a name token (split at every non-alphanumeric) is a banned ordinal or milestone word: the words listed in WORDS
#                below, stage/phase/plan/part followed by digits, s<digits>, l<digits>[letter]
#   text-word    a line contains one of the banned words (whole word, any case; stage followed by a digit counts too)
#   text-dmp     a line refers to the private notes folder (a path starting with a dot and the letters dmp)
#   error-registry  a violation of platform/vre/registry/tools/error_registry_check.sh (printed with its code: SAMENAME, BANDOVERLAP, MISSING, UNPARSED, OUTBAND, LOCALCODE, VERIFY, TABLE)
#   vpi-ambiguous, vpi-reserved, vpi-module-missing, vpi-module-duplicate, vpi-header  directory-package errors of the facade file vpi.vtra (rules and ids in
#                vpi_rules.awk; the message carries the symbolic ERR_PKG_VPI_* id). vpi-orphan, vpi-legacy, vpi-no-export, vpi-outside-root are warnings (WARN_PKG_VPI_*):
#                printed on stderr, they do not change the exit status unless --deny-warnings is given.
# Spec-mandated digits (x86_64, uint8, ERR_BOOT_002) are fine: only the patterns above are rejected.
#
# Style rules (every .vtra under <parts>, nested folders included, from decls.awk, the style table of the bootstrap compiler design):
#   style-params    a function has more than 6 parameters
#   style-length    a declared identifier is longer than 60 characters
#   style-dunder    a declared identifier starts and ends with a double underscore
#   style-global    a function, struct or buffer name has no underscore (module prefix missing)
#   style-local     a parameter or local contains an underscore or an uppercase letter (one lowercase word)
#   style-fnlines   a function is longer than 120 lines
#
# Exceptions file (documented format): lines "RULE PATH [# reason]"; RULE is a rule name above or its group (name, text, style, or *);
# PATH is a path relative to --root, or a prefix ending in "/". Blank lines and lines starting with '#' are ignored.

HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../.." && pwd)
PARTS=
ALLOW=$HERE/lint_names.allow
DO_NAMES=1
DO_STYLE=1
DENY=0

usage() { echo "usage: lint_names.sh [--root DIR] [--parts DIR] [--allow FILE] [--names-only|--style-only] [--deny-warnings]" >&2; exit 2; }
while [ "$#" -gt 0 ]; do
    case $1 in
        --root) [ "$#" -ge 2 ] || usage; ROOT=$(cd "$2" 2>/dev/null && pwd) || { echo "lint_names: no such directory: $2" >&2; exit 2; }; shift ;;
        --parts) [ "$#" -ge 2 ] || usage; PARTS=$2; shift ;;
        --allow) [ "$#" -ge 2 ] || usage; ALLOW=$2; shift ;;
        --names-only) DO_STYLE=0 ;;
        --style-only) DO_NAMES=0 ;;
        --deny-warnings) DENY=1 ;;
        *) usage ;;
    esac
    shift
done
[ -n "$PARTS" ] || PARTS=$ROOT/platform/vdk/compiler/parts
[ -f "$ALLOW" ] || ALLOW=/dev/null

TMP=$(mktemp -d "${TMPDIR:-/tmp}/lint.XXXXXX") || exit 99
trap 'rm -rf "$TMP"' EXIT
trap 'exit 130' INT TERM
V=$TMP/violations
: > "$V"

if [ "$DO_NAMES" -eq 1 ]; then
    ( cd "$ROOT" && find . -path ./.git -prune -o -mindepth 1 -print | sed 's|^\./||' | LC_ALL=C sort ) > "$TMP/paths"
    # ---- names of every path component
    awk '
        function banned(tok) {
            return (tok == "phase" || tok == "plan" || tok == "plans" || tok == "phases" || tok ~ /^(stage|phase|plan|part)[0-9]+$/ || tok ~ /^s[0-9]+$/ || tok ~ /^l[0-9]+[a-z]?$/)
        }
        {
            n = split($0, c, "/")
            for (i = 1; i <= n; i++) {
                if (c[i] ~ /^[0-9]/) printf "name-prefix\t%s\t0\tname component \"%s\" starts with a digit\n", $0, c[i]
                m = split(tolower(c[i]), t, /[^a-z0-9]+/)
                for (j = 1; j <= m; j++) if (banned(t[j])) printf "name-word\t%s\t0\tname component \"%s\" contains the banned word \"%s\"\n", $0, c[i], t[j]
            }
        }' "$TMP/paths" >> "$V"
    # ---- text of files outside tests/
    ( cd "$ROOT" && find . -path ./.git -prune -o -path ./tests -prune -o -type f -print | sed 's|^\./||' | LC_ALL=C sort ) > "$TMP/files"
    while read -r f; do
        ( cd "$ROOT" && grep -nIiE '(^|[^a-z0-9])(phase|plan)([^a-z0-9]|$)|(^|[^a-z0-9])stage[ _-]?[0-9]|\.dmp/' -- "$f" 2>/dev/null ) |
        awk -v f="$f" '{
            ln = $0; sub(/:.*/, "", ln); txt = substr($0, length(ln) + 2); l = tolower(txt)
            if (l ~ /\.dmp\//) printf "text-dmp\t%s\t%s\treference to the private notes folder\n", f, ln
            if (l ~ /(^|[^a-z0-9])(phase|plan)([^a-z0-9]|$)|(^|[^a-z0-9])stage[ _-]?[0-9]/) printf "text-word\t%s\t%s\tbanned ordinal or milestone word\n", f, ln
        }' >> "$V"
    done < "$TMP/files"
    # ---- directory packages (vpi.vtra): layout rules of vpi_rules.awk; warnings go to stderr unless --deny-warnings
    ( cd "$ROOT" && find . -path ./.git -prune -o -type f -print | sed 's|^\./||' | LC_ALL=C sort ) > "$TMP/allfiles"
    awk -f "$HERE/vpi_rules.awk" -v root="$ROOT" -v files="$TMP/allfiles" /dev/null | awk -F'\t' -v deny="$DENY" -v we="$TMP/warnings" '
        function rule(id) {
            if (id ~ /AMBIGUOUS/) return "vpi-ambiguous"; if (id ~ /RESERVED/) return "vpi-reserved"; if (id ~ /MODULE_MISSING/) return "vpi-module-missing"
            if (id ~ /MODULE_DUPLICATE/) return "vpi-module-duplicate"; if (id ~ /HEADER/) return "vpi-header"; if (id ~ /ORPHAN/) return "vpi-orphan"
            if (id ~ /LEGACY/) return "vpi-legacy"; if (id ~ /NO_EXPORT/) return "vpi-no-export"; return "vpi-outside-root"
        }
        { line = sprintf("%s\t%s\t%s\t[%s] %s", rule($2), $3, $4, $2, $5)
          if ($1 == "ERR" || deny == 1) print line; else print line >> we }' >> "$V"
fi

if [ "$DO_STYLE" -eq 1 ] && [ -d "$PARTS" ]; then
    rel=$PARTS
    case $PARTS in "$ROOT"/*) rel=${PARTS#"$ROOT"/} ;; esac
    find "$PARTS" -name '*.vtra' ! -name vpi.vtra | LC_ALL=C sort > "$TMP/partfiles"
    while read -r p; do
        [ -f "$p" ] || continue
        lab=$rel${p#"$PARTS"}
        awk -f "$HERE/decls.awk" -v label="$lab" "$p" | awk -F'\t' '
            {
                kind = $1; name = $2; lab = $3; ln = $4; extra = $5
                if (kind == "fn" && extra + 0 > 6) printf "style-params\t%s\t%s\tfunction \"%s\" has %d parameters (max 6)\n", lab, ln, name, extra
                if (kind == "fnlen" && extra + 0 > 120) printf "style-fnlines\t%s\t%s\tfunction \"%s\" is %d lines long (max 120)\n", lab, ln, name, extra
                if (kind != "fnlen") {
                    if (length(name) > 60) printf "style-length\t%s\t%s\tidentifier \"%s\" has %d characters (max 60)\n", lab, ln, name, length(name)
                    if (name ~ /^__.*__$/) printf "style-dunder\t%s\t%s\tidentifier \"%s\" is a dunder\n", lab, ln, name
                }
                if ((kind == "fn" || kind == "struct" || kind == "buf") && name !~ /_/) printf "style-global\t%s\t%s\t%s \"%s\" has no module prefix (prefix_name)\n", lab, ln, kind, name
                if ((kind == "param" || kind == "local") && (name ~ /_/ || name ~ /[A-Z]/)) printf "style-local\t%s\t%s\t%s \"%s\" must be one lowercase word without underscore\n", lab, ln, kind, name
            }' >> "$V"
    done < "$TMP/partfiles"
fi

# ---- error registry: the check of platform/vre/registry/tools (skipped when the tree has no err.vrg)
ERC=$ROOT/platform/vre/registry/tools/error_registry_check.sh
if [ "$DO_NAMES" -eq 1 ] && [ -f "$ERC" ] && [ -f "$ROOT/platform/vre/registry/err.vrg" ]; then
    sh "$ERC" -r "$ROOT" 2>/dev/null | sed '$d' | awk '{ c = $1; sub(/^[^ ]+ /, ""); printf "error-registry\tplatform/vre/registry/err.vrg\t0\t%s %s\n", c, $0 }' >> "$V"
fi

# ---- exceptions, sort, print
awk -F'\t' -v allow="$ALLOW" '
    BEGIN {
        while ((getline l < allow) > 0) {
            sub(/#.*/, "", l); n = split(l, w, /[ \t]+/)
            k = 0; r = ""; p = ""
            for (i = 1; i <= n; i++) if (w[i] != "") { k++; if (k == 1) r = w[i]; else if (k == 2) p = w[i] }
            if (k >= 2) { na++; arule[na] = r; apath[na] = p }
        }
    }
    function allowed(rule, path,   i, g, pp) {
        g = rule; sub(/-.*/, "", g)
        for (i = 1; i <= na; i++) {
            if (arule[i] != "*" && arule[i] != rule && arule[i] != g) continue
            pp = apath[i]
            if (pp == path) return 1
            if (substr(pp, length(pp), 1) == "/" && substr(path, 1, length(pp)) == pp) return 1
        }
        return 0
    }
    { if (!allowed($1, $2)) printf "%s%s: [%s] %s\n", $2, ($3 + 0 > 0 ? ":" $3 : ""), $1, $4 }
' "$V" | LC_ALL=C sort -u > "$TMP/report"
[ -s "$TMP/warnings" ] && awk -F"\t" '{ printf "warning: %s%s: [%s] %s\n", $2, ($3 + 0 > 0 ? ":" $3 : ""), $1, $4 }' "$TMP/warnings" | LC_ALL=C sort -u >&2
cat "$TMP/report"
if [ -s "$TMP/report" ]; then
    echo "lint_names: $(wc -l < "$TMP/report" | tr -d ' ') violation(s)" >&2
    exit 1
fi
exit 0
