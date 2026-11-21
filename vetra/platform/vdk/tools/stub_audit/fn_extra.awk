# fn_extra.awk : second structural pass over fn_scan.awk output (dummy constants, always-ok checks, passthrough codecs, transitive forwarders)
# Usage: awk -f fn_extra.awk m2_fn.tsv fn_all.tsv     (m2_fn.tsv = findings of fn_classify.awk)
BEGIN{FS="\t"; OFS="\t"}
FILENAME==ARGV[1]{ st[$3]=1; next }
{ path=$1; line=$2; sym=$3; np=$4; fl=$6; b=$7
  if (path ~ /^tests\//) next
  if (fl ~ /const_ret/ && b !~ /ERR_|_E_|NOSYS/ && np>0 && fl ~ /unused/ && sym !~ /^(part_name|part_error)$/ && sym !~ /(_capacity|_name|_kind|_tier|_count)$/ && path !~ /\/unit\//) {
     print path,line,sym,"dummy","low","fn_fixed_value_unused_params","returns " b " whatever its " np " parameter(s); compute the value from the input"; next }
  if (sym ~ /(verify|validate|authenticate|attest|is_valid|is_authentic|check_signature)/ && fl ~ /const_ret/ && b ~ /^\$ret (true|0|1);?$/ && np>0) {
     print path,line,sym,"dummy","high","fn_always_ok_check","verifier-like function always answers " b " regardless of input; implement the real check"; next }
  if (sym ~ /(encode|decode|encrypt|decrypt|compress|decompress|seal|unseal|sign|hash|digest|cipher)/ && np>=1 && b ~ /^\$ret [a-z_][a-z0-9_]*;?$/ && b !~ /^\$ret (true|false|nil|null);?$/) {
     print path,line,sym,"dummy","high","fn_passthrough_codec","codec-like function returns one value unchanged (" b "); implement the real transform"; next }
  if (b ~ /^\$ret [A-Za-z_][A-Za-z0-9_.]*\(/) { n=b; sub(/^\$ret /,"",n); sub(/\(.*/,"",n); if ((n in st) && n!=sym) { print path,line,sym,"stub","high","fn_forward_to_stub_transitive","only forwards to " n ", itself a stub or unsupported answer; implement together"; next } }
}
