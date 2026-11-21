# pdf_scan.awk : names of libraries, headers, functions, structs, types, macros and OS APIs in the text of an owner document (POSIX awk).
# Usage: awk -v known=KNOWN_NAMES -v stop=pdf_stoplist.table -f pdf_scan.awk TEXT     (TEXT = pdftotext -layout output; form feed = new page)
# Output: page TAB name TAB kind    (one line per page/name/kind occurrence, unsorted)
# Kinds: header (<x.h>), struct (struct/union/enum X, written "struct X"), function (name followed by "("; lists "a, b, c" of known names),
#        macro (ALL_CAPS names with an underscore, #define names, ALL_CAPS names that are known), type (X_t, qualified A::B), library (x.so, x.dll, x.dylib, libx, named C libraries).
BEGIN {
    while ((getline l < known) > 0) kn[l] = 1
    while ((getline l < stop) > 0) { if (l ~ /^#/ || l == "") continue; split(l, f, "\t"); if (f[2] ~ /^~/) { nre++; rek[nre] = f[1]; rex[nre] = substr(f[2], 2) } else st[f[1] SUBSEP f[2]] = 1 }
    page = 1
    nl = split("glibc musl uclibc bionic newlib msvcrt ucrt libSystem jemalloc ptmalloc2 dlmalloc tcmalloc mimalloc OpenMP CUDA NCCL RCCL cuBLAS cuDNN CUTLASS PyTorch TensorFlow Triton SLEEF SVML ArmPL FFTW PocketFFT oneCCL Gloo libibverbs", lib, " ")
    for (i = 1; i <= nl; i++) libset[lib[i]] = 1
}
function out(n, k,   i) {
    if ((k SUBSEP n) in st || ("any" SUBSEP n) in st) return
    for (i = 1; i <= nre; i++) if ((rek[i] == "any" || rek[i] == k) && n ~ rex[i]) return
    print page "\t" n "\t" k
}
{
    line = $0
    while (index(line, "\f")) { sub(/\f/, "", line); page++ }
    s = line
    while (match(s, /<[A-Za-z0-9_\/]+\.h>/)) { out(substr(s, RSTART, RLENGTH), "header"); s = substr(s, RSTART + RLENGTH) }
    s = line
    while (match(s, /[A-Za-z0-9_.+-]+\.(so(\.[0-9]+)*|dylib|dll)([^A-Za-z0-9_]|$)/)) {
        t = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH)
        sub(/[^A-Za-z0-9_]$/, "", t); sub(/[.]$/, "", t)
        if (t ~ /^[.]/) continue
        out(t, "library")
    }
    if (line ~ /^[ \t]*#[ \t]*define[ \t]+[A-Za-z_]/) { t = line; sub(/^[ \t]*#[ \t]*define[ \t]+/, "", t); sub(/[^A-Za-z0-9_].*$/, "", t); out(t, "macro") }
    s = line; prev = ""; prev2 = ""
    while (match(s, /[A-Za-z_][A-Za-z0-9_]*(::[A-Za-z_~][A-Za-z0-9_]*)*/)) {
        t = substr(s, RSTART, RLENGTH); nx = substr(s, RSTART + RLENGTH, 1); pc = (RSTART > 1) ? substr(s, RSTART - 1, 1) : " "
        s = substr(s, RSTART + RLENGTH)
        if (pc ~ /[0-9]/) { prev2 = prev; prev = t; continue }
        if (prev ~ /^(struct|union|enum)$/ && t !~ /^(class|struct|union|enum)$/ && t !~ /::/) { out(prev " " t, "struct") }
        else if (t ~ /::/) { out(t, nx == "(" ? "function" : "type") }
        else if (nx == "(" && length(t) >= 3 && pc != "." && !(t ~ /^(if|for|while|switch|return|sizeof|defined|typeof|alignof|alignas|decltype|catch|throw|and|or|not|asm)$/)) {
            out(t, (t ~ /^[A-Z][A-Z0-9_]+$/) ? "macro" : "function")
        }
        else if (t ~ /^[a-z][a-z0-9_]*_t$/ && length(t) >= 4) out(t, "type")
        else if (t ~ /^(FILE|DIR|jmp_buf|va_list|sigjmp_buf|mbstate_t)$/) out(t, "type")
        else if (t ~ /^(Nt|Zw|Rtl|Ldr)[A-Z][A-Za-z0-9]*$/) out(t, "function")
        else if (t ~ /^[A-Z][A-Z0-9]*_[A-Z0-9_]+$/ && length(t) >= 5) out(t, "macro")
        else if (t ~ /^[A-Z][A-Z0-9]{2,}$/ && (t in kn)) out(t, "macro")
        else if (t ~ /^lib[a-z0-9_]+$/ && length(t) >= 4) out(t, "library")
        else if (t in libset) out(t, "library")
        prev2 = prev; prev = t
    }
    s = line
    while (match(s, /[A-Za-z_][A-Za-z0-9_]*(, ?[A-Za-z_][A-Za-z0-9_]*)+/)) {
        run = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH)
        n = split(run, w, /, ?/); k = 0; u = 0
        for (i = 1; i <= n; i++) { if (w[i] in kn) k++; if (w[i] ~ /[_0-9]/ && w[i] ~ /^[a-z]/) u++ }
        if (n >= 2 && (k * 10 >= n * 7)) { for (i = 1; i <= n; i++) if (length(w[i]) >= 2 && w[i] ~ /^[a-z_]/ ) out(w[i], "function") }
        else if (n >= 2 && u == n && k >= 1) { for (i = 1; i <= n; i++) out(w[i], "function") }
    }
}
