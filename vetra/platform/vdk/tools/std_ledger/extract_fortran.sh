#!/bin/sh
# extract_fortran.sh : raw ledger rows of the Fortran intrinsic procedures and intrinsic modules from fortran_intrinsics.table.
# The table comes from the Fortran 2018 and 2023 standard (knowledge of the standard text); no Fortran toolchain exists on the host, so every row
# carries the note source=standard-knowledge-unverified.
# Usage: sh extract_fortran.sh [TABLE]    table lines: unit|name|kind|signature|arity|notes ; stdout: unit TAB name TAB kind TAB signature TAB arity TAB notes
HERE=$(cd "$(dirname "$0")" && pwd)
T=${1:-$HERE/fortran_intrinsics.table}
awk -F'|' '/^#/ || NF < 4 { next } {
    sig = $4; ar = $5
    no = "source=standard-knowledge-unverified" ($6 != "" ? ";" $6 : "")
    print $1 "\t" $2 "\t" $3 "\t" sig "\t" ar "\t" no
}' "$T"
