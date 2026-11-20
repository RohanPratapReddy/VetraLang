# arch_keys.awk : normalizers shared by the dictionary generators (include with -f). The system tables name architectures and operating systems in their own spelling.
# akey(csv_arch) -> architecture key of targets.table column 2 (empty: no target in the matrix); okey(csv_os) -> os key of targets.table column 3 (any stays any).
function akey(a,   t) {
  if (a == "x86_64") return "x86_64"
  if (a == "x86_32") return "x86_32"
  if (a == "x86_16") return "x86_16"
  if (a == "ARM_64") return "aarch64"
  if (a == "ARM_32") return "arm32"
  if (a == "Thumb") return "thumb"
  if (a == "RISCV_64") return "riscv64"
  if (a == "RISCV_32") return "riscv32"
  if (a == "LoongArch64") return "loongarch64"
  if (a == "PPC64LE") return "powerpc64le"
  if (a == "PPC32") return "powerpc"
  if (a == "S390X") return "s390x"
  if (a == "MIPS64") return "mips64"
  if (a == "MIPS32") return "mips"
  if (a == "SPARCV9") return "sparcv9"
  if (a == "WASM32") return "wasm32"
  if (a == "WASM64") return "wasm64"
  if (a == "BPF") return "bpf"
  if (a == "Hexagon") return "hexagon"
  if (a == "M68K") return "m68k"
  if (a == "AVR") return "avr"
  if (a == "MSP430") return "msp430"
  if (a == "Xtensa") return "xtensa"
  if (a == "PTX") return "nvptx64"
  if (a ~ /^SPIRV/) return "spirv64"
  if (a ~ /^AMDGCN-/) return "amdgcn." substr(a, 8)
  if (a == "any") return "any"
  return ""
}
function okey(o) {
  o = tolower(o)
  if (o == "macos") return "macos"
  if (o == "any" || o == "linux" || o == "windows" || o == "ios" || o == "android" || o == "freebsd" || o == "openbsd" || o == "netbsd") return o
  return "none"
}
function csv(line, f,   n, i, ch, q, cur) { n = 0; cur = ""; q = 0
  for (i = 1; i <= length(line); i++) { ch = substr(line, i, 1)
    if (ch == "\"") { if (q && substr(line, i + 1, 1) == "\"") { cur = cur "\""; i++ } else q = !q }
    else if (ch == "," && !q) { f[++n] = cur; cur = "" } else cur = cur ch }
  f[++n] = cur; return n }
