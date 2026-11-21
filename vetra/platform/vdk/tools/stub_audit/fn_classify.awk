# fn_classify.awk : turn fn_scan.awk output into findings.
# Usage: awk -f fn_classify.awk stubfiles.lst stubfn.lst fn_all.tsv
# Output TSV: path line symbol kind severity method detail
BEGIN{FS="\t"; OFS="\t"}
function isstub(b){ return b ~ /(ADV_E_GATE|ERR_COMP_ICE|NOT_IMPL|NOT_BUILT|NYI|STUB|UNIMPL|NOSYS)/ }
function isunsup(b){ return b ~ /[A-Z][A-Z0-9_]*(NOT_SUPPORTED|UNSUPPORTED|UNAVAILABLE|NOT_AVAILABLE)/ }
function sole(b){ return b ~ /^(\*[A-Za-z_]+ <- [^;]*; )?\$ret (0 - )?([A-Z][A-Z0-9_]+|[0-9]+);?$/ }
function ident(b,  t){ t=b; if(match(t,/[A-Z][A-Z0-9_]*(NOT_IMPL[A-Z_]*|NOT_BUILT|NYI|STUB|UNIMPL[A-Z_]*|NOSYS|NOT_SUPPORTED|UNSUPPORTED|UNAVAILABLE|NOT_AVAILABLE)[A-Z0-9_]*/)) return substr(t,RSTART,RLENGTH); t=b; sub(/^.*\$ret /,"",t); sub(/;.*/,"",t); return t }
FILENAME==ARGV[1]{ sf[$1]=1; next }
FILENAME==ARGV[2]{ stubfn[$1]=1; next }
{
  path=$1; line=$2; sym=$3; np=$4; fl=$6; b=$7
  if(path ~ /^tests\//) next
  if(sole(b) && isstub(b)){
     print path,line,sym,"stub","high","fn_sole_stub_error","replace the fixed " ident(b) " return of " sym " (" np " params) with the real behaviour from its document"; next }
  if(sole(b) && isunsup(b)){
     print path,line,sym,"unsupported","medium","fn_sole_unsupported_error","implement " sym " (" np " params): it returns " ident(b) " whatever the input; give the real behaviour or a real capability probe with a working fallback"; next }
  if((path in sf) && sole(b) && b !~ /^\$ret (true|false|0|1);?$/ ){
     print path,line,sym,"stub","high","fn_sole_const_in_stub_file","stub file: " sym " (" np " params) returns the fixed " ident(b) " whatever the input; implement it"; next }
  if(isstub(b) && !sole(b)){
     print path,line,sym,"stub","medium","fn_partial_stub_error","a branch or the tail of " sym " returns " ident(b) "; implement the missing branch"; next }
  if(b ~ /^\$ret [A-Za-z_][A-Za-z0-9_.]*\(/ ){ n=b; sub(/^\$ret /,"",n); sub(/\(.*/,"",n); if(n in stubfn){ print path,line,sym,"stub","high","fn_forward_to_stub","only forwards to the stub " n "; implement after " n; next } }
  if(fl ~ /empty/ && np>0){ print path,line,sym,"stub","medium","fn_empty_body","empty body in " sym " (" np " params); implement or remove"; next }
}
