#!/bin/sh
# corpus.sh PARSER_BINARY VETRA_DIR DOCS_DIR [RESIDUE_LIST [CLASS_REPORT [DUMP_DIR]]] : syntax-only conformance run.
# Counted: every .vtra file under VETRA_DIR, every vetra or vtra code block of DOCS_DIR/**/*.md (fence in column one), and the negative cases of negative/.
# A failing tree file is classified only by an explicit marker, never by its name:
#   negative   a sibling .err, .rej, .exp, a sibling .rc that is nonzero, a sibling .expect with an err or ERR_BOOT line, a first line "# EXPECT-REJECT [reason]",
#              or a row "path|reject|reason" in marks.table (path relative to VETRA_DIR; used where an expectation file pins line numbers)
#   fragment   a sibling .tok (the file is the input of a token level test and is not a complete unit), a first line "# EXPECT-FRAGMENT [reason]",
#              or a row "path|fragment|reason" in marks.table
#   residue    anything else that fails: a real gap or an unmarked file; it fails the run
# A doc block fence "vetra" or "vtra" must be accepted; "fragment" (statements, parsed inside a function body), "eol" (end-of-line terminator mode of section 9.3 of the constants and operators conventions) and "eol fragment" parse in that mode; "invalid" (a deliberately invalid example) must be rejected.
# A block marked "invalid" that the parser accepts is a failure too (the mark would be a lie). CLASS_REPORT receives one line per non-accepted item:
#   class|path or doc:line|reason|message ; DUMP_DIR (when given) receives every rejected doc block as a file plus index.tsv (doc, line, class, message).
# A doc block marked eol or eol fragment needs the driver PARSER_BINARY_eol; when it is missing those blocks are reported as not-run-doc-block and fail the run (before this check they were counted as 43 rejected doc blocks: 30 eol and 13 eol fragment blocks).
PF=$1; VETRA=$2; DOCS=$3; RES=${4:-/dev/null}; REP=${5:-/dev/null}; DUMP=${6:-}
HERE=$(cd "$(dirname "$0")" && pwd)
T=$(mktemp -d "${TMPDIR:-/tmp}/fecorp.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
export LC_ALL=C
find "$VETRA" -name '*.vtra' -type f | sort > "$T/files"
xargs -P 8 -I{} sh -c 'r=$("$0" < "{}" 2>&1 | head -1); printf "%s|%s\n" "{}" "$r"' "$PF" < "$T/files" > "$T/res0"
awk -F'|' 'NF >= 2' "$T/res0" > "$T/res"
total=$(wc -l < "$T/res"); ok=$(awk -F'|' '$2 ~ /^ok/' "$T/res" | wc -l)
: > "$RES"; : > "$REP"; neg=0; frag=0; resid=0; badmark=0
for f in $(awk -F'|' '$2 !~ /^ok/ {print $1}' "$T/res"); do
    st=${f%.vtra}; cls=""; why=""
    [ -f "$st.tok" ] && { cls=fragment; why="token level test input (.tok)"; }
    [ -f "$st.err" ] && { cls=negative; why="sibling .err"; }
    [ -f "$st.exp" ] && { cls=negative; why="sibling .exp"; }
    [ -f "$st.rej" ] && { cls=negative; why="sibling .rej"; }
    [ -f "$st.rc" ] && [ "$(cat "$st.rc")" != 0 ] && { cls=negative; why="sibling .rc nonzero"; }
    [ -f "$st.expect" ] && awk '/^err|ERR_BOOT/ {f=1} END {exit !f}' "$st.expect" && { cls=negative; why="sibling .expect error"; }
    [ -f "$(dirname "$f")/diag.tbl" ] && grep -q "^$(basename "$st") " "$(dirname "$f")/diag.tbl" && { cls=negative; why="row of diag.tbl"; }
    first=$(head -n 1 "$f" 2>/dev/null)
    case $first in
        "# EXPECT-REJECT"*) cls=negative; why="first line marker: ${first#\# EXPECT-REJECT}";;
        "# EXPECT-FRAGMENT"*) cls=fragment; why="first line marker: ${first#\# EXPECT-FRAGMENT}";;
    esac
    if [ -z "$cls" ] && [ -f "$HERE/marks.table" ]; then
        rel=${f#"$VETRA"/}
        m=$(awk -F'|' -v p="$rel" '$1 == p {print $2 "|" $3; exit}' "$HERE/marks.table")
        case $m in reject\|*) cls=negative; why="marks.table: ${m#*|}";; fragment\|*) cls=fragment; why="marks.table: ${m#*|}";; esac
    fi
    msg=$(awk -F'|' -v p="$f" '$1 == p {sub(/^[^|]*\|/, ""); print; exit}' "$T/res")
    case $cls in
        negative) neg=$((neg+1));;
        fragment) frag=$((frag+1));;
        *) cls=residue; why="unmarked failure"; resid=$((resid+1)); echo "$f" >> "$RES";;
    esac
    printf '%s|%s|%s|%s\n' "$cls" "$f" "$why" "$msg" >> "$REP"
done
# a file marked as a negative that parses is reported (level gated expectations of the compiler ladders are expected to parse in the full language)
for f in $(awk -F'|' '$2 ~ /^ok/ {print $1}' "$T/res"); do
    first=$(head -n 1 "$f" 2>/dev/null)
    case $first in "# EXPECT-REJECT"*) badmark=$((badmark+1)); printf 'accepted-marked-negative|%s|first line marker but parsed|\n' "$f" >> "$REP";; esac
