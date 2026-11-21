# pdf_resolve.awk : resolves the named items of the owner documents against the ledgers (POSIX awk).
# Usage: awk -F'\t' -v mode=extras|inventory -v ledgers="c.tsv cpp.tsv" -v skip=EXTRA_NAMES_FILE -f pdf_resolve.awk ITEMS
# ITEMS lines: pdf TAB page TAB name TAB kind.   mode=extras: prints raw ledger rows (unit, name, kind, signature, arity, notes) for items that no ledger row names
# (rows with source=pdf: in their notes do not count; names in the file `skip` do not count as missing); mode=inventory: prints the inventory rows
# pdf TAB page TAB name TAB kind TAB ledger_id TAB vetra_module TAB vetra_name TAB status TAB notes.
function kindmap(k) { return (k == "library") ? "namespace" : k }
function unit_of(n, k) {
    if (k == "header") return "c-headers"
    if (k == "library") return "c-libraries"
    if (n ~ /^(Nt|Zw|Rtl|Ldr)[A-Z]/ || n ~ /^(MEM_|PAGE_|THREAD_ALL_ACCESS|FILE_OBJECT|CRITICAL_SECTION)/) return "windows-nt-native"
    if (n ~ /^(nccl|NCCL|ncclAllReduce)/ || n ~ /^TORCH_NCCL/) return "nccl"
    if (n ~ /^(cuda|cu[A-Z]|CU_|nvidia_|__syncthreads|CUDA|cublas|cudnn|NV_|SR_)/) return "cuda-runtime"
    if (n ~ /^(ibv_|IBV_|rdma_|RDMA_|mlx5)/) return "libibverbs"
    if (n ~ /^omp_/) return "openmp"
    if (n ~ /^(_mm|__m[0-9])/) return "x86-intrinsics"
    if (n ~ /^(torch::|at::|c10|C10|TORCH_|ATEN_|OP_REQUIRES|REGISTER_KERNEL|Eigen::|gloo::|TensorShape|OpKernel|CustomGemm|ProcessGroup|Reducer|CUDACachingAllocator|mbarrier::|shared::)/) return "ml-frameworks"
    if (n ~ /^(__psynch_|bsdthread_|ulock_|UL_|mach_|_mach_|__semwait|swtch|MADV_FREE_REUSABLE|__pthread_kill|libsystem)/) return "darwin-libsystem"
    if (n ~ /^(_umtx_op|UMTX_|thr_|_lwp_|__tfork)/) return "bsd-libc"
    if (n ~ /^(futex|FUTEX_|clone3|exit_group|tgkill|CLONE_)/) return "linux-syscall"
    return "pdf-referenced"
}
BEGIN {
    n = split(ledgers, lf, " ")
    for (i = 1; i <= n; i++) {
        first = 1
        while ((getline l < lf[i]) > 0) {
            if (first) { first = 0; continue }
            split(l, f, "\t")
            if (mode == "extras" && f[13] ~ /source=pdf:/) continue
            if (!(f[4] in idx)) idx[f[4]] = f[1]
            s = f[4]; if (f[5] == "variable" && sub(/^.*\./, "", s) && !(s in fld)) fld[s] = f[1]
        }
        close(lf[i])
    }
    if (skip != "") while ((getline l < skip) > 0) idx[l] = "static"
}
{
    pdf = $1; pg = $2; nm = $3; k = $4
    id = ""
    if (nm in idx) id = idx[nm]
    else if (nm in fld) id = fld[nm]
    else if (k == "struct" && substr(nm, 8) in idx) id = idx[substr(nm, 8)]
    else if (k == "struct" && ("struct " nm) in idx) id = idx["struct " nm]
    else if (nm ~ /^struct /) { b = substr(nm, 8); if (b in idx) id = idx[b]; else if (("union " b) in idx) id = idx["union " b] }
    if (mode == "extras") {
        if (id == "") {
            u = unit_of(nm, k)
            sig = (k == "header") ? nm : (k == "library") ? nm : nm
            print u "\t" nm "\t" kindmap(k) "\t" sig "\t\tsource=pdf:" pdf ";page=" pg
        }
        next
    }
    st = "unmapped"
    print pdf "\t" pg "\t" nm "\t" k "\t" id "\t\t\t" st "\t" (id == "" ? "UNRESOLVED" : "")
}
