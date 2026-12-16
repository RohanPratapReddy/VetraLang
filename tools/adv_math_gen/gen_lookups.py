#!/usr/bin/env python3
"""Generate full grad-parity + docs/adv-math-calc lookup packages under vetra/vdk/tools/vetrac/lookups/math/."""

import argparse
import glob
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_adv_math as gam
import lk_format as lk

REPO_ROOT = gam.REPO_ROOT
DOCS_ROOT = os.path.join(REPO_ROOT, "docs/adv-math-calc")
ADV_MATH_ROOT = gam.ADV_MATH_ROOT
VLIB_MATH_ROOT = gam.VLIB_MATH_ROOT
LOOKUPS_MATH_ROOT = gam.LOOKUPS_MATH_ROOT

FNV_OFFSET = 14695981039346656037
FNV_PRIME = 1099511628211
HASH_SEED = 2654435761
MASK64 = 0xFFFFFFFFFFFFFFFF


def fnv1a_64(s: str, seed: int = HASH_SEED) -> int:
    h = (FNV_OFFSET ^ seed) & MASK64
    for b in s.encode("utf-8"):
        h = ((h ^ b) * FNV_PRIME) & MASK64
    return h


ROW_NUMBERS = [("rkk", "uint8"), ("rfi", "uint32"), ("rdi", "uint32"), ("rpn", "uint32"), ("rhd", "uint32"),
               ("rnx", "uint32"), ("xkk", "uint8"), ("xfi", "uint32"), ("xdi", "uint32"), ("xpn", "uint32"),
               ("xhd", "uint32"), ("xnx", "uint32")]
ROW_TEXTS = ["pnt", "hdt"]
SYMBOL_NUMBERS = [("sykind", "uint8"), ("syar", "int32"), ("syline", "uint32"), ("unid", "uint32")]
SYMBOL_TEXTS = ["synm", "sycn", "sysrc", "syown"]
LINK_NUMBERS = [(n, "uint32") for n in ["rlooff", "rlosym", "rldoff", "rldsym", "xlooff", "xlosym", "xldoff", "xldsym",
                                       "rrvoff", "rrvent", "xrvoff", "xrvent", "cnoff", "cnsym", "hdoff", "hdent"]]
HASH_NUMBERS = [(t + part, "uint64" if part[1] == "k" else "uint32")
                for t in ["e", "h", "c"] for part in ["kk1", "kr1", "kk2", "kr2"]]
# files of earlier forms, removed once the present files are written
OLD_FILES = re.compile(r"^(ix\d+|ia|sy_t)\.vtra$")


def read_core(look_dir, slug):
    """Every table already in a lookup package, joined over its numbered parts, keyed by short name."""
    paths = [p for p in glob.glob(os.path.join(look_dir, "*.vtra"))
             if OLD_FILES.match(os.path.basename(p)) or os.path.basename(p) in ("rows.vtra", "symbols.vtra", "links.vtra", "hashes.vtra")]
    parts = {}
    for name, values in lk.read_tables(paths).items():
        if name.endswith("_text"):
            base, index = name[len(slug) + 1:-5], 0
        else:
            base = re.sub(r"^(?:.*?_)?A_(?=[a-z])", "", name)
            index = 0
            numbered = re.match(r"^(.*)_(\d+)$", base)
            if numbered:
                base, index = numbered.group(1), int(numbered.group(2))
        parts.setdefault(base, {})[index] = values
    core = {}
    for base, chunks in parts.items():
        assert sorted(chunks) == list(range(len(chunks))), f"missing part of {base} in {look_dir}"
        core[base] = [v for i in range(len(chunks)) for v in chunks[i]]
    return core


def read_constants(look_dir, upper):
    """The scalar constants of the accessor file, keyed without the package prefix."""
    found = {}
    for base in ("ia.vtra", "access.vtra"):
        path = os.path.join(look_dir, base)
        if os.path.exists(path):
            with open(path, encoding="utf-8") as handle:
                for m in re.finditer(r"^\$const: uint(?:32|64) (\w+) <- (\d+);", handle.read(), re.M):
                    name = m.group(1)
                    if name.startswith(upper + "_"):
                        name = name[len(upper) + 1:]
                    found[name] = int(m.group(2))
    return found


