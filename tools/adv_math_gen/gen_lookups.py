#!/usr/bin/env python3
"""Generate full grad-parity + docs/adv-math-calc lookup packages under vetra/vdk/vre/lookups/math/."""

import argparse
import glob
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_adv_math as gam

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


def parse_existing_ix1(ix1_path):
    """Extract the 12 core arrays from existing ix1.vtra so row->fn IDs stay 100% in sync."""
    txt = open(ix1_path).read()
    num_arrays = {}
    for name in ["A_rkk_0", "A_rfi_0", "A_rdi_0", "A_rpn_0", "A_rhd_0",
                 "A_xkk_0", "A_xfi_0", "A_xdi_0", "A_xpn_0", "A_xhd_0"]:
        m = re.search(rf"\$const:\s*\$arr\[[^\]]+\]\s*{name}\s*<-\s*\[(.*?)\];", txt, re.S)
        assert m, f"Missing {name} in {ix1_path}"
        num_arrays[name] = [int(x.strip()) for x in m.group(1).split(",") if x.strip()]
    str_arrays = {}
    for name in ["A_pnt_0", "A_hdt_0"]:
        m = re.search(rf"\$const:\s*\$arr\[str,\s*\d+\]\s*{name}\s*<-\s*\[(.*?)\];", txt, re.S)
        assert m, f"Missing {name} in {ix1_path}"
        # Parse quoted strings respecting backslash escapes
        raw = m.group(1)
        vals = []
        i = 0
        while i < len(raw):
            if raw[i] == '"':
                i += 1
                buf = []
                while i < len(raw):
                    ch = raw[i]
                    if ch == "\\":
                        nxt = raw[i + 1] if i + 1 < len(raw) else ""
                        if nxt == "n": buf.append("\n")
                        elif nxt == "r": buf.append("\r")
                        elif nxt == "t": buf.append("\t")
                        elif nxt == '"': buf.append('"')
                        elif nxt == "\\": buf.append("\\")
                        else: buf.append(nxt)
                        i += 2
                    elif ch == '"':
                        i += 1
                        break
                    else:
                        buf.append(ch)
                        i += 1
                vals.append("".join(buf))
            else:
                i += 1
        str_arrays[name] = vals
    return num_arrays, str_arrays


def parse_bd_symbols(bd_path):
    """Return set of canon names implemented (non-extern) vs extern in bd.vtra."""
    txt = open(bd_path).read()
    externs = set(re.findall(r'@link_name\("gs_([a-z0-9_]+)_\d+"\)', txt))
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


def fmt_arr(items, per_line=16):
    lines = []
    for i in range(0, len(items), per_line):
        lines.append("    " + ", ".join(items[i:i + per_line]))
    return ",\n".join(lines)


def write_num_arr(f, ty, name, vals, per_line=16):
    if not vals:
        vals = [0]
    f.write(f"$const: $arr[{ty}, {len(vals)}] {name} <- [\n")
    f.write(fmt_arr([str(v) for v in vals], per_line))
    f.write("\n];\n\n")


def write_str_arr(f, name, vals):
    if not vals:
        vals = [""]
    f.write(f"$const: $arr[str, {len(vals)}] {name} <- [\n")
    f.write(fmt_arr([f'"{gam.escape_vtra_str(v)}"' for v in vals], 4))
    f.write("\n];\n\n")


