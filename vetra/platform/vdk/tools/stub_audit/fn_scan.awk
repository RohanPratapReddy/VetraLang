# fn_scan.awk : structural scan of .vtra functions. Output TSV: file line name nparams bodylines flags body
# flags: const_ret err_ret fwd_only empty unused_params ret_param nobody trivial_zero
function trim(s){gsub(/^[ \t]+|[ \t]+$/,"",s);return s}
function strip(s,  t){ t=s; gsub(/"([^"\\]|\\.)*"/,"\"\"",t); sub(/#.*/,"",t); return t }
function flush(   flags,i,np,pn,unused,pl,b2,sig,rest,k,ptxt,nm,bd,r){
  sig=cur; 
  nm=rawname
  ptxt=sig; sub(/^[^(]*\(/,"",ptxt); sub(/\)[ \t]*(->[^{]*)?\{.*$/,"",ptxt)
  np=0; unused=""; 
  n=split(ptxt,pp,","); for(i=1;i<=n;i++){ p=trim(pp[i]); if(p=="")continue; np++; k=split(p,w," "); pn=w[k]; gsub(/[&\[\]*]/,"",pn); if(pn !~ /^[A-Za-z_][A-Za-z0-9_]*$/) pn="_"; pnames[np]=pn }
  bd=body; sub(/^[^{]*\{/,"",bd); sub(/\}[ \t]*$/,"",bd); bd=trim(bd); gsub(/[ \t]+/," ",bd)
  flags=""
  if(bd=="") flags=flags "empty,"
  else if(bd ~ /^\$ret [-+]?(0x[0-9a-fA-F]+|[0-9._]+|true|false|nil|null|"[^"]*"|[A-Z][A-Z0-9_]+);?$/ ) flags=flags "const_ret,"
  else if(bd ~ /^\$ret;?$/) flags=flags "void_ret,"
  if(bd ~ /[A-Z][A-Z0-9_]*(NOT_IMPL[A-Z_]*|NOSYS|NOT_BUILT|NYI|STUB|UNIMPL[A-Z_]*|NOT_SUPPORTED|UNSUPPORTED|UNAVAILABLE|NOT_AVAILABLE)/ ) flags=flags "stubword,"
  if(bd ~ /^\$ret [A-Za-z_][A-Za-z0-9_.]*\([^;]*\);?$/ && bd !~ /\$ret [^;]*;.*\$/) flags=flags "fwd_only,"
  u=""; for(i=1;i<=np;i++){ nmx=pnames[i]; if(nmx=="_")continue; c=0; tmp=bd; while(match(tmp,"(^|[^A-Za-z0-9_])" nmx "([^A-Za-z0-9_]|$)")){c++; tmp=substr(tmp,RSTART+RLENGTH-1); if(c>0)break} if(c==0) u=u nmx "|" }
  if(u!="" && bd!="") flags=flags "unused:" u ","
  if(np>0 && bd!="" && u==substr(u,1)  ) {}
  printf "%s\t%d\t%s\t%d\t%d\t%s\t%s\n", FILENAME, startl, nm, np, nl, flags, substr(bd,1,160)
}
FNR==1{ infn=0 }
{
  line=$0
  if(!infn){
    if(line ~ /^[ \t]*\$fn[:" ]/ || line ~ /^[ \t]*\$fn$/){
      infn=1; cur=""; body=""; depth=0; seen=0; startl=FNR; nl=0; rawname=line; sub(/^[ \t]*\$fn:?[ \t]*"?/,"",rawname); sub(/".*/,"",rawname); sub(/\(.*/,"",rawname)
    } else next
  }
  s=strip(line)
  if(cur=="") cur=s; else if(!seen) cur=cur " " s
  body=body " " s; nl++
  n=length(s); for(i=1;i<=n;i++){ c=substr(s,i,1); if(c=="{"){depth++;seen=1} else if(c=="}"){depth--} }
  if(!seen && s ~ /;[ \t]*$/ ){ infn=0 ; next }   # declaration without body
  if(seen && depth<=0){ flush(); infn=0 }
}
