#!/bin/sh
# extract_pdf_tables.sh : raw ledger rows from the hand-written tables of the libc owner documents (POSIX sh + awk).
# Usage: sh extract_pdf_tables.sh [RAWDIR]     stdout: unit TAB name TAB kind TAB signature TAB arity TAB notes   (kinds: abi_rule, syscall, asm_sequence, plus the kinds of pdf_named_items.table)
# Inputs (this directory): pdf_abi_matrix.table, pdf_os_families.table, pdf_syscalls.table, pdf_named_items.table, pdf_asm_libc.table, pdf_abi_stdio.table,
# pdf_stdio_notes.table, pdf_stdio_blocks.table (the blocks are cut from RAWDIR/standard_io_assembly.txt by line range). Every row has source=pdf:<id> in its notes.
HERE=$(cd "$(dirname "$0")" && pwd)
RAW=${1:-$HERE/../../../../../docs/std/ledger/raw}
awk -F'|' '/^#/ || NF < 7 { next } {
    u = $3 "-abi"; sub(/^/, "", u); u = $1 "-" $2 "-abi"
    print u "\ttrap_instruction\tabi_rule\t" $3 "\t\tsource=pdf:libc_on_diff_os_kernels"
    print u "\tsyscall_number_register\tabi_rule\t" $4 "\t\tsource=pdf:libc_on_diff_os_kernels"
    print u "\targument_registers\tabi_rule\t" $5 "\t\tsource=pdf:libc_on_diff_os_kernels"
    print u "\treturn_register\tabi_rule\t" $6 "\t\tsource=pdf:libc_on_diff_os_kernels"
    print u "\terror_indicator\tabi_rule\t" $7 "\t\tsource=pdf:libc_on_diff_os_kernels"
}' "$HERE/pdf_abi_matrix.table"
awk -F'|' '/^#/ || NF < 3 { next } { print "os-kernel-abi\t" $1 "\tabi_rule\t" $2 "\t\tsource=pdf:libc_on_diff_os_kernels;" $3 }' "$HERE/pdf_os_families.table"
awk -F'|' '/^#/ || NF < 4 { next } { n = $5; for (i = 6; i <= NF; i++) n = n "|" $i; print $1 "\t" $2 "\tsyscall\t" $2 " = " $3 " (" $4 ")\t\tsource=pdf:libc_on_diff_os_kernels" (n != "" ? ";" n : "") }' "$HERE/pdf_syscalls.table"
awk -F'|' '/^#/ || NF < 6 { next } { no = "source=pdf:" $1 (($6 != "") ? ";" $6 : ""); print $3 "\t" $4 "\t" $5 "\t" $6 "\t\t" no }' "$HERE/pdf_named_items.table" |
    awk -F'\t' '{ print }' 
awk -F'|' '/^#/ || NF < 3 { next } { print $1 "\t" $2 "\tasm_sequence\t" $3 "\t\tsource=pdf:libc_on_diff_os_kernels" (($4 != "") ? ";" $4 : "") }' "$HERE/pdf_asm_libc.table"
awk -F'|' '/^#/ || NF < 3 { next } { print $1 "\t" $2 "\tabi_rule\t" $3 "\t\tsource=pdf:standard_io_assembly" (($4 != "") ? ";" $4 : "") }' "$HERE/pdf_abi_stdio.table"
awk -F'|' '/^#/ || NF < 3 { next } { print $1 "\t" $2 "\tasm_sequence\t" $3 "\t\tsource=pdf:standard_io_assembly" (($4 != "") ? ";" $4 : "") }' "$HERE/pdf_stdio_notes.table"
if [ -f "$RAW/standard_io_assembly.txt" ]; then
    awk -F'|' '/^#/ || NF < 4 { next } { print $0 }' "$HERE/pdf_stdio_blocks.table" | while IFS='|' read -r unit name from to notes; do
        sed -n "${from},${to}p" "$RAW/standard_io_assembly.txt" | awk -v unit="$unit" -v name="$name" -v notes="$notes" '
            /^[ \t]*$/ { next } /^Firefox / { next } /^[0-9]+ of [0-9]+ / { next }
            { s = $0; sub(/^[ \t]+/, "", s); gsub(/\t/, " ", s); sig = sig (sig == "" ? "" : " ; ") s }
            END { print unit "\t" name "\tasm_sequence\t" sig "\t\tsource=pdf:standard_io_assembly" (notes != "" ? ";" notes : "") }'
    done
fi
