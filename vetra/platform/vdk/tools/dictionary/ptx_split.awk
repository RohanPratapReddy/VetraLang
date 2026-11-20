# ptx_split.awk : module rows of a PTX target (module|target|variant|text|||) -> one row per function (fn|target|variant|text|hex of the text|rel|regs).
# -v status=FILE receives `fn|variant|ok||` lines (PTX is text, there is no assembler to round trip; the text is the machine code level of the target).
function unesc(s) { gsub(/\\n/, "\n", s); gsub(/\\\\/, "\\", s); return s }
function esc(s) { gsub(/\\/, "\\\\", s); gsub(/\n/, "\\n", s); return s }
function hexof(s,   i, o, c) { o = ""; for (i = 1; i <= length(s); i++) { c = substr(s, i, 1); o = o sprintf("%02x", ord[c]) } return o }
BEGIN { FS = "|"; for (i = 0; i < 256; i++) ord[sprintf("%c", i)] = i }
{ txt = unesc($4); n = split(txt, L, "\n"); cur = ""; body = ""
  for (i = 1; i <= n; i++) { line = L[i]
    if (cur == "" && line ~ /^\.(visible )?\.?(func|entry)/) { j = i; hd = line; while (hd !~ /\(/ && j < n) { j++; hd = hd " " L[j] } if (match(hd, /(c[0-9]+_[A-Za-z0-9_]+|k_[A-Za-z0-9_]+)[ ]*\(/)) { cur = substr(hd, RSTART, RLENGTH); sub(/[ ]*\($/, "", cur); body = line } else cur = "" ; if (cur != "") continue }
    if (cur != "") { body = body "\n" line; if (line ~ /^}/) { printf "%s|%s|%s|%s|%s||\n", cur, $2, $3, esc(body), hexof(body); print cur "|" $3 "|ok||" > status; cur = ""; body = "" } } } }
