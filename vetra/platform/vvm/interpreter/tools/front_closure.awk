# front_closure.awk : prints the roots named in a root list and every part they REQUIRE (transitively), dependencies first.
# Usage: awk -v dir=<part directory> [-v map=<leaf-to-path file>] -f front_closure.awk <root list>
# The part directory may be a nested tree: map lists "<leaf> <path below dir, without .vtra>" per line (default: the part is dir/<leaf>.vtra).
# The headers of the part files are the dependency authority (see platform/vdk/tools/amalgam.sh); roots keep their listed order, and a part's
# requirements are placed before it in the order they are named, so the result is deterministic and a valid amalgam order.
function visit(p,   f, line, n, i, r, req) {
    if (p in done) return
    if (p in active) { print "front_closure: requirement cycle at " p > "/dev/stderr"; bad = 1; return }
    active[p] = 1
    f = dir "/" ((p in where) ? where[p] : p) ".vtra"; req = ""
    if ((getline line < f) < 0) { print "front_closure: front end part not found: " p > "/dev/stderr"; bad = 1; delete active[p]; return }
    do {
        if (line ~ /^[ \t]*$/) continue
        if (line !~ /^#/) break
        if (line ~ /^# REQUIRES[ \t]/) { req = line; sub(/^# REQUIRES[ \t]+/, "", req); gsub(/[ \t\r]/, "", req) }
    } while ((getline line < f) > 0)
    close(f)
    if (req != "none" && req != "") { n = split(req, r, ","); for (i = 1; i <= n; i++) visit(r[i]) }
    delete active[p]; done[p] = 1; print p
}
BEGIN { if (map != "") while ((getline ml < map) > 0) { split(ml, mp, " "); where[mp[1]] = mp[2] }; close(map) }
{ sub(/#.*/, ""); gsub(/[ \t\r]/, ""); if ($0 != "") visit($0) }
END { exit bad }
