# target_path.sh : sourced (POSIX sh). Maps a target id of targets.table to the folder of its kit below platform/vdk/dictionary:
# one folder per architecture family, below it one folder per operating system (and per variant of it: linux/gnu, windows/msvc); single-target families keep their own folder.
# target_path <target_id>  prints the relative folder (for example x86_64/linux/gnu); target_ns <target_id> prints it as a module path (x86_64::linux::gnu).
target_path() {
  case "$1" in
    x86_64_linux_*) echo "x86_64/linux/${1#x86_64_linux_}" ;;
    x86_64_windows_*) echo "x86_64/windows/${1#x86_64_windows_}" ;;
    x86_64_*) echo "x86_64/${1#x86_64_}" ;;
    ia_thirtytwo_*) echo "ia_thirtytwo/${1#ia_thirtytwo_}" ;;
    aarch64_*) echo "aarch64/${1#aarch64_}" ;;
    arm_*) echo "arm/${1#arm_}" ;;
    thumb_*) echo "arm/$1" ;;
    riscv64_*) echo "riscv64/${1#riscv64_}" ;;
    riscv_thirtytwo_*) echo "riscv_thirtytwo/${1#riscv_thirtytwo_}" ;;
    loongarch_*) echo "loongarch/${1#loongarch_}" ;;
    ppc_sixtyfour_le_*) echo "ppc/sixtyfour_le/${1#ppc_sixtyfour_le_}" ;;
    ppc_*) echo "ppc/${1#ppc_}" ;;
    mips_*) echo "mips/${1#mips_}" ;;
    sparc_*) echo "sparc/${1#sparc_}" ;;
    systemz_*) echo "systemz/${1#systemz_}" ;;
    wasm_thirtytwo_*) echo "wasm/thirtytwo/${1#wasm_thirtytwo_}" ;;
    wasm_sixtyfour_*) echo "wasm/sixtyfour/${1#wasm_sixtyfour_}" ;;
    amdgcn_navi_*) echo "amdgcn/navi/${1#amdgcn_navi_}" ;;
    amdgcn_*) echo "amdgcn/${1#amdgcn_}" ;;
    nvptx_*) echo "nvptx/${1#nvptx_}" ;;
    *) echo "$1" ;;
  esac
}
target_ns() { target_path "$1" | sed 's|/|::|g'; }
