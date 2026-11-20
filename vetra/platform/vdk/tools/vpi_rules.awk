# vpi_rules.awk : the directory-package layout rules of the facade file vpi.vtra (modules-and-package-manager.md section 10), shared by
# lint_names.sh and tests/tools/check_layout.sh. POSIX awk.
# Variables: root (the tree, absolute; the facades are read from it), files (a file of relative file paths, one per line; the tree inventory).
# A directory with a file vpi.vtra is a directory package; every other directory is a plain folder.
# Output, one tab separated record per finding: <severity> <id> <path> <line> <message>; severity is ERR or WARN; line is 0 when none.
# Findings (ids are the symbolic names of section 10.8; the numeric ordinals are pending):
#   ERR_PKG_VPI_FACADE_AMBIGUOUS    <m>.vtra beside <m>/vpi.vtra; mod.vtra or index.vtra beside vpi.vtra; lib.vtra and vpi.vtra in one src folder
#   ERR_PKG_VPI_RESERVED_NAME       a child declared as vpi, or a folder named vpi (vpi is the reserved module name)
#   ERR_PKG_VPI_MODULE_MISSING      $module: x; with neither x.vtra nor x/vpi.vtra beside the facade
#   ERR_PKG_VPI_MODULE_DUPLICATE    the same child declared twice in one vpi.vtra
#   ERR_PKG_VPI_HEADER_MISMATCH     a $pkg: header in a nested vpi.vtra (only the facade of a source root may carry one)
#   WARN_PKG_VPI_ORPHAN_FILE        a .vtra file or package folder beside a vpi.vtra that no $module line declares
#   WARN_PKG_VPI_LEGACY_FACADE      <m>/mod.vtra or <m>/index.vtra used as the facade where no <m>/vpi.vtra exists
#   WARN_PKG_VPI_OUTSIDE_SOURCE_ROOT  vpi.vtra beside registrar.pkg.yml (outside every source root)
#   WARN_PKG_VPI_NO_EXPORT          a vpi.vtra without an $export or $reexport statement (the package surface, like __init__.py)
# Not decidable from the file tree (compiler job): NOT_A_PACKAGE, BYPASS_FACADE, INIT_CYCLE, ROOT_NESTED_MANIFEST, and the manifest name
# comparison of HEADER_MISMATCH.
function emit(sev, id, path, ln, msg) { printf "%s\t%s\t%s\t%d\t%s\n", sev, id, path, ln, msg }
function dirof(p) { return (p ~ /\//) ? substr(p, 1, length(p) - length(base(p)) - 1) : "" }
function base(p,   s) { s = p; sub(/^.*\//, "", s); return s }
function join(d, n) { return (d == "") ? n : d "/" n }
function skipdir(n) { return n ~ /^(tests|examples|benches|fuzz|data|gen|generated)$/ }
function scan(pk,   d, ln, name, key, vis, t, line) {
    d = dirof(pk); hasexp = 0
    delete seen
    while ((getline line < (root "/" pk)) > 0) {
        ln++
        sub(/#.*/, "", line)
        if (line ~ /^[ \t]*\$(export|reexport)[ \t]*:/) hasexp = 1
        if (line ~ /^[ \t]*\$pkg[ \t]*:/ && d != "" && base(d) != "src" && !(join(d, "registrar.pkg.yml") in fset))
            emit("ERR", "ERR_PKG_VPI_HEADER_MISMATCH", pk, ln, "a nested vpi.vtra must not carry a $pkg header")
        if (match(line, /^[ \t]*(\$pub(\((pkg|super)\))?[ \t]+)?\$module[ \t]*:[ \t]*[A-Za-z_][A-Za-z0-9_]*[ \t]*;/) == 0) continue
        t = substr(line, RSTART, RLENGTH); sub(/^.*\$module[ \t]*:[ \t]*/, "", t); sub(/[ \t]*;.*$/, "", t); name = t
        declared[d "/" name] = 1
        if (name == "vpi") { emit("ERR", "ERR_PKG_VPI_RESERVED_NAME", pk, ln, "vpi is a reserved module name and cannot be declared as a child"); continue }
        if (name in seen) emit("ERR", "ERR_PKG_VPI_MODULE_DUPLICATE", pk, ln, "child " name " is already declared at line " seen[name])
        else seen[name] = ln
        if (!(join(d, name ".vtra") in fset) && !(join(d, name "/vpi.vtra") in fset) && !(join(d, name "/mod.vtra") in fset) && !(join(d, name "/index.vtra") in fset))
            emit("ERR", "ERR_PKG_VPI_MODULE_MISSING", pk, ln, "neither " join(d, name ".vtra") " nor " join(d, name "/vpi.vtra") " exists")
    }
    close(root "/" pk)
    if (!hasexp && pk !~ /\.case\//) emit("WARN", "WARN_PKG_VPI_NO_EXPORT", pk, 0, "no $export or $reexport: list the package surface (names importers use)")
}
BEGIN {
    while ((getline p < files) > 0) { if (p == "") continue; n++; list[n] = p; fset[p] = 1 }
    close(files)
    for (i = 1; i <= n; i++) {
        p = list[i]; b = base(p); d = dirof(p)
        if (b == "vpi.vtra") { pks[++np] = p; ispkg[d] = 1 }
        if (b ~ /\.vtra$/) { vt[d] = vt[d] " " b }
        # folders named vpi (reserved), by any file inside
        m = split(p, c, "/")
        for (j = 1; j < m; j++) if (c[j] == "vpi") { dd = ""; for (k = 1; k <= j; k++) dd = join(dd, c[k]); resv[dd] = 1 }
    }
    for (dd in resv) emit("ERR", "ERR_PKG_VPI_RESERVED_NAME", dd, 0, "a folder named vpi is reserved for the facade file vpi.vtra")
    for (i = 1; i <= np; i++) {
        pk = pks[i]; d = dirof(pk); bd = base(d)
        if (d != "" && (join(parent(d), bd ".vtra") in fset))
            emit("ERR", "ERR_PKG_VPI_FACADE_AMBIGUOUS", pk, 0, "both " join(parent(d), bd ".vtra") " and " pk " exist; merge the file into vpi.vtra and delete it")
        if (join(d, "mod.vtra") in fset) emit("ERR", "ERR_PKG_VPI_FACADE_AMBIGUOUS", pk, 0, "both " pk " and " join(d, "mod.vtra") " exist")
        if (join(d, "index.vtra") in fset) emit("ERR", "ERR_PKG_VPI_FACADE_AMBIGUOUS", pk, 0, "both " pk " and " join(d, "index.vtra") " exist")
        if (bd == "src" && (join(d, "lib.vtra") in fset)) emit("ERR", "ERR_PKG_VPI_FACADE_AMBIGUOUS", pk, 0, "both src/lib.vtra and src/vpi.vtra exist")
        if (join(d, "registrar.pkg.yml") in fset) emit("WARN", "WARN_PKG_VPI_OUTSIDE_SOURCE_ROOT", pk, 0, "vpi.vtra beside registrar.pkg.yml is not a facade; the source root is src")
        scan(pk)
    }
    for (i = 1; i <= np; i++) {
        pk = pks[i]; d = dirof(pk)
        k = split(substr(vt[d], 2), fl, " ")
        for (j = 1; j <= k; j++) {
            f = fl[j]; nm = f; sub(/\.vtra$/, "", nm)
            if (f == "vpi.vtra" || (base(d) == "src" && (f == "main.vtra" || f == "lib.vtra"))) continue
            if (!((d "/" nm) in declared)) emit("WARN", "WARN_PKG_VPI_ORPHAN_FILE", join(d, f), 0, "not declared by " pk "; add: $module: " nm ";")
        }
        for (q in ispkg) if (q != d && dirof(q) == d && !skipdir(base(q)) && !((d "/" base(q)) in declared))
            emit("WARN", "WARN_PKG_VPI_ORPHAN_FILE", q, 0, "package folder not declared by " pk "; add: $module: " base(q) ";")
    }
    for (i = 1; i <= n; i++) {
        p = list[i]; b = base(p); d = dirof(p)
        if ((b == "mod.vtra" || b == "index.vtra") && d != "" && !(d in ispkg)) {
            # legacy facade of a folder that a $module line or a sibling facade could address: only reported when the folder holds no vpi.vtra
            if (join(parent(d), base(d) ".vtra") in fset) continue
            emit("WARN", "WARN_PKG_VPI_LEGACY_FACADE", p, 0, "legacy facade name; vetra pkg facades --to-vpi rewrites it to vpi.vtra")
        }
    }
    exit 0
}
function parent(d) { return dirof(d) }
