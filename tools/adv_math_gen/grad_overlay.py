#!/usr/bin/env python3
"""Corrections laid over the generated derivative catalog (vlib/_base/math/calculus/grad).

The workbook .dmp/.adv-math/calculus/grad/derivatives.xlsx is only read. Run this after
anything regenerates the calculus/grad kernels; a second run changes nothing. It also
lists the workbook rows whose derivative cell is a placeholder, d/dx[name(x)], so that
they can be filled in; engines report such rows as unsupported.

usage: grad_overlay.py [--check] [--list]
  --check  change nothing, exit 1 if a correction is not in place
  --list   rewrite grad_placeholder_rows.csv from the workbook
"""
import csv
import glob
import os
import re
import sys
import zipfile
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
KERNELS = os.path.join(ROOT, "vetra/vdk/vre/vlib/_base/math/calculus/grad")
WORKBOOK = os.path.join(ROOT, ".dmp/.adv-math/calculus/grad/derivatives.xlsx")
LISTING = os.path.join(ROOT, "tools/adv_math_gen/grad_placeholder_rows.csv")

SIG = "(x: float64, p: &$list[float64], fs: &$list[$fn(float64) -> float64]) -> float64"

# function name -> (the whole corrected line, why)
CORRECTIONS = {
    "r_7_d": (
        "$fn: r_7_d" + SIG + " { $ret (((0.0 - 1.0) * ((1.0 / fs[0](x)) * (1.0 / fs[0](x)))) * fs[1](x)); }",
        "Rules 7, reciprocal: the workbook has -(1/f)^2, the factor f'(x) is missing",
    ),
    "r_14_d": (
        "$fn: r_14_d" + SIG + " { $ret fs[1]((p[0] + x)); }",
        "Rules 14, translation of input: the workbook repeats f(C + x), the derivative is f'(C + x)",
    ),
    "grad_nf": (
        "$fn: grad_nf" + SIG + " { $ret 0.0 / 0.0; }",
        "unknown kernel index: nan, not a silent zero",
    ),
    "x_30007_d": (
        '$fn: x_30007_d() -> GradText { $ret GradText { kind: 7, text: "d/dx[noncentral_chi_square_mgf(x)]", var: "x" }; }',
        "Expressions 30007: the workbook cells are mangled; recorded as a placeholder",
    ),
}

# file name -> (import line as generated, the whole corrected line, why)
IMPORTS = {
    "ftacc.vtra": (
        "$import: ./t::{ GradText };",
        "$import: ./t::{ GradText, grad_nf, grad_nt };",
        "the accessors return the unknown index kernels, which were not imported",
    ),
}


def apply_imports(check, stale):
    missing = 0
    for name, (old, line, why) in IMPORTS.items():
        path = os.path.join(KERNELS, name)
        with open(path, encoding="utf-8") as fh:
            rows = fh.read().split("\n")
        if line in rows:
            continue
        if old not in rows:
            print("missing import line in %s: the catalog layout changed, review the corrections" % name)
            missing += 1
            continue
        stale.append((name, why))
        if not check:
            rows[rows.index(old)] = line
            with open(path, "w", encoding="utf-8") as fh:
                fh.write("\n".join(rows))
    return missing


def apply(check):
    pending = dict(CORRECTIONS)
    stale = []
    missing = apply_imports(check, stale)
    for path in sorted(glob.glob(os.path.join(KERNELS, "*.vtra"))):
        with open(path, encoding="utf-8") as fh:
            text = fh.read()
        new = text
        for name in list(pending):
            found = re.search(r"^\$fn: %s\(.*$" % name, new, re.M)
            if not found:
                continue
            line, why = pending.pop(name)
            if found.group(0) != line:
                stale.append((name, why))
                new = new[: found.start()] + line + new[found.end():]
        # the older generator wrote an infinity cell as a large finite constant; every such kernel has an
        # infinity in its workbook row, and the current generator writes the infinity itself
        new, large = re.subn(r"\bMATH_HUGE_F64\b", "math_inf_f64()", new)
        if large:
            stale.append((os.path.basename(path), "%d infinity cells written as a finite constant" % large))
        if new != text and not check:
            with open(path, "w", encoding="utf-8") as fh:
                fh.write(new)
    for name in pending:
        print("missing kernel %s: the catalog layout changed, review the corrections" % name)
    for name, why in stale:
        print(("not in place: " if check else "applied: ") + name + " (" + why + ")")
    return 1 if pending or missing or (check and stale) else 0


def sheet_rows(path):
    """Yields (sheet name, [cell text]) while streaming the workbook."""
    ns = "{http://schemas.openxmlformats.org/spreadsheetml/2006/main}"
    rel = "{http://schemas.openxmlformats.org/officeDocument/2006/relationships}"
    with zipfile.ZipFile(path) as z:
        shared = []
        if "xl/sharedStrings.xml" in z.namelist():
            for _, e in ET.iterparse(z.open("xl/sharedStrings.xml")):
                if e.tag == ns + "si":
                    shared.append("".join(t.text or "" for t in e.iter(ns + "t")))
                    e.clear()
        book = ET.fromstring(z.read("xl/workbook.xml"))
        rels = ET.fromstring(z.read("xl/_rels/workbook.xml.rels"))
        targets = {r.get("Id"): r.get("Target") for r in rels}
        for sheet in book.find(ns + "sheets"):
            target = targets[sheet.get(rel + "id")].lstrip("/")
            if not target.startswith("xl/"):
                target = "xl/" + target
            for _, e in ET.iterparse(z.open(target)):
                if e.tag != ns + "row":
                    continue
                cells = []
                for c in e.findall(ns + "c"):
                    v = c.find(ns + "v")
                    if c.get("t") == "s" and v is not None:
                        cells.append(shared[int(v.text)])
                    elif c.get("t") == "inlineStr":
                        cells.append("".join(t.text or "" for t in c.iter(ns + "t")))
                    else:
                        cells.append(v.text if v is not None else "")
                yield sheet.get("name"), cells
                e.clear()


def listing():
    placeholder = re.compile(r"^d/dx\[[A-Za-z0-9_]+\(x\)\]$")
    count = 0
    with open(LISTING, "w", encoding="utf-8", newline="") as fh:
        out = csv.writer(fh, lineterminator="\n")
        out.writerow(["sheet", "index", "name", "expression"])
        for sheet, cells in sheet_rows(WORKBOOK):
            if len(cells) >= 4 and placeholder.match(cells[3].strip()):
                out.writerow([sheet] + cells[:3])
                count += 1
    print("%d placeholder rows listed in %s" % (count, os.path.relpath(LISTING, ROOT)))


def main(argv):
    status = apply("--check" in argv)
    if "--list" in argv:
        listing()
    return status


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
