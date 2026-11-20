# encoder_forms.awk : expands the encoder form tables (encoder_forms_*.table) into the stage 0 data and its test cases.
#   awk -v mode=table    -f encoder_forms.awk spec...   > seed/src/encoder_tables.inc   (data rows for seed/src/encoder.inc)
#   awk -v mode=cases -v asmout=F -v inpout=G -f encoder_forms.awk spec...   (GNU as source F, encoder driver input G)
#   awk -v mode=coverage -f encoder_forms.awk spec...   > markdown coverage table
#   awk -v mode=count    -f encoder_forms.awk spec...   (number of expanded forms)
# Spec line: mnemonic[:asname] enc pp map opcode modrm imm flags tuple feature shape        ';' starts a comment line
#   enc L legacy, V vex, E evex.  pp - 66 f3 f2.  map - 0f 38 3a.  opcode hex byte, '/1' = byte form is the base and the other
#   widths are base+1, '+c' = plus condition code.  modrm - r 0..7 (digit) o (opcode+reg) fHH (fixed second byte HH).
#   imm - b w d q z(16/32) j8 j32 is4 wb i#(b for byte width else z).
#   flags W 6 L Z (rex.w, 66, vex.l, evex 512) N(no register form test) K C S A Q (mask, bcst, er, sae, mask required)
#         P(prefix variants) k(lock) r(rep) X(encode only, no oracle test) or '-'.  tuple - or 0..14 (disp8 scale, see encoder.inc).
#   shape comma list of operand tokens in Intel order: R/V/M/O + type letter (b w d q gpr, x y z vec, k mask, p mmx, s st(i),
#   t tile, c cr, e dr, g seg, m memory only, v+x/y/z vsib) [+ .bits memory size]; Ib Is Iw Id Iq Izw Izd Izq immediates; J8 J32;
#   X+type+number fixed register (text only); =text literal text.
#   wildcards: # (b w d q)  $ (w d q)  % (d q)  & (w q64)   ^ (vector length x y z)  ~ half  ' quarter  %c condition codes.
#   .macro name / .end define a macro; .use name a1 a2 .. expands @1..@9.
function hex(s,   i, v, c) { v = 0; s = tolower(s); for (i = 1; i <= length(s); i++) { c = index("0123456789abcdef", substr(s, i, 1)) - 1; v = v * 16 + c } return v }
function xs(v) { return sprintf("%x", v) }
function sz(b) { return b == 48 ? "fword" : b == 8 ? "byte" : b == 16 ? "word" : b == 32 ? "dword" : b == 64 ? "qword" : b == 80 ? "tbyte" : b == 128 ? "xmmword" : b == 256 ? "ymmword" : b == 512 ? "zmmword" : "" }
function rname(t, n) {
  if (t == "b") return GB[n]
  if (t == "w") return GW[n]
  if (t == "d") return GD[n]
  if (t == "q") return GQ[n]
  if (t == "x") return "xmm" n
  if (t == "y") return "ymm" n
  if (t == "z") return "zmm" n
  if (t == "k") return "k" n
  if (t == "n") return "bnd" n
  if (t == "p") return "mm" n
  if (t == "s") return "st(" n ")"
  if (t == "t") return "tmm" n
  if (t == "c") return "cr" n
  if (t == "e") return "dr" n
  if (t == "g") return SEG[n]
  return "?"
}
function rrange(t, enc) {
  if (t == "x" || t == "y" || t == "z") return enc == "E" ? 32 : 16
  if (enc == "A" && (t == "b" || t == "w" || t == "d" || t == "q")) return 32
  if (t == "k" || t == "p" || t == "s" || t == "t") return 8
  if (t == "c") return 5
  if (t == "n") return 4
  if (t == "e") return 8
  if (t == "g") return 5
  return 16
}
function regnum(t, n) { if (t == "c") return CRN[n]; if (t == "g") return SGN[n]; return n }
# ---- macro / line handling
function feed(line,   n, f, i, body, k, nm, a) {
  if (line ~ /^[ \t]*;/ || line ~ /^[ \t]*$/) return
  n = split(line, f, " ")
  if (f[1] == ".macro") { inmac = f[2]; mn_lines[inmac] = 0; return }
  if (f[1] == ".end") { inmac = ""; return }
  if (inmac != "") { mn_lines[inmac]++; mbody[inmac, mn_lines[inmac]] = line; return }
  if (f[1] == ".use") {
    nm = f[2]
    for (i = 1; i <= mn_lines[nm]; i++) {
      body = mbody[nm, i]
      for (k = n - 2; k >= 1; k--) gsub("@" k, f[k + 2], body)
      feed(body)
    }
    return
  }
  if (n != 11) { print "encoder_forms: bad field count (" n "): " line > "/dev/stderr"; bad = 1; return }
  CCI = 0
  expand(f[1], f[2], f[3], f[4], f[5], f[6], f[7], f[8], f[9], f[10], f[11])
}
function repl1(s, wc, rep,   p) { p = index(s, wc); if (p == 0) return s; return substr(s, 1, p - 1) rep substr(s, p + 1) }
function hexadd(h, add,   v) { v = hex(h) + add; return sprintf("%02x", v) }
function expand(mn, enc, pp, map, opc, mod, imm, fl, tup, feat, shape,   cn, i, names, asn, v, wc, vars, nv, letter, o2, s2, f2, i2, bits, lv, lvs, nl, sh2, ft, hb, tb) {
  asn = mn
  if (index(mn, ":") > 0) { asn = substr(mn, index(mn, ":") + 1); mn = substr(mn, 1, index(mn, ":") - 1) }
  if (index(mn, "%c") > 0) {
    for (i = 0; i < 16; i++) {
      o2 = opc; if (index(o2, "+c") > 0) { sub(/\+c/, "", o2); o2 = hexadd(o2, i) }; CCI = i
      cn = CC[i]; if ((mn ~ /^cc/ || mn ~ /^ctest/) && i == 10) cn = "t"; if ((mn ~ /^cc/ || mn ~ /^ctest/) && i == 11) cn = "f"
      v = mn; sub(/%c/, cn, v)
      s2 = asn; sub(/%c/, cn, s2)
      expand(v ":" s2, enc, pp, map, o2, mod, imm, fl, tup, feat, shape)
    }
    return
  }
  wc = ""
  if (index(shape imm, "#") > 0) wc = "#"
  else if (index(shape imm, "$") > 0) wc = "$"
  else if (index(shape imm, "%") > 0) wc = "%"
  else if (index(shape imm, "&") > 0) wc = "&"
  if (wc != "") {
    nv = split(wc == "#" ? "b w d q" : wc == "$" ? "w d q" : wc == "%" ? "d q" : "w q", vars, " ")
    for (i = 1; i <= nv; i++) {
      letter = vars[i]
      bits = letter == "b" ? 8 : letter == "w" ? 16 : letter == "d" ? 32 : 64
      s2 = shape
      gsub("\\.[" wc "]", "." bits, s2)
      if (letter == "b") gsub("I[" wc "]", "Ib", s2)
      else gsub("I[" wc "]", "Iz" letter, s2)
      gsub("[" wc "]", letter, s2)
      o2 = opc
      if (index(o2, "/1") > 0) { sub(/\/1/, "", o2); if (letter != "b") o2 = hexadd(o2, 1) }
      f2 = fl
      if (letter == "w") f2 = f2 "6"
      if (letter == "q" && wc != "&") f2 = f2 "W"
      i2 = imm
      if (imm == "i" wc) i2 = (letter == "b") ? "b" : "z"
      expand(mn ":" asn, enc, pp, map, o2, mod, i2, f2, tup, feat, s2)
    }
    return
  }
  if (index(shape, "^") > 0 || index(shape, "~") > 0 || index(shape, "'") > 0) {
    nl = split(enc == "E" ? "x y z" : "x y", lvs, " ")
    for (i = 1; i <= nl; i++) {
      lv = lvs[i]
      s2 = shape
      hb = lv == "x" ? 128 : lv == "y" ? 256 : 512
      gsub(/\.\^/, "." hb, s2); gsub(/\^/, lv, s2)
      gsub(/\.~/, "." (hb == 128 ? 64 : hb / 2), s2); gsub(/~/, (lv == "z" ? "y" : "x"), s2)
      gsub(/\.'/, "." (hb == 128 ? 32 : hb / 4), s2); gsub(/'/, (lv == "x" ? "x" : lv == "y" ? "x" : "x"), s2)
      f2 = fl
      if (lv == "y") f2 = f2 "L"
      if (lv == "z") f2 = f2 "Z"
      ft = feat
      if (index(feat, "|") > 0) { split(feat, tb, "|"); ft = (lv == "z") ? tb[1] : tb[2] }
      expand(mn ":" asn, enc, pp, map, opc, mod, imm, f2, tup, ft, s2)
    }
    return
  }
  addrow(mn, asn, enc, pp, map, opc, mod, imm, fl, tup, feat, shape)
}
function addrow(mn, asn, enc, pp, map, opc, mod, imm, fl, tup, feat, shape,   fparts, n, t, i, tk, flg, W, vv) {
  n = nrows++; R_cc[n] = CCI
  R_mn[n] = mn; R_as[n] = asn; R_enc[n] = enc; R_pp[n] = pp; R_map[n] = map; R_opc[n] = opc; R_mod[n] = mod; R_imm[n] = imm
  R_fl[n] = fl; R_tup[n] = tup; R_feat[n] = feat; R_shape[n] = shape
  if (!(mn in NM)) { NM[mn] = nnames; NMOFF[mn] = nameoff; nameoff += length(mn) + 1; NMLIST[nnames++] = mn }
  if (index(feat, "|") > 0) { split(feat, fparts, "|"); feat = index(fl, "Z") ? fparts[1] : fparts[2]; R_feat[n] = feat }
  if (!(feat in FT)) { FT[feat] = nfeat; FTLIST[nfeat++] = feat }
}
# ---- row encoding
function rowbytes(n,   scc, r2, sz32, k, p, m, md, ex, im, fl, f, tp, nt, tk, i, flags, vv, tm) {
  k = R_enc[n] == "L" ? 0 : R_enc[n] == "V" ? 1 : R_enc[n] == "X" ? 3 : R_enc[n] == "A" ? 4 : 2
  p = R_pp[n] == "66" ? 1 : R_pp[n] == "f3" ? 2 : R_pp[n] == "f2" ? 3 : 0
  m = R_map[n] == "0f" ? 1 : R_map[n] == "38" ? 2 : R_map[n] == "3a" ? 3 : R_map[n] == "m4" ? 4 : R_map[n] == "m5" ? 5 : R_map[n] == "m6" ? 6 : R_map[n] == "x8" ? 8 : R_map[n] == "x9" ? 9 : R_map[n] == "xa" ? 10 : 0
  md = 0; ex = 0
  tm = R_mod[n]
  if (tm == "r") md = 1
  else if (tm == "o") md = 3
  else if (tm ~ /^[0-7]$/) { md = 2; ex = tm + 0 }
  else if (tm ~ /^f[0-9a-fA-F][0-9a-fA-F]$/) { md = 4; ex = hex(substr(tm, 2)) }
  else if (tm ~ /^r[0-9a-fA-F][0-9a-fA-F]$/) { md = 1; ex = hex(substr(tm, 2)) }
  im = R_imm[n]
  im = im == "-" ? 0 : im == "b" ? 1 : im == "w" ? 2 : im == "d" ? 3 : im == "q" ? 4 : im == "z" ? 5 : im == "j8" ? 6 : im == "j32" ? 7 : im == "is4" ? 8 : im == "wb" ? 9 : im == "far" ? 10 : im == "sfx" ? 11 : -1
  fl = R_fl[n]; f = 0
  if (index(fl, "W")) f += 1
  if (index(fl, "6")) f += 2
  if (index(fl, "L")) f += 4
  if (index(fl, "Z")) f += 8
  if (index(fl, "s")) f += 64
  if (index(fl, "v")) f += 128
  nt = split(R_shape[n], tk, ",")
  vv = 0; sz32 = 0
  for (i = 1; i <= nt; i++) {
    t = tk[i]
    if (substr(t, 1, 1) == "R" && substr(t, 2, 1) == "b") f += 16
    if ((substr(t, 1, 1) == "M" || substr(t, 1, 1) == "O") && substr(t, 2, 1) == "b") f += 32
    if (substr(t, 1, 1) == "V") vv = 1
    if (R_enc[n] == "L" && (R_feat[n] ~ /^(base|popcnt|abm|bmi1|bmi2|movbe|cx8|rdrand|rdseed)$/) && index("RMOX", substr(t, 1, 1)) && substr(t, 2, 1) == "d" && t !~ /\.16$/) sz32 = 1
  }
  tp = R_tup[n] == "-" ? 0 : R_tup[n] + 0
  if (index(R_fl[n], "3")) sz32 = 1
  scc = index(R_fl[n], "c") ? 4 : 0; r2 = index(R_fl[n], "2") ? 8 : 0
  return sprintf("%d,%d,%d,0x%s,%d,%d,%d,%d,%d,%d", k, p, m, R_opc[n], md, ex, im, f, tp, vv + 2 * sz32 + scc + r2)
}
# ---- test case generation
function gpool_init(   i, ccl) {
  split("o no b ae e ne be a s ns p np l ge le g", ccl, " "); for (i = 1; i <= 16; i++) CC[i - 1] = ccl[i]
  split("al cl dl bl spl bpl sil dil r8b r9b r10b r11b r12b r13b r14b r15b", GBL, " ")
  split("ax cx dx bx sp bp si di r8w r9w r10w r11w r12w r13w r14w r15w", GWL, " ")
  split("eax ecx edx ebx esp ebp esi edi r8d r9d r10d r11d r12d r13d r14d r15d", GDL, " ")
  split("rax rcx rdx rbx rsp rbp rsi rdi r8 r9 r10 r11 r12 r13 r14 r15", GQL, " ")
  for (i = 1; i <= 16; i++) { GB[i - 1] = GBL[i]; GW[i - 1] = GWL[i]; GD[i - 1] = GDL[i]; GQ[i - 1] = GQL[i] }
  for (i = 16; i < 32; i++) { GB[i] = "r" i "b"; GW[i] = "r" i "w"; GD[i] = "r" i "d"; GQ[i] = "r" i }
  split("es cs ss ds fs gs", SEGL, " ")
  for (i = 1; i <= 6; i++) SEG[i - 1] = SEGL[i]
  split("0 2 3 4 8", CRL, " "); split("0 2 3 4 5", SGL, " ")
  for (i = 1; i <= 5; i++) { CRN[i - 1] = CRL[i]; SGN[i - 1] = SGL[i] }
  NP = split("0:-1:0:0 3:-1:0:127 4:-1:0:0 4:-1:0:-128 5:-1:0:0 5:-1:0:128 12:-1:0:0 13:-1:0:0 13:-1:0:4096 15:-1:0:-129 1:2:0:0 1:2:1:16 8:9:2:64 3:13:3:256 4:0:0:2147483647 14:15:2:-2147483648 -1:2:3:4660 -1:-1:0:4096 -2:-1:0:32 -2:-1:0:-256 0:-1:0:64 0:-1:0:128 0:-1:0:-128 0:-1:0:-192 0:-1:0:8128 0:-1:0:8192 0:-1:0:-8192 0:-1:0:-8256 12:11:1:2032 9:5:2:0 13:12:0:0 7:6:1:-8", MP, " ")
  NP32 = split("0:-1:0:0 3:-1:0:127 4:-1:0:0 4:-1:0:-128 5:-1:0:0 5:-1:0:128 3:1:0:0 1:2:1:16 6:7:2:64 3:5:3:256 4:0:0:2147483647 7:6:2:-2147483648 -1:2:3:4660 -1:-1:0:4096 0:7:0:-8", MP32, " ")
  NP16 = split("3:-1:0:0 3:6:0:0 3:7:0:5 5:6:0:127 5:7:0:-128 5:-1:0:0 5:-1:0:300 6:-1:0:0 7:-1:0:-1000 3:-1:0:128 -1:-1:0:4660 6:-1:0:127 3:6:0:-129 5:7:0:200", MP16, " ")
  NPX = split("16:-1:0:0 17:18:1:16 31:30:3:-128 24:-1:0:4096 16:31:2:0 8:25:0:127 20:-1:0:-129", MPX, " ")
  split("256 -512 1000 -300 4096 2000", J16, " ")
  split(" cf zf of,cf sf,zf of,sf,zf,cf", DFVX, " "); DFVT[1] = ""; DFVT[2] = "cf"; DFVT[3] = "zf"; DFVT[4] = "of,cf"; DFVT[5] = "sf,zf"; DFVT[6] = "of,sf,zf,cf"; DFVN[1] = 0; DFVN[2] = 1; DFVN[3] = 2; DFVN[4] = 9; DFVN[5] = 6; DFVN[6] = 15
  split("0x5 0x7f 0x80 0xff 0x1f 0x3f 0x2 0x4 0xaa 0x55", IB, " ")
  split("5 127 -128 -1 -5 100 8 -100", IS, " ")
  split("0x1234 0x8000 0xffff 0x100 0x7fff 0xc3", IW, " ")
  split("0x80 0x1234 0x8000 -0x81", IZW, " ")
  split("0x80 0x100 0x12345678 0x7fffffff -0x81 -0x12345678 0xfffffeff 0x8000", IZD, " ")
  split("0x80 0x12345678 -0x81 0x7fffffff -0x7fffffff 0x1000", IZQ, " ")
  split("0x123456789abcdef0 0x8000000000000000 0x100000000 0xffffffffffffffff", IQ, " ")
  split("0x12345678 0x80000000 0x7fffffff 0x1 0xdeadbeef", ID, " ")
  split("-128 -5 0 5 127 20 -100 64", J8, " ")
  split("256 -512 74565 -300 1000 4096", J32, " ")
}
function imm_pick(kind, c, inp,   v) {
  # returns text in IMM_TXT and hex input in IMM_INP
  if (kind == "b") v = IB[c % 10 + 1]
  else if (kind == "s") v = IS[c % 8 + 1]
  else if (kind == "w") v = IW[c % 6 + 1]
  else if (kind == "zw") v = IZW[c % 4 + 1]
  else if (kind == "zd") v = IZD[c % 8 + 1]
  else if (kind == "zq") v = IZQ[c % 6 + 1]
  else if (kind == "q") v = IQ[c % 4 + 1]
  else if (kind == "d") v = ID[c % 5 + 1]
  else v = "0x1"
  IMM_TXT = v
  if (substr(v, 1, 1) == "-") IMM_INP = (substr(v, 2, 2) == "0x" ? "-" substr(v, 4) : "-" xs(substr(v, 2) + 0))
  else if (substr(v, 1, 2) == "0x") IMM_INP = substr(v, 3)
  else IMM_INP = xs(v + 0)
}
function memtext(base, idx, scale, disp, bt, it,   s, d) {
  s = ""
  if (base == -2) s = "rip"
  else if (base >= 0) s = rname(bt, base)
  if (idx >= 0) s = s (s == "" ? "" : "+") rname(it, idx) (bt == "w" ? "" : "*" (2 ^ scale))
  if (disp != 0) { d = (disp < 0) ? "-0x" xs(-disp) : "0x" xs(disp); s = s ((disp > 0 && s != "") ? "+" : "") d; if (s == d && disp > 0) s = d }
  if (s == "") s = "0"
  return "[" s "]"
}
function gencases1(n, md,   ntx, dix, nfv, asn2, eb, isn, mdo, out, inp, npm, bt, mpl, cl, p, txt, cf, id, nc2, anyhigh, bcapp, rdone, rg0, rR, rV, ar2, ers, sae, sv, nt, tk, i, c, nc, enc, fl, nm, t, sl, ty, bits, rg, text, opn, mp, bs, ix, sc, dp, usemem, memok, regok, line, f_reg, f_rm, f_vv, f_mode, f_base, f_idx, f_scale, f_flags, f_seg, f_aaa, f_rnd, f_disp, f_imm, f_imm2, ar, vs, dest_mem, pre, post, kvar, pfx, immv, mtxt, vsib, hasR, hasV, hasM, hasO, ij, lenj, jt, kmask, rr, vi, bc, nopt) {
  fl = R_fl[n]; enc = R_enc[n]
  if (md == 1 || md == 2) { mdo = md } else mdo = 0
  out = (md == 1) ? asmout32 : (md == 2) ? asmout16 : asmout; inp = (md == 1) ? inpout32 : (md == 2) ? inpout16 : inpout
  if (index(fl, "D")) { out = decodeasm; inp = decodeinp }
  if (index(fl, "M")) { out = "/dev/null"; inp = decodeinp2 }
  nt = split(R_shape[n], tk, ",")
  if (R_shape[n] == "-") nt = 0
  nc = enc == "L" ? 48 : enc == "V" ? 56 : 70
  if (index(fl, "P") || index(fl, "k") || index(fl, "r")) nc = 20
  if (md == 1 || md == 2) nc = 10
  if (md == 3) nc = 8
  for (c = 0; c < nc; c++) {
    f_reg = 0; f_rm = 0; f_vv = 0; f_mode = 0; f_base = 0; f_idx = 0; f_scale = 0; f_flags = 0; f_seg = 0; f_aaa = 0; f_rnd = 0; f_disp = 0; f_imm = "0"; f_imm2 = "0"
    pre = ""; post = ""; opn = ""; immv = ""; dest_mem = 0; bc = 0
    # decide memory use for this instance
    memok = 0; regok = 1
    for (i = 1; i <= nt; i++) if (substr(tk[i], 1, 1) == "M") {
      if (substr(tk[i], 2, 1) == "m" || substr(tk[i], 2, 1) == "v") { memok = 1; regok = 0 }
      else if (index(tk[i], ".")) memok = 1
      else regok = 1
    }
    if (index(fl, "N") || ((md == 1 || md == 2) && index(fl, "1"))) { if (memok) regok = 0 }
    usemem = 0
    if (memok && (!regok || (c % 2) == 1)) usemem = 1
    ers = ((index(fl, "S") && index(fl, "Z")) || index(fl, "T")); sae = ((index(fl, "A") && index(fl, "Z")) || index(fl, "U"))
    rr = ((ers || sae) && (c % 2) == 0) ? 1 : 0
    if (rr) { if (!regok && memok) continue; usemem = 0 }
    # k-mask / rounding / prefix modifiers
    kmask = 0
    if (index(fl, "K") && (c % 4) == 1) kmask = 1
    if (index(fl, "K") && (c % 4) == 3) kmask = 2
    if (index(fl, "Q")) kmask = 1
    if (kmask == 2 && substr(tk[1], 2, 1) == "k") kmask = 1
    if (index(fl, "C") && usemem && (c % 3) == 2) bc = 1
    if (md == 1) mp = MP32[(c * 3 + int(c / 2)) % NP32 + 1]; else if (md == 2) mp = MP16[(c * 3 + int(c / 2)) % NP16 + 1]; else if (md == 3 || (R_enc[n] == "A" && (c % 3) == 0)) mp = MPX[(c * 3 + int(c / 2)) % NPX + 1]; else mp = MP[(c * 3 + int(c / 2)) % NP + 1]
    bt = (md == 1) ? "d" : (md == 2) ? "w" : "q"
    split(mp, mpa, ":")
    pfx = ""; rdone = 0; anyhigh = 0; bcapp = 0; isn = 0
    nfv = ((index(fl, "f") && (c % 3) == 2) || index(fl, "F")) ? 1 : 0
    if (index(fl, "F") && (c % 2) == 0) continue
    vsib = 0
    nopt = 0
    for (i = 1; i <= nt; i++) {
      t = tk[i]; sl = substr(t, 1, 1); ty = substr(t, 2, 1)
      bits = 0
      if (index(t, ".")) bits = substr(t, index(t, ".") + 1) + 0
      text = ""
      if (sl == "R" || sl == "V" || (sl == "M" && ty != "m" && ty != "v" && !usemem) || sl == "O") {
        rg = rrange(ty, enc)
        if (sl == "R") ar = (c * 7 + 3) % rg
        else if (sl == "V") ar = (c * 7 + 3 + 3 + c) % rg
        else if (sl == "M") { ar = (c * 7 + 3 + 5 + 2 * c) % rg; if (index(fl, "j") && ar >= 8) ar -= 8 }
        else ar = (c * 7 + 3 + 1 + c) % rg
        if (ty == "t") { if (sl == "R") ar = c % 8; else if (sl == "V") ar = (c + 3) % 8; else ar = (c + 5) % 8 }
        if (enc == "E" && md != 1 && (ty == "x" || ty == "y" || ty == "z") && !(kmask > 0 || bc || rr || index(fl, "Z"))) { if (sl == "R" || (sl == "V" && !(R_shape[n] ~ /(^|,)R[xyz]/)) || (sl == "M" && !(R_shape[n] ~ /(^|,)[RV][xyz]/))) ar = 16 + ar % 16 }
        if ((ty == "x" || ty == "y" || ty == "z") && ar >= 16 && md != 1) anyhigh = 1
        if (md == 1 || md == 2) ar = (ty == "b") ? ar % 4 : ar % 8
        if (md == 3 && (ty == "b" || ty == "w" || ty == "d" || ty == "q")) ar = 16 + (ar * 3 + c) % 16
        if (index(fl, "e") && ty == "k") ar = 2 * (ar % 3)
        if (index(fl, "u")) { rg0 = (c * 7 + 3) % rg; if (sl == "V") ar = (rg0 + 1) % rg; if (sl == "M") ar = (rg0 + 9) % rg; if (ar == 4 && (ty == "q" || ty == "d")) ar = 6 }
        if (sl == "O" && (R_shape[n] ~ /X[bwdq]0/) && ar == 0) ar = 1
        if ((ty == "b" || ty == "w" || ty == "d" || ty == "q") && ar == 0 && (index(fl, "0") || (sl == "M" && (R_shape[n] ~ /(^|,)I/)))) ar = 1
        if (ty == "s" && ar == 0 && sl != "X") ar = 1
        text = rname(ty, regnum(ty, ar))
        if (sl == "R") f_reg = regnum(ty, ar)
        else if (sl == "V") f_vv = ar
        else { f_rm = regnum(ty, ar); f_mode = 0 }
        if (i == 1 && kmask > 0 && R_enc[n] == "E") { text = text "{k" ((c % 7) + 1) "}"; f_aaa = (c % 7) + 1; if (kmask == 2) { text = text "{z}"; f_flags += 4 } }
      } else if (sl == "M") {
        f_mode = 1
        if (ty == "v") {
          vsib = 1
          it = substr(t, 3, 1)
          bits = substr(t, index(t, ".") + 1) + 0
          rg = rrange(it, enc)
          f_base = (c * 5 + 1) % 16; f_idx = (c * 3 + 5) % rg; f_scale = c % 4
          if (md == 1) { f_base = f_base % 8; f_idx = f_idx % 8 }
          rg0 = (enc == "E") ? 32 : 16; rR = (c * 7 + 3) % rg0; rV = (c * 7 + 6 + c) % rg0
          while (f_idx == rR || f_idx == rV) f_idx = (f_idx + 1) % rg
          f_disp = (c % 3 == 0) ? 0 : (c % 3 == 1) ? 8 : -16
          if (R_enc[n] == "E") f_disp = (c % 3 == 0) ? 0 : (c % 3 == 1) ? 32 : -64
          mtxt = memtext(f_base, f_idx, f_scale, f_disp, bt, it)
          text = (bits > 0 ? sz(bits) " ptr " : "") mtxt
        } else {
          f_base = mpa[1] + 0; f_idx = mpa[2] + 0; f_scale = mpa[3] + 0; f_disp = mpa[4] + 0
          if (f_base == -1) f_base = 255; if (f_base == -2) f_base = 254
          if (f_idx == -1) f_idx = 255
          if (f_base == 255 && f_idx == 255 && kmask > 0) f_base = 0
          if (index(fl, "s") && f_base == 254) f_base = 3
          if (index(fl, "M")) { if (f_base == 254 || (f_base == 255 && f_idx == 255)) f_base = 3; if ((f_base == 5 || f_base == 13) && f_disp == 0) f_disp = 8 }
          mtxt = memtext(f_base == 255 ? -1 : f_base == 254 ? -2 : f_base, f_idx == 255 ? -1 : f_idx, f_scale, f_disp, bt, bt)
          if (md == 0 && index(fl, "P") && (c % 5) == 3 && f_base != 254 && f_base != 255) {
            mtxt = memtext(f_base, f_idx == 255 ? -1 : f_idx, f_scale, f_disp, "d", "d"); f_flags += 16
          }
          if (md == 0 && index(fl, "P") && (c % 5) == 4) { pfx = "fs:"; f_seg = 100 }
          text = (bits > 0 ? sz(bits) " ptr " : "") pfx mtxt
          if (bc && !(f_base == 255 && f_idx == 255)) {
            f_flags += 2; bcapp = 1
            eb = (R_tup[n] == 15) ? 16 : (index(fl, "W") ? 64 : 32); text = sz(eb) " ptr " mtxt "{1to" ((index(fl, "Z") ? 512 : index(fl, "L") ? 256 : 128) / eb / (R_tup[n] == 13 ? 2 : 1)) "}"
          }
        }
        if (i == 1) dest_mem = 1
        if (i == 1 && kmask > 0 && R_enc[n] == "E") { text = text "{k" ((c % 7) + 1) "}"; f_aaa = (c % 7) + 1 }
      } else if (sl == "S") {
        ar = (c * 7 + 9) % (md == 1 ? 8 : 16)
        text = rname(ty, ar); f_imm = xs(ar * 16)
      } else if (sl == "I") {
        ty = substr(t, 2)
        if (ty == "b") imm_pick("b", c)
        else if (ty == "s") imm_pick("s", c)
        else if (ty == "w") imm_pick("w", c)
        else if (ty == "zw") imm_pick("zw", c)
        else if (ty == "zd") imm_pick("zd", c)
        else if (ty == "zq") imm_pick("zq", c)
        else if (ty == "q") imm_pick("q", c)
        else imm_pick("d", c)
        text = IMM_TXT
        if (R_imm[n] == "wb" && isn > 0) f_imm2 = IMM_INP; else f_imm = IMM_INP
        isn++

      } else if (sl == "J") {
        ty = substr(t, 2)
        lenj = R_len[n]
        if (ty == "8") { ij = J8[c % 8 + 1] + 0; lenj = lenj + 1 } else { ij = (md == 2 ? J16[c % 6 + 1] : J32[c % 6 + 1]) + 0; lenj = lenj + (md == 2 ? 2 : 4) }
        text = ".+" (lenj + ij)
        f_imm = (ij < 0) ? "-" xs(-ij) : xs(ij)
      } else if (sl == "X") {
        text = rname(substr(t, 2, 1), substr(t, 3) + 0)
      } else if (sl == "=") {
        text = substr(t, 2)
        if (text == "far") { text = "0x10:0x12345678"; f_imm = "12345678"; f_imm2 = "10" }
        if (text == "moffs") { text = "ds:0x1122334455667788"; f_imm = "1122334455667788" }
      }
      if (sl == "I" && i == nt && rr) opn = opn ", {" (sae ? "sae" : (c % 4 == 0 ? "rn-sae" : "rz-sae")) "}"; rdone = (rr && sl == "I" && i == nt) ? 1 : rdone
      opn = opn (i > 1 ? ", " : " ") text
    }
    if (rr) { if (!rdone) opn = opn ", {" (sae ? "sae" : (c % 4 == 0 ? "rn-sae" : "rz-sae")) "}"; f_flags += 8; f_rnd = sae ? 0 : (c % 4 == 0 ? 0 : 3) }
    if (index(fl, "k") && usemem && (c % 4) == 2) { pre = "lock "; f_flags += 32 }
    if (index(fl, "r")) { if (c % 3 == 1) { pre = "rep "; f_flags += 64 } else if (c % 3 == 2) { pre = "repne "; f_flags += 128 } }
    if (enc == "E" && !(kmask > 0 || bcapp || rr || index(fl, "Z") || anyhigh)) continue
    asn2 = R_as[n]; gsub(/_/, " ", asn2)
    if (index(fl, "c")) { dix = c % 6; asn2 = asn2 " {dfv=" DFVT[dix + 1] "}"; f_aaa = R_cc[n]; f_rnd = DFVN[dix + 1] }
    if (nfv) { pre = pre "{nf} "; f_rnd += 16 }
    if (index(fl, "g")) f_rnd += 16
    print "    " pre asn2 opn > out
    line = sprintf("%x %x %x %x %x %x %x %x %x %x %x %x %s %s %s %x", n, f_reg, f_rm, f_vv, f_mode, f_base, f_idx, f_scale, f_flags, f_seg, f_aaa, f_rnd, (f_disp < 0 ? "-" xs(-f_disp) : xs(f_disp)), f_imm, f_imm2, (md == 1 ? 1 : md == 2 ? 2 : 0))
    gsub(/( 0)+$/, "", line)
    print line > inp
    if (index(fl, "M")) { ntx = asn2 opn; gsub(/, /, ",", ntx); print ntx > decodeexp2 }
  }
}
function gencases(n,   fl, enc, sh, q64) {
  fl = R_fl[n]; enc = R_enc[n]; sh = R_shape[n]
  if (index(fl, "X")) return
  if (index(fl, "Y")) { gencases1(n, 1); return }
  gencases1(n, 0)
  q64 = (index(fl, "W") || index(fl, "q") || (sh ~ /(^|,)[RMVOX]q/) || R_feat[n] ~ /^(prefetchi|raoint|cmpccxadd|wrmsrns|msrlist|lkgs|tsxldtrk|invlpgb|sevsnp|fred|ptwrite|hreset|pconfig|sgx|movrs)$/) ? 1 : 0
  if (enc == "L" && !q64 && !index(fl, "n")) { gencases1(n, 1); gencases1(n, 2) }
  if ((enc == "V" || enc == "E" || enc == "X") && !(sh ~ /(^|,)[RMVOX]q/) && R_feat[n] !~ /^(amx|cmpccxadd|avx10_2_movrs)/ && !index(fl, "n") && !index(fl, "M")) gencases1(n, 1)
  if (enc == "L" && (R_map[n] == "-" || R_map[n] == "0f") && (sh ~ /(^|,)[RMO][bwdq]/) && !(sh ~ /(^|,)[RMVOX][xyzkpstceg]/) && !index(fl, "n")) gencases1(n, 3)
}
BEGIN { gpool_init(); nrows = 0; nnames = 0; nfeat = 0; nameoff = 0; bad = 0 }
{ feed($0) }
END {
  if (bad) exit 1
  if (mode == "count") { print nrows; exit 0 }
  if (mode == "table") {
    print "# =============================================================================\n# encoder_tables.inc : GENERATED by platform/vdk/tools/encoder_forms.awk from encoder_forms_*.table (do not edit)."
    print "# Row (16 bytes): kind pp map opcode modrm ext imm flags tuple vvvv | u16 feature | u32 name offset.\n# =============================================================================\n.equ ENC_FORMS, " nrows "\n.equ ENC_FEATS, " nfeat "\n.section .rodata\n.balign 16\nprim_enc_rows:"
    for (i = 0; i < nrows; i++) { print "    .byte " rowbytes(i) "\n    .short " FT[R_feat[i]] "\n    .long " NMOFF[R_mn[i]] }
    for (i = 0; i < nrows; i++) { sg = R_shape[i]; gsub(/,/, "_", sg); gsub(/\./, "m", sg); gsub(/=/, "lit", sg); if (sg == "-") sg = "none"; sy = "ENC_" R_mn[i] "_" sg; if (sy in SYM) { SYM[sy]++; sy = sy "_dup" SYM[sy] } else SYM[sy] = 1; print ".equ " sy ", " i }
    print "prim_enc_names:"
    for (i = 0; i < nnames; i++) print "    .asciz \"" NMLIST[i] "\""
    print "prim_enc_feature_names:"
    for (i = 0; i < nfeat; i++) print "    .asciz \"" FTLIST[i] "\""
    print ".text"
    exit 0
  }
  if (mode == "classes" || mode == "classtext") {
    nc2 = 0
    while ((getline cl < classfile) > 0) {
      if (cl ~ /^;/ || cl ~ /^[ \t]*$/) continue
      p = index(cl, "|")
      txt = substr(cl, p + 1); sub(/^ +/, "", txt)
      split(substr(cl, 1, p - 1), cf, " ")
      if (mode == "classtext") { print "    " txt; continue }
      id = -1
      for (i = 0; i < nrows; i++) if (R_mn[i] == cf[2] && R_shape[i] == cf[3] && R_enc[i] != "A") { id = i; break }
      if (id < 0) { print "encoder_classes: no form for " cf[1] " (" cf[2] " " cf[3] ")" > "/dev/stderr"; exit 1 }
      cname[nc2] = cf[1]
      crow[nc2++] = sprintf("    .long %d\n    .byte %d,%d,%d,%d,%d,255,0,%d\n    .long %d", id, cf[4], cf[5], cf[6], cf[7], cf[8], cf[9], cf[10])
    }
    if (mode == "classes") {
      print "# =============================================================================\n# emitter_forms_data.inc : GENERATED by platform/vdk/tools/encoder_forms.awk from encoder_classes.table (do not edit)."
      print "# Class row (16 bytes): u32 form id, reg, rm, vvvv, mode, base, index (255), scale, flags, u32 imm.\n# =============================================================================\n.equ EF_COUNT, " nc2
      for (i = 0; i < nc2; i++) print ".equ EF_" cname[i] ", " i
      print ".section .rodata\n.balign 16\nprim_ef_rows:"
      for (i = 0; i < nc2; i++) print crow[i]
      print ".text"
    }
    exit 0
  }
  if (mode == "cases") {
    for (i = 0; i < nrows; i++) {
      # length of opcode bytes for rel forms (jcc near has 0f)
      R_len[i] = (R_map[i] == "0f" ? 2 : 1) + (R_mod[i] ~ /^f[0-9A-Fa-f][0-9A-Fa-f]$/ ? 1 : 0)
      gencases(i)
    }
    exit 0
  }
  if (mode == "coverage") {
    print "| mnemonic | forms | encoding | feature | operand shapes (first forms) |\n| :-- | --: | :-- | :-- | :-- |"
    for (i = 0; i < nrows; i++) { cnt[R_mn[i]]++; if (!(R_mn[i] in first)) { first[R_mn[i]] = i; order[no++] = R_mn[i] } cls[R_mn[i]] = cls[R_mn[i]] (index(cls[R_mn[i]], R_enc[i]) ? "" : R_enc[i]) ; if (cnt[R_mn[i]] <= 3) shp[R_mn[i]] = shp[R_mn[i]] (cnt[R_mn[i]] > 1 ? "; " : "") R_shape[i]; if (index(ftl[R_mn[i]], R_feat[i]) == 0) ftl[R_mn[i]] = ftl[R_mn[i]] (ftl[R_mn[i]] == "" ? "" : " ") R_feat[i] }
    for (i = 0; i < no; i++) { m = order[i]; e = cls[m]; gsub(/L/, "legacy ", e); gsub(/V/, "vex ", e); gsub(/E/, "evex ", e); gsub(/X/, "xop ", e); gsub(/A/, "apx-evex ", e); print "| `" m "` | " cnt[m] " | " e " | " ftl[m] " | `" shp[m] "` |" }
    exit 0
  }
}
