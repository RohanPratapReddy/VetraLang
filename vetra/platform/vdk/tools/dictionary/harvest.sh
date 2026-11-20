#!/bin/sh
# harvest.sh <snippet> <target> [--variants LIST] [--keep DIR]
# Compiles a C or C++ snippet (<snippet>.c, <snippet>.cpp; a sibling <snippet>.ll replaces the generated LLVM IR)
# for the target at several variants, extracts function assembly and machine-code bytes and prints canonical rows:
#   catalog_id|target|variant|asm|hex|relocations|clobbers
# asm: normalized compiler assembly (\n = newline, \\ = backslash); hex: bytes in memory order;
# relocations: offset:type:symbol list (holes, offsets relative to the function); clobbers: registers mentioned.
# Variants: c_zero (-O0), c_two (-O2), c_pic (-O2 -fpic), ir_zero, ir_two (through LLVM IR and llc), gcc_zero, gcc_two.
# Failures are printed as comment lines "#fail|catalog_id|target|variant|reason".
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/common.sh"
CLANG="timeout 8 $CLANG"
snip=$1; tgt=$2; shift 2
variants=""; keep=""
while [ $# -gt 0 ]; do case $1 in --variants) variants=$2; shift 2;; --keep) keep=$2; shift 2;; *) shift;; esac; done
[ -n "$snip" ] && [ -n "$tgt" ] || { echo "usage: harvest.sh <snippet> <target>" >&2; exit 2; }
base=${snip%.c}; base=${base%.cpp}
lang=c; src=$base.c
[ -f "$base.cpp" ] && { lang=c++; src=$base.cpp; }
[ -f "$src" ] || { echo "no snippet $snip" >&2; exit 2; }
name=$(basename "$base")
id=pilot.$name
row=$(grep "^$tgt|" "$TARGETS") || { echo "unknown target $tgt" >&2; exit 2; }
oldifs=$IFS; IFS='|'; set -- $row; IFS=$oldifs
arch=$2; triple=$4; fmt=$5; en=$8; feat=${12}
cflags=$(feature_value "$feat" cflags); cpu=$(feature_value "$feat" cpu); attr=$(feature_value "$feat" attr)
cc=$(comment_chars "$arch")
[ "$fmt" = macho ] && [ "$arch" = aarch64 ] && cc=";"
le=0; [ "$en" = little ] && le=1
llflags=""; [ -n "$cpu" ] && llflags="-mcpu=$cpu"; [ -n "$attr" ] && llflags="$llflags -mattr=$attr"
if [ -z "$variants" ]; then
  variants="c_zero c_two ir_zero ir_two"
  case "$fmt" in elf|macho) case "$arch" in bpf|amdgcn|avr|msp430|xtensa|hexagon) ;; *) variants="$variants c_pic";; esac;; esac
  [ "$tgt" = x86_64_linux_gnu ] && variants="$variants gcc_zero gcc_two"
fi
if [ -n "$keep" ]; then WORK=$keep; else new_work; fi
w=$WORK/$tgt.$name
clangflags="--target=$triple $cflags -ffreestanding -fno-stack-protector -fno-exceptions -fno-asynchronous-unwind-tables -fno-unwind-tables -ffunction-sections -w"
[ $lang = c++ ] && clangflags="$clangflags -fno-rtti -nostdinc++"
std="-x c -std=gnu17"; [ $lang = c++ ] && std="-x c++ -std=gnu++17"

# extract <variant> <objfile> <asmfile> : print rows
extract() {
  v=$1; o=$2; s=$3
  if [ "$fmt" = ptx ]; then
    [ -s "$s" ] || return 1
    body=$(awk -v cc="$cc" '/^[ \t]*\/\//{next} {sub(/^[ \t]+/,""); gsub(/\\/,"\\\\"); b=b (b==""?"":"\\n") $0} END{print b}' "$s")
    printf '%s.module|%s|%s|%s|||\n' "$id" "$tgt" "$v" "$body"; return 0
  fi
  [ -s "$o" ] || return 1
  if [ "$fmt" = spirv ]; then
    printf '%s.module|%s|%s||%s||\n' "$id" "$tgt" "$v" "$(od -An -v -tx1 "$o" | tr -d ' \n')"; return 0
  fi
  symf=""
  if [ "$fmt" = macho ]; then "$LLVM/llvm-nm" -g --defined-only -n "$o" | awk '{print $1,$3}' > "$w.$v.sym"; symf="-v symfile=$w.$v.sym"; fi
  "$LLVM/llvm-objdump" -d -r "$o" 2>/dev/null | awk -v le=$le $symf -f "$HERE/objrows.awk" > "$w.$v.obj"
  [ -s "$w.$v.obj" ] || return 1
  names=$(cut -f1 "$w.$v.obj" | tr '\n' ',' | sed 's/,$//')
  if [ -s "$s" ]; then awk -v names="$names" -v cc="$cc" -v arch="$arch" -f "$HERE/asmfun.awk" "$s" "$s" > "$w.$v.fun"; else : > "$w.$v.fun"; fi
  awk -F'\t' -v id="$id" -v target="$tgt" -v variant="$v" -f "$HERE/rows.awk" "$w.$v.obj" "$w.$v.fun"
}
fail() { printf '#fail|%s|%s|%s|%s\n' "$id" "$tgt" "$1" "$2"; }

