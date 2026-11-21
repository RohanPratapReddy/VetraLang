# retire.awk : keeps the rows of the previous ledger whose id no longer exists (append only ids). Usage: awk -v doc=D -f retire.awk CURRENT PREVIOUS
FNR == NR { seen[$1] = 1; next }
{ if (($2 == doc) && !($1 in seen)) { $0 = $0; print } }