def parse_bd_symbols(bd_path):
    """Return set of canon names implemented (non-extern) vs extern in bd.vtra."""
    txt = open(bd_path).read()
    # a helper nothing implements answers not-a-number and nothing else
    externs = set(re.findall(r'\$fn:\s*gs_([a-z0-9_]+)_\d+\([^)]*\)\s*->\s*float64\s*\{\s*\$ret 0\.0 / 0\.0;\s*\}', txt))
    all_gs = set(re.findall(r'\$fn:\s*gs_([a-z0-9_]+)_\d+\(', txt))
    impl = all_gs - externs
    return impl, externs


def extract_expr_symbols(expr_text):
    """Extract (identifiers, call_names_with_arity) from an expression string."""
    if not expr_text:
        return []
    syms = []
    seen = set()
    # Function calls: name(
    for m in re.finditer(r"\b([a-zA-Z_][a-zA-Z0-9_]*)\s*\(", expr_text):
        nm = m.group(1)
        low = nm.lower()
        canon = gam.FUNC_ALIASES.get(low, low)
        if canon not in seen:
            seen.add(canon)
            syms.append((nm, canon, 1))
    return syms


def parse_docs_catalog(rel_dir):
    """Parse main catalog .md under docs/adv-math-calc/<rel_dir>/ for taxonomy tree + doc-only entries."""
    ddir = os.path.join(DOCS_ROOT, rel_dir)
    if not os.path.isdir(ddir):
        return [], []
    md_files = sorted(
        f for f in glob.glob(f"{ddir}/*.md")
        if not f.endswith("-tree-container.md") and not f.endswith("-shadow-tree-engine.md")
    )
    if not md_files:
        return [], []

    # Taxonomy nodes: (parent, kind, lo, hi, name)
    # kind: 0=Root, 1=Part, 2=Chapter, 3=Group
    nodes = [[0, 0, 0, 0, rel_dir]]  # index 0 = Root
    cur_part = 0
    cur_chap = 0
    cur_grp = 0

    doc_extras = []  # (title, body, grp_idx, line_no)
    leaf_idx = 0

    for md_path in md_files:
        lines = open(md_path, errors="replace").read().splitlines()
        in_table = False
        for line_no, raw in enumerate(lines, 1):
            line = raw.strip()
            if not line:
                in_table = False
                continue
            # Part banner: ==== PART ====
            m_part = re.match(r"^={3,}\s*(.+?)\s*={3,}$", line)
            if m_part:
                pname = m_part.group(1).strip()
                cur_part = len(nodes)
                nodes.append([0, 1, leaf_idx, leaf_idx, pname])
                cur_chap = cur_part
                cur_grp = cur_part
                in_table = False
                continue
            # Chapter heading: ## ... or ### ... or "Foo Table:"
            m_chap = re.match(r"^#{1,4}\s+(.+)$", line)
            if m_chap:
                cname = m_chap.group(1).strip()
                parent = cur_part if cur_part > 0 else 0
                cur_chap = len(nodes)
                nodes.append([parent, 2, leaf_idx, leaf_idx, cname])
                cur_grp = cur_chap
                in_table = False
                continue
            if line.endswith("Table:") and len(line) < 80:
                cname = line[:-1].strip()
                parent = cur_part if cur_part > 0 else 0
                cur_chap = len(nodes)
                nodes.append([parent, 2, leaf_idx, leaf_idx, cname])
                cur_grp = cur_chap
                continue
            # Table row
            if line.startswith("|") and line.endswith("|"):
                cells = [c.strip() for c in line.strip("|").split("|")]
                if all(re.match(r"^[-:]+$", c) or not c for c in cells):
                    in_table = True
                    continue
                if not in_table:
                    in_table = True
                    continue
                # Group header row: | **Group** | |
                if len(cells) >= 1 and cells[0].startswith("**") and cells[0].endswith("**") and (len(cells) < 2 or not cells[1]):
                    gname = cells[0].strip("* ").strip()
                    parent = cur_chap if cur_chap > 0 else cur_part
                    cur_grp = len(nodes)
                    nodes.append([parent, 3, leaf_idx, leaf_idx, gname])
                else:
                    leaf_idx += 1
                    for anc in {cur_grp, cur_chap, cur_part, 0}:
                        nodes[anc][3] = leaf_idx
                continue
            # Prose / theorem line outside table: Name: body (not Scope:)
            in_table = False
            if ":" in line and not line.startswith("Scope:") and not line.startswith("- ") and not line.startswith("* "):
                title, body = line.split(":", 1)
                title = title.strip()
                body = body.strip()
                if 2 <= len(title) <= 100 and body:
                    doc_extras.append((title, body, cur_grp, line_no))

    # Fix up Root hi
    nodes[0][3] = leaf_idx
    return nodes, doc_extras


