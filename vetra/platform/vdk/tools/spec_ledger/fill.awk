# fill.awk : completes the module, status, test and notes columns of ledger rows (POSIX awk).
# Usage: awk -v rules=status.table -v index=EVIDENCEINDEX -v waves=section_waves.table -f fill.awk ROWS
# Rule file lines (tab separated, # comments): mode regex module status test notes ; mode is sec (section), id, text (title and requirement) or kt (kind SPACE section).
# The first matching rule wins. A row without a rule that names an evidence token (see evidence_index.sh) is `subset` with the file as module and a note; any other row is not_started.
BEGIN {
    FS = OFS = "\t"; nr = 0
    while ((getline l < rules) > 0) {
        if (l ~ /^#/ || l ~ /^[ ]*$/) continue
        n = split(l, f, "\t"); nr++; rmode[nr] = f[1]; rre[nr] = f[2]; rmod[nr] = f[3]; rst[nr] = f[4]; rtest[nr] = f[5]; rnote[nr] = f[6]
    }
    close(rules)
    while ((getline l < idx) > 0) { split(l, f, "\t"); if (!(f[1] in evid)) evid[f[1]] = f[2] }
    close(idx)
}
function isstatus(s) { return s == "built" || s == "subset" || s == "stub" || s == "blocked" || s == "not_started" || s == "out_of_scope" }
{
    text = $4 " " $6; hit = 0
    for (i = 1; i <= nr; i++) {
        m = rmode[i]
        if (m == "sec") subj = $3; else if (m == "id") subj = $1; else if (m == "kt") subj = $5 " " $3; else subj = text
        if (subj ~ rre[i]) { $7 = rmod[i]; $8 = rst[i]; $9 = rtest[i]; $10 = rnote[i]; hit = 1; break }
    }
    if (!hit && ($5 == "api" || $5 == "error" || $5 == "diagnostic" || $5 == "type" || $5 == "test_obligation")) {
        s = text; tok = ""
        while (match(s, /(ERR_VMEM_[A-Z_]+|ERR_BORROW_[A-Z_]+|vmem_[a-z_]+|E(0382|0401|0502|2104|83[0-9][0-9]))/)) {
            t = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH)
            if (t in evid) { tok = t; break }
        }
        if (tok != "") { fp = evid[tok]; sub(/\.[a-z]+$/, "", fp); $7 = fp; $8 = "subset"; $9 = ""; $10 = "name seen in code: " tok }
        else { $7 = ""; $8 = "not_started"; $9 = ""; $10 = "" }
    }
    else if (!hit) { $7 = ""; $8 = "not_started"; $9 = ""; $10 = "" }
    if (!isstatus($8)) $8 = "not_started"
    print
}
