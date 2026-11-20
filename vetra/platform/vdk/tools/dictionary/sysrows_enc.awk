# sysrows_enc.awk : cand file (fnid|index|check|hexcsv|asm) then llvm-mc -show-encoding output -> rows fnid|target|sysins|asm|hex|relocs|clobbers|source
function esc(s) { gsub(/\\/, "\\\\", s); gsub(/\|/, "\\p", s); return s }
FNR == NR { id[FNR] = $1; src[FNR] = $2; chk[FNR] = $3; hx[FNR] = $4; next }
/^L[0-9]+:/ { flush(); cur = substr($0, 2, index($0, ":") - 2) + 0; next }
cur == 0 { next }
/encoding: \[/ { e = $0; sub(/^.*encoding: \[/, "", e); sub(/\].*$/, "", e); chk2 = e; gsub(/0x[0-9a-fA-F][0-9a-fA-F]/, "", chk2); gsub(/,/, "", chk2); if (chk2 != "") badsample = 1; ilen = length(e); gsub(/0x|,/, "", e); hex = hex tolower(e); t = $0; sub(/[ \t]+(#|\/\/|@|;|!)[ ]*encoding:.*/, "", t); sub(/^[ \t]+/, "", t); gsub(/[ \t]+/, " ", t); asm = asm (asm == "" ? "" : "\\n") esc(t); next }
/fixup [A-Za-z] - offset: / { f = $0; sub(/^.*fixup [A-Za-z] - offset: /, "", f); off = f; sub(/,.*/, "", off); sy = f; sub(/^[^,]*, value: /, "", sy); sub(/, kind:.*/, "", sy); k = f; sub(/^.*kind: /, "", k); fx = fx (fx == "" ? "" : ",") ((length(hex) - ilen) / 2 + off) ":" k ":" sy; next }
function flush(   h, c, same) { if (asm ~ /^\.set( |\\t)*(pop|push)/) badsample = 1  # an expansion wrapper line of the assembler, not the instruction
  if (cur > 0 && hex != "" && !badsample) { h = hx[cur]; gsub(/ /, "", h)
    same = (h == hex) ? "+bytes-equal" : (h == "n/a" || h == "" ? "+no-table-bytes" : "+bytes-differ")
    printf "%s|%s|sysins|%s|%s|%s||sysins:%s%s;%s\n", id[cur], tgt, asm, hex, fx, src[cur], same, chk[cur] }
  hex = ""; asm = ""; fx = ""; curlen = 0; badsample = 0 }
END { flush() }
