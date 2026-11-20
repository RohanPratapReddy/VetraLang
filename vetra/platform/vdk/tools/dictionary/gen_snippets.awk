# gen_snippets.awk : catalog rows -> C snippet files, one function per source line (a failing line can be dropped without touching its neighbours).
# usage: awk -F'|' -v out=DIR -v tpl=TEMPLATE_DIR -v rows=sysins_rows.table -f gen_snippets.awk catalog.table
# Output: DIR/<class>_<chunk>.c ; function names c<id>_<tag>_<width>[_ia|_ib] (the immediate slot is compiled twice with the values 53 and 74 to find its bytes).
function sanit(s) { gsub(/[^A-Za-z0-9]/, "_", s); return s }
function rep(s, k, v,   o, p) { o = ""; while ((p = index(s, k)) > 0) { o = o substr(s, 1, p - 1) v; s = substr(s, p + length(k)) } return o s }
function hdr(   h) {
  h = "typedef __UINT8_TYPE__ u8; typedef __UINT16_TYPE__ u16; typedef __UINT32_TYPE__ u32; typedef __UINT64_TYPE__ u64;\n"
  h = h "struct vZ { char b[48]; };\nstruct vS { char a; __INT32_TYPE__ b; long c; short d; };\nstruct vAs { int a; int b; }; struct vAl { long a[8]; }; struct vAp { void *p; unsigned long n; }; enum vAe { vAe0, vAe1, vAe2 = 77 }; struct vAk { unsigned char k[32]; }; struct vAt { long a; double b; int c; };\nstruct vO { void **vt; long d; };\nstruct vC { long (*fn)(void *, long); void *env; long cap[4]; };\nstruct vF { int st; long v; void *mem; long (*k)(struct vF *, long); };\nstruct vM { int st; long v; };\n"
  return h
}
function widthlist(w, cls,   n, i, t) { n = split(w, t, " "); return n }
BEGIN {
  FS = "|"; nfile = 0
  # templates
  nt = 0
  split("vbf_int.table vbf_other.table", tf, " ")
  for (i = 1; i <= 2; i++) { f = tpl "/" tf[i]
    while ((getline l < f) > 0) { if (l ~ /^#/ || l == "") continue; n = split(l, q, " :: "); name = q[1]; nt++
      T_name[nt] = name; T_tag[nt] = q[2]; T_w[nt] = q[3]; T_ret[nt] = q[4]; T_par[nt] = q[5]; T_body[nt] = q[6]; byname[name] = byname[name] " " nt }
    close(f) }
  nk = 0
  f = tpl "/kinds.table"
  while ((getline l < f) > 0) { if (l ~ /^#/ || l == "") continue; n = split(l, q, " :: "); nk++
    K_kind[nk] = q[1]; K_re[nk] = q[2]; K_tag[nk] = q[3]; K_ret[nk] = q[5]; K_par[nk] = q[6]; K_body[nk] = q[7]; kbykind[q[1]] = kbykind[q[1]] " " nk }
  close(f)
  f = tpl "/expand.table"
  while ((getline l < f) > 0) { if (l ~ /^#/ || l == "") continue; n = split(l, q, " :: "); X_ret[q[1]] = q[2]; X_par[q[1]] = q[3]; b = q[4]; for (i = 5; i <= n; i++) b = b " :: " q[i]; X_body[q[1]] = b }
  close(f)
  while ((getline l < rows) > 0) { if (l ~ /^#/) continue; split(l, q, "|"); rn[q[1] "|" q[2]] = q[6] }
  close(rows)
  vk = "i8 i16 i32 i64 f32 f64"
  split("i8 i16 i32 i64 f32 f64", VK, " ")
  ET["i8"] = "__INT8_TYPE__"; ET["i16"] = "__INT16_TYPE__"; ET["i32"] = "__INT32_TYPE__"; ET["i64"] = "__INT64_TYPE__"; ET["f32"] = "float"; ET["f64"] = "double"
  NLN["i8"] = 16; NLN["i16"] = 8; NLN["i32"] = 4; NLN["i64"] = 2; NLN["f32"] = 4; NLN["f64"] = 2
  VN["i8"] = "v16i8"; VN["i16"] = "v8i16"; VN["i32"] = "v4i32"; VN["i64"] = "v2i64"; VN["f32"] = "v4f32"; VN["f64"] = "v2f64"
}
# classes: lines are kept per output file, 300 functions each
function put(cls, line,   k) {
  k = ++cn[cls]; fi = int((k - 1) / 300)
  fl = cls "_" sprintf("%03d", fi)
  if (!(fl in seen)) { seen[fl] = 1; files[++nfile] = fl }
  buf[fl] = buf[fl] line "\n"
}
function inst(body, par, ret, ty,   s, k, n, i, j, t, ks) {   # type tokens from the width context in ctx[]; longest token first
  s = body "\001" par "\001" ret
  n = 0; for (k in ctx) ks[++n] = k
  for (i = 2; i <= n; i++) { t = ks[i]; for (j = i - 1; j >= 1 && length(ks[j]) < length(t); j--) ks[j + 1] = ks[j]; ks[j + 1] = t }
  for (i = 1; i <= n; i++) s = rep(s, ks[i], ctx[ks[i]])
  return s
}
function setint(w,   u, s) {
  delete ctx
  ctx["@S"] = "__INT" w "_TYPE__"; ctx["@U"] = "__UINT" w "_TYPE__"; ctx["@T"] = ctx["@U"]; ctx["@W"] = w; ctx["@N"] = w / 8
  ctx["@MAX"] = "((" ctx["@S"] ")((" ctx["@U"] ")~(" ctx["@U"] ")0 >> 1))"
  ctx["@MIN"] = "((" ctx["@S"] ")((" ctx["@U"] ")1 << (" w " - 1)))"
  ctx["@UMAX"] = "((" ctx["@U"] ")~(" ctx["@U"] ")0)"
  if (w < 64) { ctx["@T2"] = "__INT" (2 * w) "_TYPE__"; ctx["@U2"] = "__UINT" (2 * w) "_TYPE__" }
}
function emit_t(id, ti, tagw,   b, par, ret, ia, tg, line, parts) {
  split(inst(T_body[ti], T_par[ti], T_ret[ti]), parts, "\001")
  b = parts[1]; par = parts[2]; ret = parts[3]
  tg = "c" id "_" T_tag[ti] "_" tagw
  if (index(b, "@IMM") > 0) {
    for (ia = 1; ia <= 2; ia++) { v = (ia == 1) ? 53 : 74
      put(cls, ret " " tg (ia == 1 ? "_ia" : "_ib") "(" par ") { " rep(b, "@IMM", v) " }") }
  } else put(cls, ret " " tg "(" par ") { " b " }")
}
function tmpl(id, nm,   lst, n, i, ti, w, ws, nw, j, c, ps, src, dst, tw) {
  lst = byname[nm]; if (lst == "") return 0
  n = split(lst, L, " ")
  for (i = 1; i <= n; i++) { ti = L[i]; ws = T_w[ti]
    if (ws == "I" || ws ~ /^[0-9 ]+$/) { if (ws == "I") ws = "8 16 32 64"; nw = split(ws, W, " "); for (j = 1; j <= nw; j++) { setint(W[j]); emit_t(id, ti, "w" W[j]) } }
    else if (ws == "W128") { delete ctx; ctx["@S"] = "__int128"; ctx["@U"] = "unsigned __int128"; ctx["@T"] = "unsigned __int128"; ctx["@W"] = 128; emit_t(id, ti, "w128") }
    else if (ws == "P") { delete ctx; ctx["@S"] = "__INTPTR_TYPE__"; ctx["@U"] = "__UINTPTR_TYPE__"; ctx["@T"] = "__UINTPTR_TYPE__"; ctx["@W"] = "(8 * __SIZEOF_POINTER__)"; emit_t(id, ti, "wp") }
    else if (ws == "O") { delete ctx; emit_t(id, ti, "o") }
    else if (ws ~ /^X /) { split(ws, W, " "); src = W[2]; dst = W[3]; delete ctx
      ctx["@A"] = "__INT" src "_TYPE__"; ctx["@AU"] = "__UINT" src "_TYPE__"; ctx["@B"] = "__INT" dst "_TYPE__"; ctx["@BU"] = "__UINT" dst "_TYPE__"; ctx["@W"] = src; emit_t(id, ti, "w" src "_" dst) }
    else if (ws == "F" || ws == "FI") {
      for (j = 1; j <= 2; j++) { delete ctx
        if (j == 1) { ctx["@FT"] = "float"; ctx["@FO"] = "double"; ctx["@FS"] = "__builtin_sqrtf"; ctx["@FA"] = "__builtin_fabsf"; ctx["@FM"] = "__builtin_fmaf"; ctx["@FR"] = "__builtin_fmodf"; tw = "f32"; ctx["@FIU"] = "__UINT32_TYPE__"; ctx["@FIS"] = "__INT32_TYPE__" }
        else { ctx["@FT"] = "double"; ctx["@FO"] = "float"; ctx["@FS"] = "__builtin_sqrt"; ctx["@FA"] = "__builtin_fabs"; ctx["@FM"] = "__builtin_fma"; ctx["@FR"] = "__builtin_fmod"; tw = "f64"; ctx["@FIU"] = "__UINT64_TYPE__"; ctx["@FIS"] = "__INT64_TYPE__" }
        if (ws == "F") emit_t(id, ti, tw)
        else for (c = 1; c <= 2; c++) { ctx["@FIU"] = "__UINT" (c == 1 ? 32 : 64) "_TYPE__"; ctx["@FIS"] = "__INT" (c == 1 ? 32 : 64) "_TYPE__"
          ctx["@FIUMAX"] = "((" ctx["@FIU"] ")~(" ctx["@FIU"] ")0)"; ctx["@FISMAX"] = "((" ctx["@FIS"] ")((" ctx["@FIU"] ")~(" ctx["@FIU"] ")0 >> 1))"; ctx["@FISMIN"] = "((" ctx["@FIS"] ")((" ctx["@FIU"] ")1 << (" (c == 1 ? 31 : 63) ")))"
          emit_t(id, ti, tw "_i" (c == 1 ? 32 : 64)) } } }
    else if (ws == "V") { for (j = 1; j <= 6; j++) { k = VK[j]; delete ctx; ctx["@ET"] = ET[k]; ctx["@VT"] = VN[k]; ctx["@NL"] = NLN[k]
        ls = ""; for (c = 0; c < NLN[k]; c++) ls = ls (c ? ", " : "") "a"; ctx["@LANES"] = ls
        sh = ""; for (c = 0; c < NLN[k]; c++) sh = sh (c ? ", " : "") ((c % 2) ? NLN[k] + int(c / 2) : int(c / 2)); ctx["@SHUF"] = sh
        emit_t(id, ti, k) } }
    else if (ws == "Y") { nw = split("8 16 32 64", W, " "); for (j = 1; j <= nw; j++) { setint(W[j]); emit_t(id, ti, "w" W[j]) }
        setint(64); ctx["@T"] = "__UINTPTR_TYPE__"; ctx["@U"] = "__UINTPTR_TYPE__"; ctx["@S"] = "__INTPTR_TYPE__"; emit_t(id, ti, "wp")
        delete ctx; ctx["@S"] = "__int128"; ctx["@U"] = "unsigned __int128"; ctx["@T"] = "unsigned __int128"; emit_t(id, ti, "w128") }
    else if (ws == "L") { delete ctx; emit_t(id, ti, "o") }
  }
  return 1
}
function numof(file, idx) { return ((file "|" idx) in rn) ? rn[file "|" idx] : -1 }
function atomic_row(id, nm,   p, op, w, ty, b, pr, ret) {
  split(nm, p, "."); op = p[2]; w = p[3]; sub(/^w/, "", w)
  ty = (w == "ptr") ? "__UINTPTR_TYPE__" : (w == "128") ? "unsigned __int128" : "__UINT" w "_TYPE__"
  ret = ty; pr = ty " *p, " ty " v"
  if (op == "load") { b = "return __atomic_load_n(p, __ATOMIC_SEQ_CST);"; pr = ty " *p" }
  else if (op == "store") { b = "__atomic_store_n(p, v, __ATOMIC_SEQ_CST);"; ret = "void" }
  else if (op == "xchg") b = "return __atomic_exchange_n(p, v, __ATOMIC_SEQ_CST);"
  else if (op == "cas") { b = "__atomic_compare_exchange_n(p, &v, d, 0, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST); return v;"; pr = ty " *p, " ty " v, " ty " d" }
  else if (op == "cas_weak") { b = "return __atomic_compare_exchange_n(p, &v, d, 1, __ATOMIC_SEQ_CST, __ATOMIC_RELAXED);"; pr = ty " *p, " ty " v, " ty " d"; ret = "int" }
  else if (op ~ /^fetch_[su]?(min|max)$/) { sty = (w == "ptr") ? "__INTPTR_TYPE__" : (w == "128") ? "__int128" : "__INT" w "_TYPE__"; cm = (op ~ /^fetch_u/) ? "" : "(" sty ")"; b = ty " o = __atomic_load_n(p, __ATOMIC_RELAXED); while (!__atomic_compare_exchange_n(p, &o, " cm "o " (op ~ /min$/ ? "<" : ">") " " cm "v ? o : v, 1, __ATOMIC_SEQ_CST, __ATOMIC_RELAXED)) ; return o;" }
  else { sub(/^fetch_/, "", op); b = "return __atomic_fetch_" op "(p, v, __ATOMIC_SEQ_CST);" }
  put(cls, ret " c" id "_atom(" pr ") { " b " }")
}
function stmac_rows(id, nm,   ns, s, e, tr, cs, k) {
  ns = 3 + id % 7
  tr = "{"
  for (s = 0; s < ns; s++) { tr = tr (s ? ", " : "") "{"; for (e = 0; e < 4; e++) tr = tr (e ? ", " : "") ((s * 7 + e * 3 + id) % ns); tr = tr "}" }
  tr = tr "}"
  put(cls, "int c" id "_dense(int st, int ev) { static const unsigned char t[" ns "][4] = " tr "; return t[(unsigned)st % " ns "][ev & 3]; }")
  cs = ""; for (s = 0; s < ns; s++) cs = cs "case " s ": return (ev & 1) ? " ((s + 1) % ns) " : " ((s + 2) % ns) "; "
  put(cls, "int c" id "_switch(int st, int ev) { switch (st) { " cs "default: return -1; } }")
  put(cls, "void c" id "_step(struct vM *m, int ev) { extern void (*vt_state_fn_" id "[" ns "])(struct vM *); m->st = (ev & 1) ? (m->st + 1) % " ns " : m->st; vt_state_fn_" id "[m->st](m); }")
}
function async_row(id, nm,   p, op, mode, b) {
  split(nm, p, "."); op = p[2]; mode = p[3]
  if (op == "state_alloc") { b = (mode == "inline") ? "static char buf[64]; (void)n; return buf;" : (mode == "heap") ? "extern void *vt_heap_alloc(unsigned long); return vt_heap_alloc(n);" : "extern void *vt_pool_take(unsigned long); return vt_pool_take(n);"
    put(cls, "void *c" id "_a(unsigned long n) { " b " }"); return }
  if (op == "state_init") b = "f->st = 0; f->v = v; f->k = 0; " (mode == "inline" ? "f->mem = f;" : mode == "heap" ? "extern void *vt_heap_alloc(unsigned long); f->mem = vt_heap_alloc(64);" : "extern void *vt_pool_take(unsigned long); f->mem = vt_pool_take(64);") " return 0;"
  else if (op == "suspend") b = "f->v = v; f->st = 1; return 1;"
  else if (op == "resume") b = "if (f->st != 1) return -1; f->st = 2; return f->k ? f->k(f, v) : v;"
  else if (op == "poll") b = "switch (f->st) { case 1: return 0; case 2: return f->v; default: return -1; }"
  else if (op == "complete") b = "f->v = v; f->st = 3; __atomic_thread_fence(__ATOMIC_RELEASE); return 0;"
  else if (op == "drop") b = (mode == "inline" ? "f->st = -1; return 0;" : mode == "heap" ? "extern void vt_heap_free(void *); vt_heap_free(f->mem); f->mem = 0; return 0;" : "extern void vt_pool_give(void *); vt_pool_give(f->mem); f->mem = 0; return 0;")
  else if (op == "cancel") b = "f->st = -1; f->k = 0; return __atomic_exchange_n(&f->v, 0, __ATOMIC_ACQ_REL);"
  else if (op == "yield" || op == "park") b = "f->st = 1; __atomic_store_n(&f->v, v, __ATOMIC_RELEASE); return (long)f->k;"
  else if (op == "wake" || op == "unpark") b = "return __atomic_fetch_or(&f->v, 1, __ATOMIC_ACQ_REL) & 1;"
  else b = "extern long vt_async_" op "_" mode "(struct vF *, long); return vt_async_" op "_" mode "(f, v);"
  put(cls, "long c" id "_a(struct vF *f, long v) { " b " }")
}
function dispatch_rows(id, nm,   p, op, kind, th, b, par) {
  split(nm, p, "."); op = p[2]; kind = p[3]; th = (kind == "thin")
  if (th) par = "struct vO *o, long a"; else par = "void *d, void **vt, long a"
  if (th) pre = "void *d = o; void **vt = o->vt; "; else pre = ""
  if (op == "vtable_load") { put(cls, "void *c" id "_d(" (th ? "struct vO *o" : "void **vt") ") { return " (th ? "o->vt" : "vt") "[" (id % 4) "]; }"); return }
  if (op == "vtable_call") b = "return ((long (*)(void *, long))vt[5])(d, a);"
  else if (op == "dyn_cast") b = "return vt[0] == (void *)" id " ? (long)d : 0;"
  else if (op == "upcast") b = "return (long)d + (long)vt[1];"
  else if (op == "downcast") b = "return vt[0] == (void *)" id " ? (long)d - (long)vt[1] : 0;"
  else if (op == "type_id") b = "return (long)vt[0] ^ a;"
  else if (op == "drop_glue") b = "((void (*)(void *))vt[2])(d); return 0;"
  else if (op == "size_of_val") b = "return (long)vt[3] * a;"
  else b = "return ((long)d & ((long)vt[4] - 1)) + a;"
  put(cls, "long c" id "_d(" par ") { " pre b " }")
}
function closure_rows(id, nm,   p, op, mode, b) {
  split(nm, p, "."); op = p[2]; mode = p[3]
  if (op == "create") b = "c->fn = (long (*)(void *, long))" (mode == "inline" ? "0" : "vt_closure_body") "; c->env = " (mode == "inline" ? "c->cap" : "vt_closure_env") "; c->cap[0] = a; return 0;"
  else if (op == "call_fn") b = "return c->fn(c->env, a);"
  else if (op == "call_mut") b = "c->cap[1] += a; return c->fn(c->env, c->cap[1]);"
  else if (op == "call_once") b = "long r = c->fn(c->env, a); " (mode == "inline" ? "c->fn = 0;" : "vt_closure_free(c->env);") " return r;"
  else if (op == "env_capture_ref") b = "c->env = &c->cap[2]; c->cap[2] = a; return (long)c->env;"
  else if (op == "env_capture_move") b = "c->cap[2] = a; c->cap[3] = a ^ 1; c->env = c->cap; return 0;"
  else if (op == "env_drop") b = (mode == "inline" ? "c->cap[0] = c->cap[1] = c->cap[2] = c->cap[3] = 0; return a;" : "vt_closure_free(c->env); c->env = 0; return a;")
  else if (op == "env_size") b = "return sizeof(c->cap) * " (mode == "inline" ? 1 : 2) " + a;"
  else b = "return (long)c->fn + a;"
  put(cls, "extern long vt_closure_body(void *, long); extern void *vt_closure_env; extern void vt_closure_free(void *);\n" "long c" id "_c(struct vC *c, long a) { " b " }")
}
function abi_row(id, nm,   p, role, ty, mode, ct, use, par, ret, b, pre, i) {
  split(nm, p, "."); role = p[1]; ty = p[2]; mode = p[3]
  if (role == "abi_frame") {
    if (ty == "unwind_info") b = "static void cl(int *p) { (void)p; } long c" id "_f(long a) { int x __attribute__((cleanup(cl))) = (int)a; return x + a; }"
    else if (ty == "tls_base") b = "extern __thread long vt_tls_probe; long c" id "_f(long a) { return vt_tls_probe + a; }"
    else if (ty == "tail_call" || ty == "sibling_call") b = "extern long vt_callee_t(long); long c" id "_f(long a) { return vt_callee_t(a + 1); }"
    else if (ty == "stack_probe") b = "extern void vt_sink(void *); long c" id "_f(long a) { char b[16384]; vt_sink(b); return b[a & 8191]; }"
    else if (ty == "stack_align") b = "extern void vt_sink(void *); long c" id "_f(long a) { _Alignas(64) char b[64]; vt_sink(b); return b[a & 63]; }"
    else b = "extern void vt_sink(void *); long c" id "_f(long a) { char b[256]; vt_sink(b); return b[a & 255] + a; }"
    put(cls, b); return }
  if (ty == "integer") { ct = "long"; use = "x" } else if (ty == "float") { ct = "double"; use = "(long)x" } else if (ty == "pointer") { ct = "void *"; use = "(long)x" }
  else if (ty == "small_struct") { ct = "struct vAs"; use = "x.a + x.b" } else if (ty == "large_struct") { ct = "struct vAl"; use = "x.a[0] + x.a[7]" }
  else if (ty == "vector") { ct = "v4i32"; use = "x[0] + x[3]" } else if (ty == "slice") { ct = "struct vAp"; use = "(long)x.p + x.n" }
  else if (ty == "fat_pointer") { ct = "struct vAp"; use = "(long)x.p + x.n" } else if (ty == "enum") { ct = "enum vAe"; use = "(long)x" }
  else if (ty == "closure") { ct = "struct vAp"; use = "(long)x.p + x.n" } else if (ty == "array") { ct = "long *"; use = "x[0] + x[3]" }
  else if (ty == "secret") { ct = "struct vAk"; use = "x.k[0] + x.k[31]" } else if (ty == "handle") { ct = "unsigned"; use = "(long)x" }
  else if (ty == "tuple") { ct = "struct vAt"; use = "x.a + (long)x.b + x.c" } else if (ty == "void" || ty == "never") { ct = "long"; use = "x" } else { ct = "long"; use = "x" }
  pre = ""
  if (role == "abi_arg") {
    if (ty == "varargs") { put(cls, pre "long c" id "_a(long n, ...) { __builtin_va_list ap; __builtin_va_start(ap, n); long s = 0; while (n-- > 0) s += __builtin_va_arg(ap, long); double d = __builtin_va_arg(ap, double); __builtin_va_end(ap); return s + (long)d; }"); return }
    if (mode == "register") par = ct " x"
    else if (mode == "stack") par = "long a0, long a1, long a2, long a3, long a4, long a5, long a6, long a7, long a8, long a9, double d0, double d1, double d2, double d3, double d4, double d5, double d6, double d7, double d8, " ct " x"
    else if (mode == "hidden_pointer") par = ct " *px"
    else par = "long lo, long hi"
    if (mode == "hidden_pointer") b = "{ " ct " x = *px; return " use "; }"; else if (mode == "split") b = "{ return lo ^ hi; }"; else b = "{ return " use "; }"
    put(cls, pre "long c" id "_a(" par ") " b); return }
  # abi_ret
  if (ty == "void") b = "void c" id "_r(long a, long b) { extern long vt_sink_l(long); vt_sink_l(a + b); }"
  else if (ty == "never") b = "extern void vt_abort(long) __attribute__((noreturn)); void c" id "_r(long a, long b) __attribute__((noreturn)); void c" id "_r(long a, long b) { vt_abort(a + b); }"
  else if (mode == "hidden_pointer" || mode == "stack") b = (ty == "large_struct" || mode == "hidden_pointer" ? "struct vAl" : "struct vAl") " c" id "_r(long a, long b) { struct vAl r; for (int i = 0; i < 8; i++) r.a[i] = a + i * b; return r; }"
  else if (mode == "split") b = "struct vAp c" id "_r(long a, long b) { struct vAp r; r.p = (void *)a; r.n = b; return r; }"
  else { rt = (ty == "integer" || ty == "enum" || ty == "handle") ? "long" : (ty == "float") ? "double" : (ty == "pointer") ? "void *" : (ty == "vector") ? "v4i32" : (ty == "small_struct") ? "struct vAs" : (ty == "large_struct") ? "struct vAl" : "struct vAt"
    if (rt == "long") bb = "return a + b;"; else if (rt == "double") bb = "return (double)a * b;"; else if (rt == "void *") bb = "return (void *)(a + b);"; else if (rt == "v4i32") bb = "return (v4i32){(int)a, (int)b, 3, 4};"; else if (rt == "struct vAs") bb = "struct vAs r = {(int)a, (int)b}; return r;"; else if (rt == "struct vAl") bb = "struct vAl r; for (int i = 0; i < 8; i++) r.a[i] = a + i * b; return r;"; else bb = "struct vAt r = {a, 1.5, (int)b}; return r;"
    b = rt " c" id "_r(long a, long b) { " bb " }" }
  put(cls, pre b)
}
function kind_rows(id, kd, nm, src,   lst, n, i, ki, first, ok, p, sym, par, b, ret, tag, ia, dsz, w, m, nmn, num) {
  lst = kbykind[kd]; if (lst == "") return 0
  n = split(lst, L, " "); first = ""
  sym = "r" id "_" sanit(nm); if (length(sym) > 60) sym = substr(sym, 1, 60)
  for (i = 1; i <= n; i++) { ki = L[i]
    if (first == "") { if (nm ~ K_re[ki]) first = K_re[ki]; else continue }
    else if (K_re[ki] != first) break
    b = K_body[ki]; par = K_par[ki]; ret = K_ret[ki]; tag = K_tag[ki]
    if (b ~ /^AUTO/) { if (kd == "intrinsic") atomic_row(id, nm); continue }
    if (ret ~ /^@/) continue
    b = rep(b, "@SYM", sym); b = rep(b, "@ID", id); b = rep(b, "@CODE", id % 256)
    par = rep(par, "@SYM", sym)
    if (kd == "dtype") { w = nm; dsz = 16
      if (match(nm, /[0-9]+k?/)) { m = substr(nm, RSTART, RLENGTH); dsz = (m ~ /k$/) ? (m + 0) * 128 : (m + 0) / 8; if (nm ~ /^cmplx/) dsz *= 2; if (dsz < 1) dsz = 1 }
      else if (nm == "bool" || nm == "byte" || nm == "char8") dsz = 1; else if (nm == "char" || nm == "char32") dsz = 4
      put(cls, "struct vD" id " { char b[" dsz "]; };\n" ret " c" id "_" tag "(" rep(par, "struct vD", "struct vD" id) ") { " rep(b, "struct vD", "struct vD" id) " }"); continue }
    if (b ~ /@AO/) { ao = "__ATOMIC_SEQ_CST"; af = "__ATOMIC_SEQ_CST"
      if (nm ~ /relaxed/) { ao = "__ATOMIC_RELAXED"; af = "__ATOMIC_RELAXED" } else if (nm ~ /consume|acquire/) { ao = "__ATOMIC_ACQUIRE"; af = "__ATOMIC_ACQUIRE" } else if (nm ~ /^release/) { ao = "__ATOMIC_RELEASE"; af = "__ATOMIC_RELAXED" } else if (nm ~ /acq_rel/) { ao = "__ATOMIC_ACQ_REL"; af = "__ATOMIC_ACQUIRE" }
      if (nm ~ /^failure_/) { ao = "__ATOMIC_SEQ_CST"; af = (nm ~ /relaxed/ ? "__ATOMIC_RELAXED" : nm ~ /acquire/ ? "__ATOMIC_ACQUIRE" : "__ATOMIC_SEQ_CST") }
      if (ao == "__ATOMIC_RELEASE" && tag == "ld") ao = "__ATOMIC_SEQ_CST"
      if (ao == "__ATOMIC_ACQUIRE" && tag == "st") ao = "__ATOMIC_SEQ_CST"
      b = rep(b, "@AO", ao); b = rep(b, "@AF", af) }
    if (kd == "async" || kd == "trait_closure_generic") { }
    put(cls, ret " c" id "_" tag "(" par ") { " b " }")
  }
  return (first != "")
}
function expand_row(id, nm,   p, n, key, var, g, w, ctx2, ret, par, b, guard, i, k, ks, nks, j, t, sz, e, es, lanes, wet, m) {
  n = split(nm, p, ".")
  if (n == 1) { key = nm; var = "" }
  else if (p[1] == "float_env") { key = "float_env"; var = p[3] }
  else if (p[1] == "simd_width") { key = "simd_width." (p[3] ~ /^full/ ? "full" : p[3] ~ /^split/ ? "split" : "scalar"); var = p[2] }
  else { key = p[1] "." p[2]; var = p[3] }
  if (!(key in X_ret)) return 0
  delete ctx; guard = ""
  g = p[1]
  if (g == "float") {
    if (var == "f16") { ctx["@FT"] = "_Float16"; ctx["@FW"] = "float"; w = 16 } else if (var == "bf16") { ctx["@FT"] = "__bf16"; ctx["@FW"] = "float"; w = 16 }
    else if (var == "f32") { ctx["@FT"] = "float"; ctx["@FW"] = "double"; w = 32 } else if (var == "f64") { ctx["@FT"] = "double"; ctx["@FW"] = "long double"; w = 64 }
    else if (var == "f80") { ctx["@FT"] = "long double"; ctx["@FW"] = "long double"; w = 128; guard = "defined(__x86_64__) || defined(__i386__)" }
    else { ctx["@FT"] = "__float128"; ctx["@FW"] = "__float128"; w = 128; guard = "defined(__x86_64__) || defined(__i386__) || defined(__powerpc64__)" }
    if (w == 128) { ctx["@FIU"] = "unsigned __int128"; ctx["@FIS"] = "__int128" } else { ctx["@FIU"] = "__UINT" w "_TYPE__"; ctx["@FIS"] = "__INT" w "_TYPE__" }
    ctx["@UMAXV"] = "((" ctx["@FIU"] ")~(" ctx["@FIU"] ")0)"; ctx["@IMAXS"] = "((" ctx["@FIS"] ")((" ctx["@FIU"] ")~(" ctx["@FIU"] ")0 >> 1))"; ctx["@IMINS"] = "((" ctx["@FIS"] ")((" ctx["@FIU"] ")1 << " (w - 1) "))"
  } else if (g == "float_env") ctx["@K"] = sanitx(p[2])
  else if (g == "simd") {
    if (var ~ /^i/) { w = substr(var, 2) + 0; ctx["@ET"] = "__INT" w "_TYPE__"; ues = "__UINT" w "_TYPE__"; wet = (w == 64) ? "__int128" : "__INT" (2 * w) "_TYPE__" }
    else if (var == "f16") { w = 16; ctx["@ET"] = "_Float16"; ues = "__UINT16_TYPE__"; wet = "float" } else if (var == "f32") { w = 32; ctx["@ET"] = "float"; ues = "__UINT32_TYPE__"; wet = "double" } else { w = 64; ctx["@ET"] = "double"; ues = "__UINT64_TYPE__"; wet = "long double" }
    lanes = 128 / w; ctx["@UET"] = ues
    ctx["@VT"] = ctx["@ET"] " __attribute__((vector_size(16)))"; ctx["@UVT"] = ues " __attribute__((vector_size(16)))"; ctx["@WV"] = wet " __attribute__((vector_size(16)))"
    ctx["@NL"] = lanes; ctx["@EW"] = w; sh = ""; for (i = 0; i < lanes; i++) sh = sh (i ? ", " : "") ((i % 2) ? lanes + int(i / 2) : int(i / 2)); ctx["@SHUF"] = sh
  } else if (g == "simd_width") {
    if (var == "v64") sz = 8; else if (var == "v128") sz = 16; else if (var == "v256") sz = 32; else if (var == "v512") sz = 64; else return 0
    ctx["@WT"] = "int __attribute__((vector_size(" sz ")))"; ctx["@NL"] = sz / 4
  } else if (g == "mem") { ctx["@N"] = (var == "byte") ? 1 : (var == "small") ? 16 : (var == "block") ? 256 : 4096 }
  else if (g == "multiword") { w = substr(var, 2) + 0; ctx["@L"] = w / 32 }
  else if (var ~ /^w[0-9]+$/ || var == "bytes") {
    w = (var == "bytes") ? 8 : substr(var, 2) + 0
    if (w == 128) { ctx["@S"] = "__int128"; ctx["@U"] = "unsigned __int128"; ctx["@T"] = ctx["@U"] } else { ctx["@S"] = "__INT" w "_TYPE__"; ctx["@U"] = "__UINT" w "_TYPE__"; ctx["@T"] = ctx["@U"] }
    ctx["@W"] = w
    if (w == 64) ctx["@U2"] = "unsigned __int128"; else if (w < 64) ctx["@U2"] = "__UINT" (2 * w) "_TYPE__"
    ctx["@MAX"] = "((" ctx["@S"] ")((" ctx["@U"] ")~(" ctx["@U"] ")0 >> 1))"; ctx["@MIN"] = "((" ctx["@S"] ")((" ctx["@U"] ")1 << (" w " - 1)))"; ctx["@UMAX"] = "((" ctx["@U"] ")~(" ctx["@U"] ")0)"
  }
  ret = X_ret[key]; par = X_par[key]; b = X_body[key]
  t = ret "\001" par "\001" b
  nks = 0; for (k in ctx) ks[++nks] = k
  for (i = 2; i <= nks; i++) { e = ks[i]; for (j = i - 1; j >= 1 && length(ks[j]) < length(e); j--) ks[j + 1] = ks[j]; ks[j + 1] = e }
  for (i = 1; i <= nks; i++) t = rep(t, ks[i], ctx[ks[i]])
  split(t, parts, "\001")
  line = parts[1] " c" id "_x(" parts[2] ") { " parts[3] " }"
  if (guard != "") line = "#if " guard "\n" line "\n#endif"
  put(cls, line)
  return 1
}
function sanitx(s) { gsub(/[^A-Za-z0-9]/, "_", s); return s }
function row(id, kd, nm, src, shape,   ok, p) {
  cls = kd
  if (kd == "vbf_op") {
    cls = "vbf_op"
    if (shape == "ctl") return
    ok = tmpl(id, nm)
    if (!ok) { put(cls, "long c" id "_hook(long a, long b) { extern long vt_vbf_" sanit(nm) "(long, long); return vt_vbf_" sanit(nm) "(a, b); }") }
    return
  }
  if (kd == "stmac") { stmac_rows(id, nm); return }
  if (kd == "async" && nm ~ /^async\.[a-z_]+\.(inline|heap|pooled)$/) { async_row(id, nm); return }
  if (kd == "trait_closure_generic" && nm ~ /^dispatch\./) { dispatch_rows(id, nm); return }
  if (kd == "trait_closure_generic" && nm ~ /^closure\./) { closure_rows(id, nm); return }
  if (kd == "abi_rule") { abi_row(id, nm); return }
  if (kd == "intrinsic" && nm ~ /^atomic\.[a-z_]+\.w(8|16|32|64|128|ptr)$/) { atomic_row(id, nm); return }
  if (kd == "interrupt") { split(src, p, ":"); num = numof("interrupts", p[3])
    put(cls, "extern void vt_isr_dispatch(long, long); void c" id "_entry(long frame) { vt_isr_dispatch(" (num < 0 ? id % 256 : num) ", frame); }")
    put(cls, "extern void (*vt_vector_table[256])(void); void c" id "_install(void (*h)(void)) { vt_vector_table[" ((num < 0 ? id : num) % 256) "] = h; }"); return }
  if (kd == "signal") { split(src, p, ":"); num = numof("signals", p[3]); if (num < 0) num = id % 64
    put(cls, "extern long vt_sys_kill(long, long); long c" id "_raise(long pid) { return vt_sys_kill(pid, " num "); }")
    put(cls, "extern void (*vt_sig_handlers[65])(long); void c" id "_deliver(long sig) { if (sig == " num ") vt_sig_handlers[" num "](sig); }"); return }
  if (kd == "error_hook") { split(src, p, ":"); num = numof("errors", p[3]); if (num < 0) num = id % 4096
    put(cls, "long c" id "_code(void) { return " num "; }")
    put(cls, "long c" id "_map(long e) { return e == " num " ? " (id % 97) " : -1; }"); return }
  if (kd == "container") return
  if (kd == "syscall_class" && nm ~ /^sys_family\./) { split(nm, p, "."); put(cls, "extern long vt_sys_" sanit(p[2]) "(long, long, long); long c" id "_call(long a, long b, long c) { return vt_sys_" sanit(p[2]) "(a, b, c); }"); return }
  if ((kd == "float_op" || kd == "simd_op" || kd == "crypto_op" || kd == "system_op") && nm !~ /^insgrp_/) { if (!expand_row(id, nm)) put(cls, "long c" id "_hook(long a, long b) { extern long vt_x_" id "(long, long); return vt_x_" id "(a, b); }"); return }
  if (kd == "syscall_class" || kd == "float_op" || kd == "simd_op" || kd == "crypto_op" || kd == "system_op") return
  if (!kind_rows(id, kd, nm, src)) put(cls, "long c" id "_hook(long a, long b) { extern long vt_x_" id "(long, long); return vt_x_" id "(a, b); }")
}
!/^#/ && NF >= 9 { row($1, $2, $3, $4, $6) }
END { f = tpl "/combos.table"; cls = "combo"
  while ((getline l < f) > 0) { if (l ~ /^#/ || l == "") continue; n = split(l, q, " :: "); body = q[3]; for (i = 4; i <= n; i++) body = body " :: " q[i]
    nm = "k_" q[1] "_" q[2]; body = rep(body, "@K", nm); gsub(/\\n/, "\n", body); put("combo", body) } }
END {
  for (i = 1; i <= nfile; i++) { fl = files[i]; f = out "/" fl ".c"
    printf "%s", hdr() > f
    printf "typedef __INT32_TYPE__ v4i32 __attribute__((vector_size(16))); typedef __INT8_TYPE__ v16i8 __attribute__((vector_size(16))); typedef __INT16_TYPE__ v8i16 __attribute__((vector_size(16))); typedef __INT64_TYPE__ v2i64 __attribute__((vector_size(16))); typedef float v4f32 __attribute__((vector_size(16))); typedef double v2f64 __attribute__((vector_size(16)));\n/* functions */\n" >> f
    printf "%s", buf[fl] >> f; close(f) }
  print nfile " files" > "/dev/stderr"
}
