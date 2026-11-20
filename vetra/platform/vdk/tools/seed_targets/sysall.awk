# sysall.awk : turn the syscall reference table into assembler constants.
# Usage: awk -v prefix='Linux x86_64 syscall #' -v hi=0 -f sysall.awk syscalls.csv
# For every row whose task text starts (after the index and an optional quote) with prefix and then "<number> <name>" emits ".set SYS_<name>, <number|hi>".
# hi is OR-ed into the number (macOS BSD class 0x2000000). First definition of a name wins; names are sanitised to [A-Za-z0-9_].
BEGIN { FS = "\n"; if (hi == "") hi = 0 }
{
    line = $0
    sub(/^[0-9]+,"?/, "", line)
    if (index(line, prefix) != 1) next
    rest = substr(line, length(prefix) + 1)
    if (match(rest, /^[0-9]+ [A-Za-z_][A-Za-z0-9_]*/) == 0) next
    split(substr(rest, RSTART, RLENGTH), f, " ")
    n = f[1] + 0; name = f[2]
    if (name in seen) next
    seen[name] = 1
    printf ".set SYS_%s, 0x%x\n", name, n + hi
}
