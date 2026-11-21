# fn_focus.awk : third pass focused on stub-named files: two-way fixed answers and constant zero bodies.
# Usage: awk -f fn_focus.awk stubfiles.lst covered.lst fn_all.tsv
BEGIN{FS="\t"; OFS="\t"}
FILENAME==ARGV[1]{ sf[$1]=1; next }
FILENAME==ARGV[2]{ cv[$1]=1; next }
{ path=$1; line=$2; sym=$3; np=$4; b=$7
  if (!(path in sf) && path !~ /stub/) next
  if ((path ":" line) in cv) next
  if (b ~ /^\$if \(.*\) \{ \$ret 0 - [0-9]+; \} \$ret 0 - [0-9]+;$/) { print path,line,sym,"stub","high","fn_two_way_fixed_answer","answers one of two fixed statuses chosen only by a name or flag (" np " params): implement the real operation"; next }
  if (b ~ /^\$ret 0;$/ && np>=0) { print path,line,sym,"stub","medium","fn_zero_body_in_stub_file","stub file function returns 0 and does nothing; implement"; next }
}