def build_double_hash(pairs, mask_min=16):
    """Build power-of-2 open-addressing double-hash table: key64 -> val32 (0 = empty)."""
    n = max(1, len(pairs))
    cap = mask_min
    while cap < n * 2:
        cap *= 2
    mask = cap - 1
    k1 = [0] * cap
    v1 = [0] * cap
    k2 = [0] * cap
    v2 = [0] * cap
    for h64, val32 in pairs:
        if val32 == 0:
            continue
        slot = h64 & mask
        placed = False
        for _ in range(cap):
            if v1[slot] == 0:
                k1[slot] = h64
                v1[slot] = val32
                placed = True
                break
            if k1[slot] == h64:
                placed = True
                break
            if v2[slot] == 0:
                k2[slot] = h64
                v2[slot] = val32
                placed = True
                break
            if k2[slot] == h64:
                placed = True
                break
            slot = (slot + 1) & mask
        assert placed, "Hash table full"
    return mask, k1, v1, k2, v2


def write_tables(look_dir, rel_dir, slug, upper, core):
    """rows, symbols, links and hashes; returns the accessor source for every table written."""
    accessors = []

    def numbers(handle, table):
        for name, kind in table:
            values = core[name] or [0]
            lk.write_numbers(handle, kind, f"{upper}_A_{name}", values, 8 if kind == "uint64" else 16)
            accessors.append(lk.number_accessor(f"{slug}_a_{name}", kind, f"{upper}_A_{name}", len(values),
                                                "-1" if name == "syar" else "0"))

    def texts(handle, names):
        for name in names:
            values = core[name] or [""]
            lk.write_text_table(handle, f"{slug}_{name}_text", values)
            accessors.append(lk.text_accessor(f"{slug}_a_{name}", f"{slug}_{name}_text", len(values)))

    for title, number_table, text_names in [("rows", ROW_NUMBERS, ROW_TEXTS), ("symbols", SYMBOL_NUMBERS, SYMBOL_TEXTS),
                                            ("links", LINK_NUMBERS, []), ("hashes", HASH_NUMBERS, [])]:
        def body(handle, number_table=number_table, text_names=text_names):
            numbers(handle, number_table)
            texts(handle, text_names)
        lk.write_file(os.path.join(look_dir, title + ".vtra"), f"{title} ({rel_dir})", body)
    return accessors


def remove_old_files(look_dir):
    for name in sorted(os.listdir(look_dir)):
        if OLD_FILES.match(name):
            os.remove(os.path.join(look_dir, name))


def write_kinds(look_dir, rel_dir, pascal, with_tree):
    def body(handle):
        handle.write(f"""# symbol kinds of the sykind table: operator, builtin, implemented, planned, draft, missing
$enum: {pascal}SymKind : uint8 {{
    Operator <- 0,
    Builtin <- 1,
    Impl <- 2,
    Planned <- 3,
    Draft <- 4,
    Missing <- 5
}}
""")
        if with_tree:
            handle.write(f"""
$enum: {pascal}TreeKind : uint8 {{
    Root <- 0,
    Part <- 1,
    Chapter <- 2,
    Group <- 3
}}
""")
    lk.write_file(os.path.join(look_dir, "kinds.vtra"), f"kinds ({rel_dir})", body)


