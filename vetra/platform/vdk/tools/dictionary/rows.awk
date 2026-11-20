# rows.awk : join object rows (file 1: name TAB hex TAB relocs) with assembly rows (file 2: name TAB body TAB regs)
# -v id=PREFIX -v target=T -v variant=V ; prints catalog_id|target|variant|asm|hex|relocations|clobbers
FNR == NR { split($0, a, "\t"); order[++n] = a[1]; hex[a[1]] = a[2]; rel[a[1]] = a[3]; next }
{ split($0, b, "\t"); asm[b[1]] = b[2]; reg[b[1]] = b[3] }
END {
  for (i = 1; i <= n; i++) {
    f = order[i]
    printf "%s.%s|%s|%s|%s|%s|%s|%s\n", id, f, target, variant, asm[f], hex[f], rel[f], reg[f]
  }
}
