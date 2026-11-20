# targets.spec : candidate matrix input of probe_targets.sh
# target_id|arch|os|triple|object_format|abi|pointer_bits|endian|cflags|cpu|notes
x86_64_linux_gnu|x86_64|linux|x86_64-unknown-linux-gnu|elf|sysv|64|little|||
x86_64_linux_musl|x86_64|linux|x86_64-unknown-linux-musl|elf|sysv|64|little|||
x86_64_windows_msvc|x86_64|windows|x86_64-pc-windows-msvc|coff|win64|64|little|||
x86_64_windows_gnu|x86_64|windows|x86_64-w64-windows-gnu|coff|win64|64|little|||
x86_64_macos|x86_64|macos|x86_64-apple-macos|macho|sysv|64|little|||
x86_64_freebsd|x86_64|freebsd|x86_64-unknown-freebsd|elf|sysv|64|little|||
x86_64_openbsd|x86_64|openbsd|x86_64-unknown-openbsd|elf|sysv|64|little|||
x86_64_netbsd|x86_64|netbsd|x86_64-unknown-netbsd|elf|sysv|64|little|||
x86_64_android|x86_64|android|x86_64-unknown-linux-android|elf|sysv|64|little|||
ia_thirtytwo_linux|x86_32|linux|i686-unknown-linux-gnu|elf|cdecl|32|little|||
ia_thirtytwo_windows|x86_32|windows|i686-pc-windows-msvc|coff|cdecl|32|little|||
ia_thirtytwo_freebsd|x86_32|freebsd|i686-unknown-freebsd|elf|cdecl|32|little|||
ia_thirtytwo_android|x86_32|android|i686-unknown-linux-android|elf|cdecl|32|little|||
aarch64_linux|aarch64|linux|aarch64-unknown-linux-gnu|elf|aapcs|64|little|||
aarch64_windows|aarch64|windows|aarch64-pc-windows-msvc|coff|aapcs_win|64|little|||
aarch64_macos|aarch64|macos|aarch64-apple-macos|macho|aapcs_apple|64|little|||
aarch64_ios|aarch64|ios|aarch64-apple-ios|macho|aapcs_apple|64|little|||
aarch64_freebsd|aarch64|freebsd|aarch64-unknown-freebsd|elf|aapcs|64|little|||
aarch64_openbsd|aarch64|openbsd|aarch64-unknown-openbsd|elf|aapcs|64|little|||
aarch64_netbsd|aarch64|netbsd|aarch64-unknown-netbsd|elf|aapcs|64|little|||
aarch64_android|aarch64|android|aarch64-unknown-linux-android|elf|aapcs|64|little|||
arm_linux_gnueabihf|arm32|linux|armv7-unknown-linux-gnueabihf|elf|aapcs_hf|32|little|||
arm_android|arm32|android|armv7-unknown-linux-androideabi|elf|aapcs_hf|32|little|||
arm_freebsd|arm32|freebsd|armv7-unknown-freebsd|elf|aapcs_hf|32|little|||
arm_windows|arm32|windows|armv7-pc-windows-msvc|coff|aapcs_win|32|little|||
thumb_linux_gnueabihf|thumb|linux|thumbv7-unknown-linux-gnueabihf|elf|aapcs_hf|32|little|||
riscv64_linux|riscv64|linux|riscv64-unknown-linux-gnu|elf|lp64d|64|little|||
riscv64_freebsd|riscv64|freebsd|riscv64-unknown-freebsd|elf|lp64d|64|little|||
riscv64_openbsd|riscv64|openbsd|riscv64-unknown-openbsd|elf|lp64d|64|little|||
riscv_thirtytwo_linux|riscv32|linux|riscv32-unknown-linux-gnu|elf|ilp_thirtytwo_d|32|little|||
loongarch_sixtyfour_linux|loongarch64|linux|loongarch64-unknown-linux-gnu|elf|lp64d|64|little|||
ppc_sixtyfour_le_linux|powerpc64le|linux|powerpc64le-unknown-linux-gnu|elf|elfv_two|64|little|||
ppc_sixtyfour_le_freebsd|powerpc64le|freebsd|powerpc64le-unknown-freebsd|elf|elfv_two|64|little|||
ppc_linux|powerpc|linux|powerpc-unknown-linux-gnu|elf|sysv_ppc|32|big|||
systemz_linux|s390x|linux|s390x-unknown-linux-gnu|elf|systemz|64|big|||
mips_sixtyfour_linux|mips64|linux|mips64-unknown-linux-gnuabi64|elf|n_sixtyfour|64|big|||
mips_linux|mips|linux|mips-unknown-linux-gnu|elf|o_thirtytwo|32|big|||
sparc_vnine_linux|sparcv9|linux|sparcv9-unknown-linux-gnu|elf|sparc_v_nine|64|big|||
wasm_thirtytwo_wasi|wasm32|wasi|wasm32-unknown-wasi|wasm|wasm_basic|32|little|||
wasm_thirtytwo_unknown|wasm32|unknown|wasm32-unknown-unknown|wasm|wasm_basic|32|little|||
wasm_sixtyfour_wasi|wasm64|wasi|wasm64-unknown-wasi|wasm|wasm_basic|64|little|||
wasm_sixtyfour_unknown|wasm64|unknown|wasm64-unknown-unknown|wasm|wasm_basic|64|little|||
bpf|bpf|none|bpfel-unknown-none|elf|bpf|64|little|||
hexagon|hexagon|none|hexagon-unknown-elf|elf|hexagon|32|little|||
m_six_eight_k|m68k|linux|m68k-unknown-linux-gnu|elf|m_six_eight_k|32|big|||
avr|avr|none|avr-unknown-unknown|elf|avr|16|little|-mmcu=atmega328p|atmega328p|
msp_four_thirty|msp430|none|msp430-none-elf|elf|msp_four_thirty|16|little|||
xtensa|xtensa|none|xtensa-unknown-elf|elf|xtensa|32|little|||
amdgcn_vega|amdgcn|amdhsa|amdgcn-amd-amdhsa|elf|amdgpu|64|little|-mcpu=gfx900 -nogpulib|gfx900|accelerator gfx900
amdgcn_navi_a|amdgcn|amdhsa|amdgcn-amd-amdhsa|elf|amdgpu|64|little|-mcpu=gfx1030 -nogpulib|gfx1030|accelerator gfx1030
amdgcn_navi_b|amdgcn|amdhsa|amdgcn-amd-amdhsa|elf|amdgpu|64|little|-mcpu=gfx1100 -nogpulib|gfx1100|accelerator gfx1100
nvptx_volta|nvptx64|cuda|nvptx64-nvidia-cuda|ptx|ptx|64|little|-march=sm_70|sm_70|accelerator sm_70, text output only
nvptx_hopper|nvptx64|cuda|nvptx64-nvidia-cuda|ptx|ptx|64|little|-march=sm_90|sm_90|accelerator sm_90, text output only
spirv_sixtyfour|spirv64|unknown|spirv64-unknown-unknown|spirv|spirv|64|little|||accelerator, binary module output