# cc_try <variant> <extra flags> : clang -S and -c, retrying without -fno-pic when the target rejects it
cc_try() {
  v=$1; shift; fl=$*
  for attempt in 1 2; do
    if $CLANG $clangflags $std $fl -S "$src" -o "$w.$v.s" 2>"$w.$v.err" && \
       { [ "$fmt" = ptx ] || $CLANG $clangflags $std $fl -c "$src" -o "$w.$v.o" 2>>"$w.$v.err"; }; then return 0; fi
    case "$fl" in *-fno-pic*) fl=$(printf '%s' "$fl" | sed 's/-fno-pic//');; *) break;; esac
  done
  return 1
}
for v in $variants; do
  case $v in
    c_zero) cc_try $v -O0 -fno-pic || { fail $v "$(grep -m1 'error' "$w.$v.err" | cut -c1-90)"; continue; };;
    c_two)  cc_try $v -O2 -fno-pic || { fail $v "$(grep -m1 'error' "$w.$v.err" | cut -c1-90)"; continue; };;
    c_pic)  cc_try $v -O2 -fpic || { fail $v "$(grep -m1 'error' "$w.$v.err" | cut -c1-90)"; continue; };;
    ir_zero|ir_two)
      if [ ! -s "$w.ir" ]; then
        if [ -f "$base.ll" ]; then cp "$base.ll" "$w.ir"
        else $CLANG $clangflags $std -O0 -Xclang -disable-O0-optnone -S -emit-llvm "$src" -o "$w.ir" 2>"$w.ir.err" || { fail $v "ir: $(grep -m1 'error' "$w.ir.err" | cut -c1-80)"; continue; }; fi
      fi
      lvl=-O0; irin=$w.ir
      if [ $v = ir_two ]; then lvl=-O2; timeout 8 "$LLVM/opt" -O2 -S "$w.ir" -o "$w.opt.ll" 2>/dev/null && irin=$w.opt.ll; fi
      timeout 8 "$LLVM/llc" -mtriple="$triple" $llflags $lvl --function-sections -filetype=asm "$irin" -o "$w.$v.s" 2>"$w.$v.err" && \
        { [ "$fmt" = ptx ] || timeout 8 "$LLVM/llc" -mtriple="$triple" $llflags $lvl --function-sections -filetype=obj "$irin" -o "$w.$v.o" 2>>"$w.$v.err"; } || { fail $v "llc: $(head -1 "$w.$v.err" | cut -c1-80)"; continue; };;
    gcc_zero|gcc_two)
      gl=-O0; [ $v = gcc_two ] && gl=-O2
      gcc=gcc; gstd="-x c -std=gnu17"; [ $lang = c++ ] && { gcc=g++; gstd="-x c++ -std=gnu++17 -fno-rtti"; }
      gf="-ffreestanding -fno-pic -fno-pie -fno-stack-protector -fno-exceptions -fno-asynchronous-unwind-tables -fno-unwind-tables -fcf-protection=none -ffunction-sections -w"
      $gcc $gf $gstd $gl -S "$src" -o "$w.$v.s" 2>"$w.$v.err" && $gcc $gf $gstd $gl -c "$src" -o "$w.$v.o" 2>>"$w.$v.err" || { fail $v "gcc: $(grep -m1 'error' "$w.$v.err" | cut -c1-80)"; continue; };;
    *) fail $v "unknown variant"; continue;;
  esac
  extract $v "$w.$v.o" "$w.$v.s" || fail $v "no function bytes"
done
[ -z "$keep" ] && clean_work
exit 0
