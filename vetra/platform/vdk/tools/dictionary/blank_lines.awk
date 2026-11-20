# blank_lines.awk : -v lines="3 9 14" blanks those source lines (the line count stays, so diagnostics keep their numbers); -v hdr=N never blanks the header
BEGIN { n = split(lines, a, " "); for (i = 1; i <= n; i++) b[a[i]] = 1 }
{ if ((FNR in b) && FNR > hdr) print ""; else print }