def generate_grad_package():
    """The derivative catalog lookups have no generator for their contents: the tables themselves are the source."""
    rel_dir, slug, pascal, upper = "calculus/grad", "grad", "Grad", "GRAD"
    look_dir = os.path.join(LOOKUPS_MATH_ROOT, rel_dir)
    core = read_core(look_dir, slug)
    constants = read_constants(look_dir, upper)
    write_kinds(look_dir, rel_dir, pascal, False)
    accessors = write_tables(look_dir, rel_dir, slug, upper, core)

    def body(handle):
        handle.write("".join(accessors))
        handle.write("\n")
        for name in sorted(constants):
            kind = "uint64" if name.endswith(("_MASK", "_SEED")) else "uint32"
            handle.write(f"$const: {kind} {upper}_{name} <- {constants[name]};\n")
    lk.write_file(os.path.join(look_dir, "access.vtra"), f"access ({rel_dir})", body,
                  ["./rows", "./symbols", "./links", "./hashes"])
    lk.write_file(os.path.join(look_dir, "vpi.vtra"), f"vpi ({rel_dir}): derivative catalog tables and their accessors",
                  lambda handle: None, ["./kinds", "./access"])
    remove_old_files(look_dir)


def generate_lookup_package(rel_dir, xlsx_path):
    slug, pascal, upper = gam.make_pkg_names(gam.SLUG_MAP[rel_dir])
    look_dir = os.path.join(LOOKUPS_MATH_ROOT, rel_dir)
    bd_path = os.path.join(VLIB_MATH_ROOT, rel_dir, "bd.vtra")

    core = read_core(look_dir, slug)
    impl_syms, ext_syms = parse_bd_symbols(bd_path)
    rules_rows, expr_rows = gam.read_xlsx(xlsx_path)

    # Duplicate chains A_rnx_0, A_xnx_0 (0 = none, else next 1-based row sharing same norm input)
    def build_dup_chain(rows):
        n = len(rows)
        rnx = [0] * (n + 1)
        last_seen = {}
        for i, row in enumerate(rows, 1):
            key = re.sub(r"\s+", "", row[2].strip())
            if key in last_seen:
                rnx[last_seen[key]] = i
            last_seen[key] = i
        return rnx

    rnx = build_dup_chain(rules_rows)
    xnx = build_dup_chain(expr_rows)

    # Symbol catalog & CSR forward/reverse links
    sym_map = {}  # (canon, arity) -> sym_id (1-based; 0 = sentinel)
    sykind = [0]
    syar = [-1]
    syline = [0]
    synm = [""]
    sycn = [""]
    sysrc = [""]
    syown = [""]

    canon_map = {"": 0}
    canon_syms = [[]]  # canon_id -> [sym_ids]

    def get_sym(nm, canon, arity, line_ref):
        key = (canon, arity)
        if key in sym_map:
            return sym_map[key]
        sid = len(synm)
        sym_map[key] = sid
        if canon in gam.CORE_FUNCS:
            kind = 2  # Impl
            src = "stdlib/math/core"
            own = "stdlib"
        elif canon in gam.EX_FUNCS or canon in impl_syms:
            kind = 2  # Impl
            src = f"_base/math/{rel_dir}/ex"
            own = slug
        elif canon in ext_syms:
            kind = 5  # Missing (extern)
            src = f"_base/math/{rel_dir}/bd"
            own = slug
        else:
            kind = 3  # Planned (doc/table symbol)
            src = f"docs/adv-math-calc/{rel_dir}"
            own = slug
        sykind.append(kind)
        syar.append(arity)
        syline.append(line_ref)
        synm.append(nm)
        sycn.append(canon)
        sysrc.append(src)
        syown.append(own)
        if canon not in canon_map:
            canon_map[canon] = len(canon_syms)
            canon_syms.append([])
        canon_syms[canon_map[canon]].append(sid)
        return sid

    def build_csr_forward(rows):
        lo_off = [0]
        lo_sym = []
        ld_off = [0]
        ld_sym = []
        sym_to_rows = {}
        for i, row in enumerate(rows, 1):
            lo_off.append(len(lo_sym))
            row_syms = set()
            for nm, canon, arity in extract_expr_symbols(row[2]):
                sid = get_sym(nm, canon, arity, i)
                lo_sym.append(sid)
                row_syms.add(sid)
            ld_off.append(len(ld_sym))
            for nm, canon, arity in extract_expr_symbols(row[3]):
                sid = get_sym(nm, canon, arity, i)
                ld_sym.append(sid)
                row_syms.add(sid)
            for sid in sorted(row_syms):
                sym_to_rows.setdefault(sid, []).append(i)
        lo_off.append(len(lo_sym))
        ld_off.append(len(ld_sym))
        return lo_off, lo_sym, ld_off, ld_sym, sym_to_rows

    rlooff, rlosym, rldoff, rldsym, r_sym_rows = build_csr_forward(rules_rows)
    xlooff, xlosym, xldoff, xldsym, x_sym_rows = build_csr_forward(expr_rows)

    nsym = len(synm)
    unid = [canon_map[sycn[i]] for i in range(nsym)]
    unresolved_cnt = sum(1 for k in sykind[1:] if k == 5)

    def build_csr_reverse(sym_to_rows, n_items):
        off = [0]
        ent = []
        for s in range(n_items):
            off.append(len(ent))
            ent.extend(sym_to_rows.get(s, []))
        off.append(len(ent))
        return off, ent

    rrvoff, rrvent = build_csr_reverse(r_sym_rows, nsym)
    xrvoff, xrvent = build_csr_reverse(x_sym_rows, nsym)
    cnoff, cnsym = build_csr_reverse({i: v for i, v in enumerate(canon_syms)}, len(canon_syms))

    # Head -> rows CSR
    n_heads = len(core["hdt"])
    head_to_rows = {}
    for i, h in enumerate(core["rhd"][1:], 1):
        head_to_rows.setdefault(h, []).append(i)
    for i, h in enumerate(core["xhd"][1:], 1):
        head_to_rows.setdefault(h, []).append(0x80000000 | i)
    hdoff, hdent = build_csr_reverse(head_to_rows, n_heads)

    # Double-hash tables (ix3.vtra)
    expr_pairs = []
    for i, row in enumerate(rules_rows, 1):
        norm = re.sub(r"\s+", "", row[2].strip())
        if norm:
            expr_pairs.append((fnv1a_64(norm), i))
    for i, row in enumerate(expr_rows, 1):
        norm = re.sub(r"\s+", "", row[2].strip())
        if norm:
            expr_pairs.append((fnv1a_64(norm), 0x80000000 | i))
    ek_mask, ekk1, ekr1, ekk2, ekr2 = build_double_hash(expr_pairs)

    head_pairs = [(fnv1a_64(h), idx) for idx, h in enumerate(core["hdt"]) if idx > 0 and h]
    hk_mask, hkk1, hkr1, hkk2, hkr2 = build_double_hash(head_pairs)

    canon_pairs = [(fnv1a_64(c), cid) for c, cid in canon_map.items() if cid > 0 and c]
    ck_mask, ckk1, ckr1, ckk2, ckr2 = build_double_hash(canon_pairs)

    # Docs taxonomy tree + extra doc-only entries
    tree_nodes, doc_extras = parse_docs_catalog(rel_dir)
    if not tree_nodes:
        tree_nodes = [[0, 0, 0, 0, rel_dir]]
    tn_parent = [n[0] for n in tree_nodes]
    tn_kind = [n[1] for n in tree_nodes]
    tn_lo = [n[2] for n in tree_nodes]
    tn_hi = [n[3] for n in tree_nodes]
    tn_name = [n[4] for n in tree_nodes]

    doc_title = [d[0] for d in doc_extras]
    doc_body = [d[1] for d in doc_extras]
    doc_grp = [d[2] for d in doc_extras]
    doc_line = [d[3] for d in doc_extras]

    core.update(rnx=rnx, xnx=xnx, sykind=sykind, syar=syar, syline=syline, synm=synm, sycn=sycn, sysrc=sysrc, syown=syown,
                unid=unid, rlooff=rlooff, rlosym=rlosym, rldoff=rldoff, rldsym=rldsym, xlooff=xlooff, xlosym=xlosym,
                xldoff=xldoff, xldsym=xldsym, rrvoff=rrvoff, rrvent=rrvent, xrvoff=xrvoff, xrvent=xrvent, cnoff=cnoff,
                cnsym=cnsym, hdoff=hdoff, hdent=hdent, ekk1=ekk1, ekr1=ekr1, ekk2=ekk2, ekr2=ekr2, hkk1=hkk1, hkr1=hkr1,
                hkk2=hkk2, hkr2=hkr2, ckk1=ckk1, ckr1=ckr1, ckk2=ckk2, ckr2=ckr2)
    write_kinds(look_dir, rel_dir, pascal, True)
    accessors = write_tables(look_dir, rel_dir, slug, upper, core)

    tree_numbers = [("tn_parent", "uint32", tn_parent), ("tn_kind", "uint8", tn_kind), ("tn_lo", "uint32", tn_lo),
                    ("tn_hi", "uint32", tn_hi), ("doc_grp", "uint32", doc_grp), ("doc_line", "uint32", doc_line)]
    tree_texts = [("tn_name", tn_name), ("doc_title", doc_title), ("doc_body", doc_body)]

    def tree_body(handle):
        for name, kind, values in tree_numbers:
            values = values or [0]
            lk.write_numbers(handle, kind, f"{upper}_A_{name}", values)
            accessors.append(lk.number_accessor(f"{slug}_a_{name}", kind, f"{upper}_A_{name}", len(values)))
        for name, values in tree_texts:
            values = values or [""]
            lk.write_text_table(handle, f"{slug}_{name}_text", values)
            accessors.append(lk.text_accessor(f"{slug}_a_{name}", f"{slug}_{name}_text", len(values)))
    lk.write_file(os.path.join(look_dir, "tree.vtra"), f"tree ({rel_dir})", tree_body)

    def access_body(handle):
        handle.write("".join(accessors))
        handle.write(f"""
$const: uint64 {upper}_EK_MASK <- {ek_mask};
$const: uint64 {upper}_HK_MASK <- {hk_mask};
$const: uint64 {upper}_CK_MASK <- {ck_mask};

$const: uint32 {upper}_SYM_COUNT <- {max(0, nsym - 1)};
$const: uint32 {upper}_RULE_ROWS <- {len(rules_rows)};
$const: uint32 {upper}_EXPR_ROWS <- {len(expr_rows)};
$const: uint32 {upper}_HEAD_COUNT <- {max(0, n_heads - 1)};
$const: uint32 {upper}_CANON_COUNT <- {max(0, len(canon_syms) - 1)};
$const: uint32 {upper}_UNRESOLVED_COUNT <- {unresolved_cnt};
$const: uint32 {upper}_TREE_NODES <- {len(tree_nodes)};
$const: uint32 {upper}_DOC_EXTRA_COUNT <- {len(doc_extras)};
""")
    lk.write_file(os.path.join(look_dir, "access.vtra"), f"access ({rel_dir})", access_body,
                  ["./rows", "./symbols", "./links", "./hashes", "./tree"])

    up = "../" * len(rel_dir.split("/"))

    def query_body(handle):
        for table, mask, kind in [("expr", "EK", "e"), ("head", "HK", "h"), ("canon", "CK", "c")]:
            handle.write(f"""# the value stored for a key hashed with LK_SEED, 0 when absent
$fn: {slug}_lk_find_{table}(h: uint64) -> uint32 {{
    $var: uint64 slot <- h & {upper}_{mask}_MASK;
    $var: uint64 step <- 0;
    $while (step <= {upper}_{mask}_MASK) {{
        $var: uint32 v1 <- {slug}_a_{kind}kr1(slot);
        $if (v1 == 0) {{ $ret 0; }}
        $if ({slug}_a_{kind}kk1(slot) == h) {{ $ret v1; }}
        $var: uint32 v2 <- {slug}_a_{kind}kr2(slot);
        $if (v2 == 0) {{ $ret 0; }}
        $if ({slug}_a_{kind}kk2(slot) == h) {{ $ret v2; }}
        slot <- (slot + 1) & {upper}_{mask}_MASK;
        step <- step + 1;
    }}
    $ret 0;
}}

$fn: {slug}_lk_find_{table}_text(data: ptr, length: uint64) -> uint32 {{
    $ret {slug}_lk_find_{table}(lk_hash_bytes(data, length, LK_SEED));
}}

""")
        for name, source in [("sym_rules", "rrvoff"), ("sym_exprs", "xrvoff"), ("head_rows", "hdoff")]:
            handle.write(f"$fn: {slug}_lk_{name}_lo(id: uint64) -> uint32 {{ $ret {slug}_a_{source}(id); }}\n")
            handle.write(f"$fn: {slug}_lk_{name}_hi(id: uint64) -> uint32 {{ $ret {slug}_a_{source}(id + 1); }}\n")
        for end in ("lo", "hi"):
            handle.write(f"$fn: {slug}_lk_tree_{end}(node: uint64) -> uint32 {{ $ret {slug}_a_tn_{end}(node); }}\n")
    lk.write_file(os.path.join(look_dir, "query.vtra"), f"query ({rel_dir})", query_body, ["./access", up + "hash"])

    lk.write_file(os.path.join(look_dir, "vpi.vtra"), f"vpi ({rel_dir})", lambda handle: None, ["./kinds", "./access", "./query"])
    remove_old_files(look_dir)

    return {
        "rel_dir": rel_dir,
        "slug": slug,
        "syms": max(0, nsym - 1),
        "unresolved": unresolved_cnt,
        "canons": max(0, len(canon_syms) - 1),
        "heads": max(0, n_heads - 1),
        "tree_nodes": len(tree_nodes),
        "doc_extras": len(doc_extras),
        "rules": len(rules_rows),
        "exprs": len(expr_rows),
    }


