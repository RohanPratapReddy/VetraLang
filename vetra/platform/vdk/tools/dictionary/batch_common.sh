# batch_common.sh : shared target setup of the batch generators (sourced after common.sh, POSIX sh)
# target_setup <target_id> : sets T_ARCH T_OS T_TRIPLE T_FMT T_ABI T_BITS T_ENDIAN T_CPU T_ATTR T_CFLAGS T_MCF T_LLF T_CLANGFLAGS
target_setup() {
  row=$(grep "^$1|" "$TARGETS") || { echo "unknown target $1" >&2; return 1; }
  oldifs=$IFS; IFS='|'; set -- $row; IFS=$oldifs
  T_ID=$1; T_ARCH=$2; T_OS=$3; T_TRIPLE=$4; T_FMT=$5; T_ABI=$6; T_BITS=$7; T_ENDIAN=$8; feat=${12}
  T_CFLAGS=$(feature_value "$feat" cflags); T_CPU=$(feature_value "$feat" cpu); T_ATTR=$(feature_value "$feat" attr)
  T_MCF=""; [ -n "$T_CPU" ] && T_MCF="-mcpu=$T_CPU"; [ -n "$T_ATTR" ] && T_MCF="$T_MCF -mattr=$T_ATTR"
  T_CLANGFLAGS="--target=$T_TRIPLE $T_CFLAGS -ffreestanding -fno-stack-protector -fno-exceptions -fno-asynchronous-unwind-tables -fno-unwind-tables -ffunction-sections -w -ferror-limit=0"
  T_LE=0; [ "$T_ENDIAN" = little ] && T_LE=1
  return 0
}
# compiles_ok <file> : the snippet file compiles at -O0 and -O2 to an object (or PTX text) for the current target
compiles_ok() {
  for lv in -O0 -O2; do
    timeout 60 clang $T_CLANGFLAGS -x c -std=gnu17 $lv -fno-pic -c "$1" -o "$WORK/probe.o" 2>"$WORK/probe.err" || \
      timeout 60 clang $T_CLANGFLAGS -x c -std=gnu17 $lv -c "$1" -o "$WORK/probe.o" 2>"$WORK/probe.err" || return 1
  done
  return 0
}