done
echo "tree files $total: accepted $ok, marked fragment $frag, marked intentional negative $neg, residue $resid"
# documentation code blocks
mkdir -p "$T/doc"
find "$DOCS" -path "$DOCS/.vetra" -prune -o -name '*.md' -print | sort | xargs awk -v D="$T/doc" '
    FNR == 1 { inb = 0 }
    { if (!inb && $0 ~ /^```(vetra|vtra)([ \t]+(fragment|eol|invalid|eol fragment|eol[ \t]+fragment))?[ \t]*$/) {
          info = $0; sub(/^```(vetra|vtra)[ \t]*/, "", info); sub(/[ \t]+$/, "", info); gsub(/[ \t]+/, " ", info); if (info == "") info = "code"
          inb = 1; n++; ln = FNR; out = sprintf("%s/b%05d.vtra", D, n); printf "" > out
          print out "|" FILENAME "|" (FNR + 1) "|" info >> (D "/index"); next }
      if (inb && $0 ~ /^```/) { inb = 0; close(out); next }
      if (inb) print > out }' > /dev/null
PFE=${PF}_eol
: > "$T/dres"; : > "$T/jobs_plain"; : > "$T/jobs_eol"
while IFS="|" read -r blk doc line info; do
    case $info in
        fragment|"eol fragment") { printf "%s" "\$fn:\"fragment_wrapper\"() { "; cat "$blk"; printf "\n}\n"; } > "$blk.w"; src=$blk.w;;
        *) src=$blk;;
    esac
    case $info in eol*) echo "$blk|$src" >> "$T/jobs_eol";; *) echo "$blk|$src" >> "$T/jobs_plain";; esac
done < "$T/doc/index"
runjobs() { [ -s "$2" ] && tr "|" " " < "$2" | xargs -P 8 -L1 sh -c 'r=$("$0" < "$2" 2>&1 | head -1); printf "%s|%s\n" "$1" "$r"' "$1" >> "$T/dres"; }
runjobs "$PF" "$T/jobs_plain"; [ -x "$PFE" ] && runjobs "$PFE" "$T/jobs_eol"
[ -n "$DUMP" ] && { rm -rf "$DUMP"; mkdir -p "$DUMP"; : > "$DUMP/index.tsv"; }
dacc=0; dfrag=0; dinv=0; drej=0; dlie=0; dnorun=0
while IFS='|' read -r blk doc line info; do
    r=$(awk -F'|' -v p="$blk" '$1 == p {sub(/^[^|]*\|/, ""); print; exit}' "$T/dres")
    case $r in ok*) acc=1;; *) acc=0;; esac
    case $info in
        code) if [ $acc -eq 1 ]; then dacc=$((dacc+1)); else drej=$((drej+1)); cls=rejected-doc-block
                printf '%s|%s:%s|%s|%s\n' "$cls" "${doc#"$DOCS"/}" "$line" "unmarked failure" "$r" >> "$REP"
                echo "doc ${doc#"$DOCS"/}:$line" >> "$RES"
                [ -n "$DUMP" ] && { b=$(basename "$blk"); cp "$blk" "$DUMP/$b"; printf '%s|%s|%s|%s\n' "$b" "${doc#"$DOCS"/}" "$line" "$r" >> "$DUMP/index.tsv"; }; fi;;
        fragment|eol|"eol fragment") if [ $acc -eq 1 ]; then dfrag=$((dfrag+1)); printf 'fragment-doc-block|%s:%s|fence marked %s, parses in that mode|\n' "${doc#"$DOCS"/}" "$line" "$info" >> "$REP"; else case $info in eol*) [ -x "$PFE" ] || { dnorun=$((dnorun+1)); printf 'not-run-doc-block|%s:%s|fence marked %s but the end of line driver %s is missing|\n' "${doc#"$DOCS"/}" "$line" "$info" "$PFE" >> "$REP"; continue; };; esac; drej=$((drej+1)); printf 'rejected-doc-block|%s:%s|fence marked %s but does not parse|%s\n' "${doc#"$DOCS"/}" "$line" "$info" "$r" >> "$REP"; fi;;
        invalid) if [ $acc -eq 1 ]; then dlie=$((dlie+1)); printf 'accepted-marked-invalid|%s:%s|fence marked invalid but parsed|\n' "${doc#"$DOCS"/}" "$line" >> "$REP"; else dinv=$((dinv+1)); printf 'invalid-doc-block|%s:%s|fence marked invalid|%s\n' "${doc#"$DOCS"/}" "$line" "$r" >> "$REP"; fi;;
        *) drej=$((drej+1)); printf 'bad-fence-info|%s:%s|unknown fence info %s|\n' "${doc#"$DOCS"/}" "$line" "$info" >> "$REP";;
    esac
done < "$T/doc/index"
dt=$((dacc+dfrag+dinv+drej+dlie+dnorun))
echo "doc blocks $dt: accepted $dacc, marked fragment $dfrag, marked invalid $dinv, rejected $drej, marked-invalid-but-accepted $dlie, not run (no end of line driver) $dnorun"
# negative cases: every file has a .expect (message) and optionally .at (line); the first diagnostic must match
np=0; nf=0
for f in "$HERE"/negative/*.vtra; do
    got=$("$PF" < "$f" 2>&1 | head -1 | sed 's/ at .*$//'); want=$(cat "${f%.vtra}.expect")
    if [ "$got" = "$want" ]; then np=$((np+1)); else nf=$((nf+1)); echo "FAIL negative $(basename "$f"): got '$got' want '$want'"; fi
done
echo "negative cases: pass $np fail $nf"
echo "summary: accepted $((ok+dacc)), marked fragment $((frag+dfrag)), marked intentional negative $((neg+dinv)), residue $((resid+drej+dlie+badmark+dnorun))"
[ $nf -eq 0 ] && [ $((resid+drej+dlie+badmark+dnorun)) -eq 0 ]