def write_registries(all_stats):
    def registry(path, title, prefix, upper, stats, numbers):
        def body(handle):
            handle.write(f"$const: uint32 {upper}_PKG_COUNT <- {len(stats)};\n\n")
            for name, key in [("pkg", "rel_dir"), ("slug", "slug")]:
                lk.write_text_table(handle, f"{prefix}_{name}_text", [s[key] for s in stats])
                handle.write(lk.text_accessor(f"{prefix}_{name}", f"{prefix}_{name}_text", len(stats)))
                handle.write("\n")
            for name in numbers:
                lk.write_numbers(handle, "uint32", f"A_{prefix}_{name}", [s[name] for s in stats])
        lk.write_file(path, title, body)

    registry(os.path.join(LOOKUPS_MATH_ROOT, "discrete/vpi.vtra"), "Discrete math lookups registry", "discrete", "DISCRETE",
             [s for s in all_stats if s["rel_dir"].startswith("discrete/")], [])
    registry(os.path.join(LOOKUPS_MATH_ROOT, "vpi.vtra"), "Top-level adv-math lookups registry", "adv_math", "ADV_MATH",
             all_stats, ["rules", "exprs", "syms", "tree_nodes", "doc_extras"])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", action="append")
    ap.add_argument("--domain")
    ap.add_argument("--registries", action="store_true")
    args = ap.parse_args()

    workbooks = sorted(
        f for f in glob.glob(f"{ADV_MATH_ROOT}/**/*.xlsx", recursive=True)
        if not os.path.basename(f).startswith("~$")
    )
    selected = []
    for p in workbooks:
        rel_dir = os.path.dirname(os.path.relpath(p, ADV_MATH_ROOT))
        if rel_dir == "calculus/grad":
            continue
        if args.only and rel_dir not in args.only:
            continue
        if args.domain and rel_dir.split("/")[0] != args.domain:
            continue
        selected.append((rel_dir, p))

    lk.write_hash_module(LOOKUPS_MATH_ROOT)
    if (not args.only or "calculus/grad" in args.only) and (not args.domain or args.domain == "calculus"):
        generate_grad_package()

    stats = []
    for rel_dir, p in selected:
        st = generate_lookup_package(rel_dir, p)
        stats.append(st)
        print(
            f"{st['rel_dir']:58s} | sym={st['syms']:4d} (ext={st['unresolved']:3d}) | "
            f"hd={st['heads']:3d} | tree={st['tree_nodes']:3d} | doc_extra={st['doc_extras']:3d}"
        )

    if args.registries or (not args.only and not args.domain):
        write_registries(stats)
        print("Wrote discrete/vpi.vtra and lookups/math/vpi.vtra")


if __name__ == "__main__":
    main()
