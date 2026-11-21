# doc_names.awk : names listed in "Functions:" lines of INTERFACES.md that no vetra file defines. Usage: awk -f doc_names.awk -v fns=allfn.lst files...
BEGIN{ FS="\n"; while ((getline l < fns) > 0) F[l]=1 }
/^Functions/ { t=$0; ln=FNR
  while (match(t,/[a-z][a-z0-9]*_[a-z0-9_]+/)) { w=substr(t,RSTART,RLENGTH); t=substr(t,RSTART+RLENGTH)
     if (!(w in F)) { miss[FILENAME] = miss[FILENAME] (miss[FILENAME]==""?"":" ") w; nm[FILENAME]++; fl[FILENAME]=ln } tot[FILENAME]++ } }
END{ for (f in nm) printf "%s\t%d\t%d\t%d\t%s\n", f, fl[f], nm[f], tot[f], miss[f] }