def generate_lookup_package(rel_dir, xlsx_path):
    slug, pascal, upper = gam.make_pkg_names(gam.SLUG_MAP[rel_dir])
    look_dir = os.path.join(LOOKUPS_MATH_ROOT, rel_dir)
    bd_path = os.path.join(VLIB_MATH_ROOT, rel_dir, "bd.vtra")
    ix1_path = os.path.join(look_dir, "ix1.vtra")

    num_arrs, str_arrs = parse_existing_ix1(ix1_path)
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
    n_heads = len(str_arrs["A_hdt_0"])
    head_to_rows = {}
    for i, h in enumerate(num_arrs["A_rhd_0"][1:], 1):
        head_to_rows.setdefault(h, []).append(i)
    for i, h in enumerate(num_arrs["A_xhd_0"][1:], 1):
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

    head_pairs = [(fnv1a_64(h), idx) for idx, h in enumerate(str_arrs["A_hdt_0"]) if idx > 0 and h]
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

    # 1. sy_t.vtra
    with open(os.path.join(look_dir, "sy_t.vtra"), "w") as f:
        f.write(f"""$lang: 6;
# ============================================================================
# sy_t ({rel_dir})
# ============================================================================
$enum: {pascal}SymKind : uint8 {{
    Operator <- 0,
    Builtin <- 1,
    Impl <- 2,
    Planned <- 3,
    Draft <- 4,
    Missing <- 5
}}

$enum: {pascal}TreeKind : uint8 {{
    Root <- 0,
    Part <- 1,
    Chapter <- 2,
    Group <- 3
}}

$export: $all;
""")

    # 2. ix1.vtra
    with open(os.path.join(look_dir, "ix1.vtra"), "w") as f:
        f.write(f"$lang: 6;\n# ix1 ({rel_dir})\n")
        write_num_arr(f, "uint8", "A_rkk_0", num_arrs["A_rkk_0"])
        write_num_arr(f, "uint32", "A_rfi_0", num_arrs["A_rfi_0"])
        write_num_arr(f, "uint32", "A_rdi_0", num_arrs["A_rdi_0"])
        write_num_arr(f, "uint32", "A_rpn_0", num_arrs["A_rpn_0"])
        write_num_arr(f, "uint32", "A_rhd_0", num_arrs["A_rhd_0"])
        write_num_arr(f, "uint32", "A_rnx_0", rnx)
        write_num_arr(f, "uint8", "A_xkk_0", num_arrs["A_xkk_0"])
        write_num_arr(f, "uint32", "A_xfi_0", num_arrs["A_xfi_0"])
        write_num_arr(f, "uint32", "A_xdi_0", num_arrs["A_xdi_0"])
        write_num_arr(f, "uint32", "A_xpn_0", num_arrs["A_xpn_0"])
        write_num_arr(f, "uint32", "A_xhd_0", num_arrs["A_xhd_0"])
        write_num_arr(f, "uint32", "A_xnx_0", xnx)
        write_str_arr(f, "A_pnt_0", str_arrs["A_pnt_0"])
        write_str_arr(f, "A_hdt_0", str_arrs["A_hdt_0"])
        f.write("$export: $all;\n")

    # 3. ix2.vtra
    with open(os.path.join(look_dir, "ix2.vtra"), "w") as f:
        f.write(f"$lang: 6;\n# ix2 ({rel_dir})\n")
        write_num_arr(f, "uint8", "A_sykind_0", sykind)
        write_num_arr(f, "int32", "A_syar_0", syar)
        write_num_arr(f, "uint32", "A_syline_0", syline)
        write_str_arr(f, "A_synm_0", synm)
        write_str_arr(f, "A_sycn_0", sycn)
        write_str_arr(f, "A_sysrc_0", sysrc)
        write_str_arr(f, "A_syown_0", syown)
        write_num_arr(f, "uint32", "A_unid_0", unid)
        write_num_arr(f, "uint32", "A_rlooff_0", rlooff)
        write_num_arr(f, "uint32", "A_rlosym_0", rlosym)
        write_num_arr(f, "uint32", "A_rldoff_0", rldoff)
        write_num_arr(f, "uint32", "A_rldsym_0", rldsym)
        write_num_arr(f, "uint32", "A_xlooff_0", xlooff)
        write_num_arr(f, "uint32", "A_xlosym_0", xlosym)
        write_num_arr(f, "uint32", "A_xldoff_0", xldoff)
        write_num_arr(f, "uint32", "A_xldsym_0", xldsym)
        write_num_arr(f, "uint32", "A_rrvoff_0", rrvoff)
        write_num_arr(f, "uint32", "A_rrvent_0", rrvent)
        write_num_arr(f, "uint32", "A_xrvoff_0", xrvoff)
        write_num_arr(f, "uint32", "A_xrvent_0", xrvent)
        write_num_arr(f, "uint32", "A_cnoff_0", cnoff)
        write_num_arr(f, "uint32", "A_cnsym_0", cnsym)
        write_num_arr(f, "uint32", "A_hdoff_0", hdoff)
        write_num_arr(f, "uint32", "A_hdent_0", hdent)
        f.write("$export: $all;\n")

    # 4. ix3.vtra
    with open(os.path.join(look_dir, "ix3.vtra"), "w") as f:
        f.write(f"$lang: 6;\n# ix3 ({rel_dir})\n")
        write_num_arr(f, "uint64", "A_ekk1_0", ekk1, 8)
        write_num_arr(f, "uint32", "A_ekr1_0", ekr1, 16)
        write_num_arr(f, "uint64", "A_ekk2_0", ekk2, 8)
        write_num_arr(f, "uint32", "A_ekr2_0", ekr2, 16)
        write_num_arr(f, "uint64", "A_hkk1_0", hkk1, 8)
        write_num_arr(f, "uint32", "A_hkr1_0", hkr1, 16)
        write_num_arr(f, "uint64", "A_hkk2_0", hkk2, 8)
        write_num_arr(f, "uint32", "A_hkr2_0", hkr2, 16)
        write_num_arr(f, "uint64", "A_ckk1_0", ckk1, 8)
        write_num_arr(f, "uint32", "A_ckr1_0", ckr1, 16)
        write_num_arr(f, "uint64", "A_ckk2_0", ckk2, 8)
        write_num_arr(f, "uint32", "A_ckr2_0", ckr2, 16)
        f.write("$export: $all;\n")

    # 5. tree.vtra
    with open(os.path.join(look_dir, "tree.vtra"), "w") as f:
        f.write(f"$lang: 6;\n# tree ({rel_dir})\n")
        write_num_arr(f, "uint32", "A_tn_parent_0", tn_parent)
        write_num_arr(f, "uint8", "A_tn_kind_0", tn_kind)
        write_num_arr(f, "uint32", "A_tn_lo_0", tn_lo)
        write_num_arr(f, "uint32", "A_tn_hi_0", tn_hi)
        write_str_arr(f, "A_tn_name_0", tn_name)
        write_str_arr(f, "A_doc_title_0", doc_title)
        write_str_arr(f, "A_doc_body_0", doc_body)
        write_num_arr(f, "uint32", "A_doc_grp_0", doc_grp)
        write_num_arr(f, "uint32", "A_doc_line_0", doc_line)
        f.write("$export: $all;\n")

    # 6. ia.vtra
    def acc(name, ty, arr_name, length, default="0"):
        return f"$fn: {name}(i: uint64) -> {ty} {{ $if (i < {length}) {{ $ret {arr_name}[i]; }} $ret {default}; }}\n"

    with open(os.path.join(look_dir, "ia.vtra"), "w") as f:
        f.write(f"""$lang: 6;
# ia ({rel_dir})
$import: ./ix1;
$import: ./ix2;
$import: ./ix3;
$import: ./tree;

""")
        f.write(acc("a_rkk", "uint8", "A_rkk_0", len(num_arrs["A_rkk_0"])))
        f.write(acc("a_rfi", "uint32", "A_rfi_0", len(num_arrs["A_rfi_0"])))
        f.write(acc("a_rdi", "uint32", "A_rdi_0", len(num_arrs["A_rdi_0"])))
        f.write(acc("a_rpn", "uint32", "A_rpn_0", len(num_arrs["A_rpn_0"])))
        f.write(acc("a_rhd", "uint32", "A_rhd_0", len(num_arrs["A_rhd_0"])))
        f.write(acc("a_rnx", "uint32", "A_rnx_0", len(rnx)))
        f.write(acc("a_xkk", "uint8", "A_xkk_0", len(num_arrs["A_xkk_0"])))
        f.write(acc("a_xfi", "uint32", "A_xfi_0", len(num_arrs["A_xfi_0"])))
        f.write(acc("a_xdi", "uint32", "A_xdi_0", len(num_arrs["A_xdi_0"])))
        f.write(acc("a_xpn", "uint32", "A_xpn_0", len(num_arrs["A_xpn_0"])))
        f.write(acc("a_xhd", "uint32", "A_xhd_0", len(num_arrs["A_xhd_0"])))
        f.write(acc("a_xnx", "uint32", "A_xnx_0", len(xnx)))
        f.write(acc("a_pnt", "str", "A_pnt_0", len(str_arrs["A_pnt_0"]), '""'))
        f.write(acc("a_hdt", "str", "A_hdt_0", len(str_arrs["A_hdt_0"]), '""'))

        f.write(acc("a_sykind", "uint8", "A_sykind_0", len(sykind)))
        f.write(acc("a_syar", "int32", "A_syar_0", len(syar), "-1"))
        f.write(acc("a_syline", "uint32", "A_syline_0", len(syline)))
        f.write(acc("a_synm", "str", "A_synm_0", len(synm), '""'))
        f.write(acc("a_sycn", "str", "A_sycn_0", len(sycn), '""'))
        f.write(acc("a_sysrc", "str", "A_sysrc_0", len(sysrc), '""'))
        f.write(acc("a_syown", "str", "A_syown_0", len(syown), '""'))
        f.write(acc("a_unid", "uint32", "A_unid_0", len(unid)))

        f.write(acc("a_rlooff", "uint32", "A_rlooff_0", len(rlooff)))
        f.write(acc("a_rlosym", "uint32", "A_rlosym_0", max(1, len(rlosym))))
        f.write(acc("a_rldoff", "uint32", "A_rldoff_0", len(rldoff)))
        f.write(acc("a_rldsym", "uint32", "A_rldsym_0", max(1, len(rldsym))))
        f.write(acc("a_xlooff", "uint32", "A_xlooff_0", len(xlooff)))
        f.write(acc("a_xlosym", "uint32", "A_xlosym_0", max(1, len(xlosym))))
        f.write(acc("a_xldoff", "uint32", "A_xldoff_0", len(xldoff)))
        f.write(acc("a_xldsym", "uint32", "A_xldsym_0", max(1, len(xldsym))))
        f.write(acc("a_rrvoff", "uint32", "A_rrvoff_0", len(rrvoff)))
        f.write(acc("a_rrvent", "uint32", "A_rrvent_0", max(1, len(rrvent))))
        f.write(acc("a_xrvoff", "uint32", "A_xrvoff_0", len(xrvoff)))
        f.write(acc("a_xrvent", "uint32", "A_xrvent_0", max(1, len(xrvent))))
        f.write(acc("a_cnoff", "uint32", "A_cnoff_0", len(cnoff)))
        f.write(acc("a_cnsym", "uint32", "A_cnsym_0", max(1, len(cnsym))))
        f.write(acc("a_hdoff", "uint32", "A_hdoff_0", len(hdoff)))
        f.write(acc("a_hdent", "uint32", "A_hdent_0", max(1, len(hdent))))

        f.write(acc("a_ekk1", "uint64", "A_ekk1_0", len(ekk1)))
        f.write(acc("a_ekr1", "uint32", "A_ekr1_0", len(ekr1)))
        f.write(acc("a_ekk2", "uint64", "A_ekk2_0", len(ekk2)))
        f.write(acc("a_ekr2", "uint32", "A_ekr2_0", len(ekr2)))
        f.write(acc("a_hkk1", "uint64", "A_hkk1_0", len(hkk1)))
        f.write(acc("a_hkr1", "uint32", "A_hkr1_0", len(hkr1)))
        f.write(acc("a_hkk2", "uint64", "A_hkk2_0", len(hkk2)))
        f.write(acc("a_hkr2", "uint32", "A_hkr2_0", len(hkr2)))
        f.write(acc("a_ckk1", "uint64", "A_ckk1_0", len(ckk1)))
        f.write(acc("a_ckr1", "uint32", "A_ckr1_0", len(ckr1)))
        f.write(acc("a_ckk2", "uint64", "A_ckk2_0", len(ckk2)))
        f.write(acc("a_ckr2", "uint32", "A_ckr2_0", len(ckr2)))

        f.write(acc("a_tn_parent", "uint32", "A_tn_parent_0", len(tn_parent)))
        f.write(acc("a_tn_kind", "uint8", "A_tn_kind_0", len(tn_kind)))
        f.write(acc("a_tn_lo", "uint32", "A_tn_lo_0", len(tn_lo)))
        f.write(acc("a_tn_hi", "uint32", "A_tn_hi_0", len(tn_hi)))
        f.write(acc("a_tn_name", "str", "A_tn_name_0", len(tn_name), '""'))
        f.write(acc("a_doc_title", "str", "A_doc_title_0", max(1, len(doc_title)), '""'))
        f.write(acc("a_doc_body", "str", "A_doc_body_0", max(1, len(doc_body)), '""'))
        f.write(acc("a_doc_grp", "uint32", "A_doc_grp_0", max(1, len(doc_grp))))
        f.write(acc("a_doc_line", "uint32", "A_doc_line_0", max(1, len(doc_line))))

        f.write(f"""
$const: uint64 EK_MASK <- {ek_mask};
$const: uint64 EK_SEED <- {HASH_SEED};
$const: uint64 HK_MASK <- {hk_mask};
$const: uint64 HK_SEED <- {HASH_SEED};
$const: uint64 CK_MASK <- {ck_mask};
$const: uint64 CK_SEED <- {HASH_SEED};

$const: uint32 {upper}_SYM_COUNT <- {max(0, nsym - 1)};
$const: uint32 {upper}_RULE_ROWS <- {len(rules_rows)};
$const: uint32 {upper}_EXPR_ROWS <- {len(expr_rows)};
$const: uint32 {upper}_HEAD_COUNT <- {max(0, n_heads - 1)};
$const: uint32 {upper}_CANON_COUNT <- {max(0, len(canon_syms) - 1)};
$const: uint32 {upper}_UNRESOLVED_COUNT <- {unresolved_cnt};
$const: uint32 {upper}_TREE_NODES <- {len(tree_nodes)};
$const: uint32 {upper}_DOC_EXTRA_COUNT <- {len(doc_extras)};

$export: $all;
""")

    # 7. query.vtra
    with open(os.path.join(look_dir, "query.vtra"), "w") as f:
        f.write(f"""$lang: 6;
# query ({rel_dir})
$import: ./ia;

$fn: lk_hash64(s: str, seed: uint64) -> uint64 {{
    $var: uint64 h <- 14695981039346656037 ^ seed;
    $var: uint64 i <- 0;
    $while (i < s.length) {{
        h <- (h ^ (s.byte_at(i) as uint64)) * 1099511628211;
        i <- i + 1;
    }}
    $ret h;
}}

$fn: lk_find_expr(norm_expr: str) -> uint32 {{
    $var: uint64 h <- lk_hash64(norm_expr, EK_SEED);
    $var: uint64 slot <- h & EK_MASK;
    $var: uint64 step <- 0;
    $while (step <= EK_MASK) {{
        $var: uint32 v1 <- a_ekr1(slot);
        $if (v1 == 0) {{ $ret 0; }}
        $if (a_ekk1(slot) == h) {{ $ret v1; }}
        $var: uint32 v2 <- a_ekr2(slot);
        $if (v2 == 0) {{ $ret 0; }}
        $if (a_ekk2(slot) == h) {{ $ret v2; }}
        slot <- (slot + 1) & EK_MASK;
        step <- step + 1;
    }}
    $ret 0;
}}

$fn: lk_find_head(head: str) -> uint32 {{
    $var: uint64 h <- lk_hash64(head, HK_SEED);
    $var: uint64 slot <- h & HK_MASK;
    $var: uint64 step <- 0;
    $while (step <= HK_MASK) {{
        $var: uint32 v1 <- a_hkr1(slot);
        $if (v1 == 0) {{ $ret 0; }}
        $if (a_hkk1(slot) == h) {{ $ret v1; }}
        $var: uint32 v2 <- a_hkr2(slot);
        $if (v2 == 0) {{ $ret 0; }}
        $if (a_hkk2(slot) == h) {{ $ret v2; }}
        slot <- (slot + 1) & HK_MASK;
        step <- step + 1;
    }}
    $ret 0;
}}

$fn: lk_find_canon(canon: str) -> uint32 {{
    $var: uint64 h <- lk_hash64(canon, CK_SEED);
    $var: uint64 slot <- h & CK_MASK;
    $var: uint64 step <- 0;
    $while (step <= CK_MASK) {{
        $var: uint32 v1 <- a_ckr1(slot);
        $if (v1 == 0) {{ $ret 0; }}
        $if (a_ckk1(slot) == h) {{ $ret v1; }}
        $var: uint32 v2 <- a_ckr2(slot);
        $if (v2 == 0) {{ $ret 0; }}
        $if (a_ckk2(slot) == h) {{ $ret v2; }}
        slot <- (slot + 1) & CK_MASK;
        step <- step + 1;
    }}
    $ret 0;
}}

$fn: lk_sym_rules_lo(sym_id: uint64) -> uint32 {{ $ret a_rrvoff(sym_id); }}
$fn: lk_sym_rules_hi(sym_id: uint64) -> uint32 {{ $ret a_rrvoff(sym_id + 1); }}
$fn: lk_sym_exprs_lo(sym_id: uint64) -> uint32 {{ $ret a_xrvoff(sym_id); }}
$fn: lk_sym_exprs_hi(sym_id: uint64) -> uint32 {{ $ret a_xrvoff(sym_id + 1); }}
$fn: lk_head_rows_lo(head_id: uint64) -> uint32 {{ $ret a_hdoff(head_id); }}
$fn: lk_head_rows_hi(head_id: uint64) -> uint32 {{ $ret a_hdoff(head_id + 1); }}
$fn: lk_tree_lo(node_id: uint64) -> uint32 {{ $ret a_tn_lo(node_id); }}
$fn: lk_tree_hi(node_id: uint64) -> uint32 {{ $ret a_tn_hi(node_id); }}

$export: $all;
""")

    # 8. vpi.vtra
    with open(os.path.join(look_dir, "vpi.vtra"), "w") as f:
        f.write(f"""$lang: 6;
# vpi ({rel_dir})
$import: ./sy_t::{{ {pascal}SymKind, {pascal}TreeKind }};
$import: ./ia;
$import: ./query;

$const: str {upper}_LOOKUPS_NAME <- "std_math_{slug}_lookups";

$export: $all;
""")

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
    # 1. discrete/vpi.vtra
    disc_stats = [s for s in all_stats if s["rel_dir"].startswith("discrete/")]
    with open(os.path.join(LOOKUPS_MATH_ROOT, "discrete/vpi.vtra"), "w") as f:
        f.write("$lang: 6;\n# Discrete math lookups registry (DISCRETE-INDEX.md)\n")
        f.write(f"$const: uint32 DISCRETE_PKG_COUNT <- {len(disc_stats)};\n")
        write_str_arr(f, "A_discrete_pkgs", [s["rel_dir"] for s in disc_stats])
        write_str_arr(f, "A_discrete_slugs", [s["slug"] for s in disc_stats])
        f.write("$export: $all;\n")

    # 2. lookups/math/vpi.vtra
    with open(os.path.join(LOOKUPS_MATH_ROOT, "vpi.vtra"), "w") as f:
        f.write("$lang: 6;\n# Top-level adv-math lookups registry\n")
        f.write(f"$const: uint32 ADV_MATH_PKG_COUNT <- {len(all_stats)};\n")
        write_str_arr(f, "A_adv_math_pkgs", [s["rel_dir"] for s in all_stats])
        write_str_arr(f, "A_adv_math_slugs", [s["slug"] for s in all_stats])
        write_num_arr(f, "uint32", "A_adv_math_rules", [s["rules"] for s in all_stats])
        write_num_arr(f, "uint32", "A_adv_math_exprs", [s["exprs"] for s in all_stats])
        write_num_arr(f, "uint32", "A_adv_math_syms", [s["syms"] for s in all_stats])
        write_num_arr(f, "uint32", "A_adv_math_tree_nodes", [s["tree_nodes"] for s in all_stats])
        write_num_arr(f, "uint32", "A_adv_math_doc_extras", [s["doc_extras"] for s in all_stats])
        f.write("$export: $all;\n")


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
