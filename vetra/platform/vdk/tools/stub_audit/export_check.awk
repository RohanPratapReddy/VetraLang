# export_check.awk : names exported by a vpi.vtra $export list that no file of the tree defines (fn, const, struct, enum and members, class, trait, static, var).
# Usage: awk -f export_check.awk files...  (all .vtra of std platform engines cli non_std engine_controls; vpi files are read in the second pass of the same input)
function strip(s){ sub(/#.*/,"",s); return s }
FNR==1 { fileno++ }
{ s=strip($0) }
fileno {
  if (match(s,/^\$fn:? *"[A-Za-z0-9_]+"/)) { n=substr(s,RSTART,RLENGTH); sub(/^[^"]*"/,"",n); sub(/"/,"",n); D[n]=1 }
  if (match(s,/^\$(const|var|static|let): *[A-Za-z0-9_&\[\]:]+ +[A-Za-z0-9_]+/)) { n=substr(s,RSTART,RLENGTH); sub(/^.* /,"",n); D[n]=1 }
  if (match(s,/^\$(struct|enum|class|trait|cls|extern): *[A-Za-z0-9_]+/)) { n=substr(s,RSTART,RLENGTH); sub(/^\$[a-z]+: */,"",n); D[n]=1 }
  # words in enum bodies and any identifier-like token on a line that starts with a type decl
  if (s ~ /^\$enum/) { t=s; while (match(t,/[A-Za-z_][A-Za-z0-9_]*/)) { D[substr(t,RSTART,RLENGTH)]=1; t=substr(t,RSTART+RLENGTH) } }
  if (FNR==1 && FILENAME ~ /\/vpi\.vtra$/) { V[++nv]=FILENAME }
}
END {
  # second read of the vpi files
  for (i=1;i<=nv;i++) { f=V[i]; inx=0; ln=0; txt=""; start=0
    while ((getline l < f) > 0) { ln++; s=strip(l)
      if (!inx && s ~ /^\$(export|reexport):/) { inx=1; start=ln; txt="" }
      if (inx) { txt=txt " " s; if (s ~ /\}/ || s ~ /;[ \t]*$/) { inx=0; sub(/^[^{]*\{/,"",txt); sub(/\}.*/,"",txt); m=split(txt,a,","); for (j=1;j<=m;j++){ w=a[j]; gsub(/[ \t]/,"",w); if (w!="" && w ~ /^[A-Za-z_][A-Za-z0-9_]*$/ && !(w in D)) { miss[f]=miss[f] (miss[f]==""?"":" ") w; cnt[f]++ } if (w!="" && !(f in ln1)) ln1[f]=start } } }
    }
    close(f) }
  for (f in cnt) printf "%s\t%d\t%d\t%s\n", f, ln1[f], cnt[f], miss[f]
}
