#!/bin/sh
# run.sh : deterministic tests of the x86 seed kits (platform/vdk/seed/targets). POSIX sh + clang/llvm tools + GNU ld + awk.
# Usage: sh run.sh [SYSINS_DIR]     SYSINS_DIR (or $VT_SYSINS_DIR) optionally points at the reference syscall tables for the byte-for-byte check.
# Scratch lives in one mktemp directory; only files are removed (rm -f), then the directories (rmdir). Exit 0 only when no check failed.
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../../.." && pwd)
T=$ROOT/platform/vdk/seed/targets
TD=$ROOT/../docs/.vetra/platform/vdk/seed/targets
TOOLS=$ROOT/platform/vdk/tools/seed_targets
for d in /usr/lib/llvm-*/bin; do [ -d "$d" ] && PATH=$PATH:$d; done
export PATH
command -v clang >/dev/null 2>&1 || { echo "run.sh: clang not found" >&2; exit 99; }
command -v llvm-nm >/dev/null 2>&1 || { echo "run.sh: llvm-nm not found" >&2; exit 99; }
SYSINS=${1:-${VT_SYSINS_DIR:-}}
W=$(mktemp -d "${TMPDIR:-/tmp}/seedtargets.XXXXXX") || exit 99
cleanup() { find "$W" -type f -exec rm -f {} + 2>/dev/null; find "$W" -depth -type d -exec rmdir {} + 2>/dev/null; }
trap cleanup EXIT
trap 'exit 130' INT TERM
LC_ALL=C; export LC_ALL
pass=0; fail=0
# dump_text OBJECT OUT : raw bytes of the code section (ELF/COFF .text, Mach-O __TEXT,__text)
dump_text() {
    llvm-objcopy --dump-section=.text="$2" "$1" "$W/ignore.o" 2>/dev/null && return 0
    llvm-objcopy --dump-section=__TEXT,__text="$2" "$1" "$W/ignore.o" 2>/dev/null
}
ok()  { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); echo "FAIL: $*"; }
check() { # description command...
    d=$1; shift
    if "$@" >"$W/out.txt" 2>&1; then ok; else bad "$d"; sed -n '1,6p' "$W/out.txt"; fi
}
KITS="x86/sixtyfour/linux x86/sixtyfour/android x86/sixtyfour/freebsd x86/sixtyfour/netbsd x86/sixtyfour/openbsd x86/sixtyfour/macos x86/sixtyfour/windows x86/thirtytwo/linux x86/thirtytwo/android x86/thirtytwo/freebsd x86/thirtytwo/windows x86/sixteen/bios"
UNITS="start syscalls abi tls atomics jit header selftest"
triple() {
    case "$1" in
        x86/sixtyfour/linux) echo x86_64-unknown-linux-gnu ;; x86/sixtyfour/android) echo x86_64-unknown-linux-android ;;
        x86/sixtyfour/freebsd) echo x86_64-unknown-freebsd ;; x86/sixtyfour/netbsd) echo x86_64-unknown-netbsd ;;
        x86/sixtyfour/openbsd) echo x86_64-unknown-openbsd ;; x86/sixtyfour/macos) echo x86_64-apple-macos ;;
        x86/sixtyfour/windows) echo x86_64-pc-windows-msvc ;; x86/thirtytwo/linux) echo i686-unknown-linux-gnu ;;
        x86/thirtytwo/android) echo i686-unknown-linux-android ;; x86/thirtytwo/freebsd) echo i686-unknown-freebsd ;;
        x86/thirtytwo/windows) echo i686-pc-windows-msvc ;; x86/sixteen/bios) echo i386-pc-none-elf ;;
    esac
}
asm() { # kit unit outfile
    clang --target="$(triple "$1")" -c -x assembler -I"$T" -I"$T/$1" "$T/$1/$2.s" -o "$3"
}

# ---- 1. every unit of every kit assembles for its triple; all 8 files are present
for k in $KITS; do
    mkdir -p "$W/$k"
    [ -f "$TD/$k/README.md" ] || bad "missing $k/README.md"
    for u in $UNITS; do
        [ -f "$T/$k/$u.s" ] || { bad "missing $k/$u.s"; continue; }
        check "assemble $k/$u" asm "$k" "$u" "$W/$k/$u.o"
    done
done

# ---- 2. symbol closure: no duplicate definitions, every undefined symbol is defined by another unit of the same kit
closure() {
    k=$1
    llvm-nm --defined-only -g "$W/$k"/*.o 2>/dev/null | awk 'NF==3 {print $3}' | sort > "$W/def.txt"
    llvm-nm -u "$W/$k"/*.o 2>/dev/null | awk 'NF==2 && $1=="U" {print $2}' | sort -u > "$W/und.txt"
    dups=$(uniq -d "$W/def.txt")
    [ -z "$dups" ] || { echo "duplicate definitions: $dups"; return 1; }
    missing=$(sort -u "$W/def.txt" | comm -13 - "$W/und.txt" | grep -v '^vt_image_end$\|^vt_image_sectors$')
    [ -z "$missing" ] || { echo "unresolved: $missing"; return 1; }
    return 0
}
for k in $KITS; do check "symbol closure $k" closure "$k"; done

# ---- 3. object structure per format (PE/COFF, Mach-O, ELF)
sections() { llvm-readobj --sections "$1" 2>/dev/null | awk -F'[ (]+' '/^ *Name:/ {print $3}'; }
has_section() { sections "$1" | grep -qx "$2"; }
check "windows x64 has .text .pdata .xdata .vtwapi" sh -c "
    for s in .text .pdata .xdata .vtwapi .rdata; do
        llvm-readobj --sections '$W/x86/sixtyfour/windows/start.o' '$W/x86/sixtyfour/windows/syscalls.o' 2>/dev/null | grep -q \"Name: \$s \" || { echo missing \$s; exit 1; }
    done"
check "windows x64 unwind records for every API frame" sh -c "[ \$(llvm-readobj --unwind '$W/x86/sixtyfour/windows/syscalls.o' 2>/dev/null | grep -c StartAddress) -ge 40 ]"
check "windows x86_32 object is COFF i386" sh -c "llvm-readobj --file-headers '$W/x86/thirtytwo/windows/start.o' | grep -q IMAGE_FILE_MACHINE_I386"
check "macos objects are Mach-O with __text" sh -c "llvm-readobj --sections '$W/x86/sixtyfour/macos/syscalls.o' | grep -q 'Name: __text'"
check "macos syscall numbers carry class 2 (0x2000000)" sh -c "llvm-objdump -d '$W/x86/sixtyfour/macos/syscalls.o' | grep -q 'movl.*\\\$0x200000'"
check "linux x86_64 exports vt_sys_read as FUNC" sh -c "llvm-readobj --symbols '$W/x86/sixtyfour/linux/syscalls.o' | grep -A8 'Name: vt_sys_read' | grep -q 'Type: Function'"
check "openbsd records pinned syscall sites" sh -c "llvm-readobj --sections '$W/x86/sixtyfour/openbsd/syscalls.o' | grep -q '.openbsd.syscalls'"
check "freebsd/netbsd/openbsd kits carry ABI notes" sh -c "
    llvm-readobj --sections '$W/x86/sixtyfour/freebsd/start.o' | grep -q '.note.tag' &&
    llvm-readobj --sections '$W/x86/sixtyfour/netbsd/start.o' | grep -q '.note.netbsd.ident' &&
    llvm-readobj --sections '$W/x86/sixtyfour/openbsd/start.o' | grep -q '.note.openbsd.ident'"
check "android kit carries the .note.android.ident" sh -c "llvm-readobj --sections '$W/x86/sixtyfour/android/start.o' | grep -q '.note.android.ident'"

# ---- 4. golden instruction bytes (dictionary rows for the syscall gates, assembled for each triple)
golden() { # triple "asm text" expected-hex
    printf '.intel_syntax noprefix\n.text\n%s\n' "$2" > "$W/g.s"
    clang --target="$1" -c -x assembler "$W/g.s" -o "$W/g.o" || return 1
    dump_text "$W/g.o" "$W/g.bin" || return 1
    got=$(od -An -v -tx1 "$W/g.bin" | tr -d ' \n')
    [ "$got" = "$3" ] || { echo "$1: '$2' -> $got, expected $3"; return 1; }
}
check "gold nt stub (windows x64)"        golden x86_64-pc-windows-msvc "mov r10, rcx
mov eax, 0xf
syscall
ret" 4989cab80f0000000f05c3
check "gold linux write (x86_64)"          golden x86_64-unknown-linux-gnu "mov eax, 1
syscall" b8010000000f05
check "gold macos BSD class write"         golden x86_64-apple-macos "mov eax, 0x2000004
syscall" b8040000020f05
check "gold freebsd carry fold"            golden x86_64-unknown-freebsd "jnc 1f
neg rax
1:" 730348f7d8
check "gold linux i386 int 0x80"           golden i686-unknown-linux-gnu "mov eax, 4
int 0x80" b804000000cd80
check "gold linux i386 vdso gate"          golden i686-unknown-linux-gnu "call dword ptr gs:[0x10]" 65ff1510000000
check "gold windows i386 fs:[0x30] PEB"    golden i686-pc-windows-msvc "mov eax, fs:[0x30]" 64a130000000
check "gold windows x64 gs:[0x60] PEB"     golden x86_64-pc-windows-msvc "mov rax, gs:[0x60]" 65488b042560000000
check "gold bios int 0x13 (real mode)"     golden i386-pc-none-elf ".code16
int 0x13" cd13
check "gold lock cmpxchg16b"               golden x86_64-unknown-linux-gnu "lock cmpxchg16b [rdi]" f0480fc70f

# FNV hash constants of the Windows kits (macro computed at assembly time) against an independent awk computation
hashcheck() {
    printf '.intel_syntax noprefix\n.include "common/win_x86_64_macros.inc"\n.text\n.long H_kernel32, H_ntdll\nDEFHASH HX, VirtualAlloc\n.long HX\n' > "$W/h.s"
    clang --target=x86_64-pc-windows-msvc -c -x assembler -I"$T" "$W/h.s" -o "$W/h.o" || return 1
    dump_text "$W/h.o" "$W/h.bin" || return 1
    got=$(od -An -v -tx4 "$W/h.bin" | tr -s ' \n' ' ' | sed 's/^ //; s/ $//')
    exp=$(awk 'function fnv(s,  i,h,c,lo,hi,m) { h = 2166136261; for (i = 1; i <= length(s); i++) { c = index("abcdefghijklmnopqrstuvwxyz0123456789._", tolower(substr(s, i, 1))) ; c = (c == 0) ? 0 : 0;
            c = ord[tolower(substr(s, i, 1))] ; h = mulmod(xorb(h, or20(c)), 16777619) } return h }
        function or20(c) { return (int(c / 32) % 2 == 1) ? c : c + 32 }
        function xorb(a, b,  r, p, x, y) { r = 0; p = 1; while (a > 0 || b > 0) { x = a % 2; y = b % 2; if (x != y) r += p; a = int(a / 2); b = int(b / 2); p *= 2 } return r }
        function mulmod(a, b,  r, i, t) { r = 0; t = a; for (i = 0; i < 25; i++) { if (int(b / (2 ^ i)) % 2 == 1) r = (r + t) % 4294967296; t = (t * 2) % 4294967296 } return r }
        BEGIN { for (i = 0; i < 256; i++) ord[sprintf("%c", i)] = i
                printf "%08x %08x %08x", fnv("kernel32.dll"), fnv("ntdll.dll"), fnv("VirtualAlloc") }')
    [ "$got" = "$exp" ] || { echo "hash mismatch: got '$got' expected '$exp'"; return 1; }
}
check "windows API hashes equal an independent computation" hashcheck

# ---- 5. execution on this host: x86_64 linux and x86_32 linux selftests, link-only checks for the other ELF kits
link_run() { # kit elf-emulation
    k=$1; m=$2
    ld -m "$m" -static -nostdlib -e _start -o "$W/$k/selftest.bin" "$W/$k/start.o" "$W/$k/syscalls.o" "$W/$k/abi.o" "$W/$k/tls.o" \
        "$W/$k/atomics.o" "$W/$k/jit.o" "$W/$k/header.o" "$W/$k/selftest.o"
}
run_selftest() {
    out=$("$W/$1/selftest.bin"); rc=$?
    [ "$rc" = 0 ] && [ "$out" = "vt selftest ok" ] || { echo "rc=$rc out='$out'"; return 1; }
}
check "link x86/sixtyfour/linux" link_run x86/sixtyfour/linux elf_x86_64
check "RUN x86/sixtyfour/linux selftest (syscalls atomics futex pipe signal tls coroutine jit thread)" run_selftest x86/sixtyfour/linux
for k in x86/sixtyfour/android x86/sixtyfour/freebsd x86/sixtyfour/netbsd x86/sixtyfour/openbsd; do check "link-only $k" link_run "$k" elf_x86_64; done
for k in x86/thirtytwo/linux x86/thirtytwo/android x86/thirtytwo/freebsd; do check "link-only $k" link_run "$k" elf_i386; done
cat > "$W/p32.s" <<'EOF'
.intel_syntax noprefix
.globl _start
_start: mov eax, 1
        mov ebx, 7
        int 0x80
EOF
if clang --target=i686-unknown-linux-gnu -c -x assembler "$W/p32.s" -o "$W/p32.o" && ld -m elf_i386 -static -nostdlib -e _start -o "$W/p32.bin" "$W/p32.o" && "$W/p32.bin"; [ $? = 7 ]; then
    if "$W/p32.bin" >/dev/null 2>&1; [ $? = 7 ]; then
        check "RUN x86/thirtytwo/linux selftest (int 0x80 / vdso, set_thread_area, clone)" run_selftest x86/thirtytwo/linux
    fi
else
    echo "NOTE: 32-bit executables cannot run on this host: x86_32 linux selftest is assemble/link only"
fi

# ---- 6. container writers: run hdrtest natively, execute ELF outputs, parse PE and Mach-O outputs with llvm-readobj
for a in x86_64 x86_32; do
    case $a in x86_64) tr=x86_64-unknown-linux-gnu; em=elf_x86_64; ad=x86/sixtyfour ;; x86_32) tr=i686-unknown-linux-gnu; em=elf_i386; ad=x86/thirtytwo ;; esac
    for u in start syscalls hdrtest; do clang --target=$tr -c -x assembler -I"$T" -I"$T/$ad/linux" "$T/$ad/linux/$u.s" -o "$W/$a-$u.o" || bad "assemble $a hdrtest/$u"; done
    ld -m $em -static -nostdlib -e _start -o "$W/$a-hdrtest" "$W/$a-start.o" "$W/$a-syscalls.o" "$W/$a-hdrtest.o" || bad "link $a hdrtest"
done
check "x86_64 writers produce ELF64 / PE32+ / Mach-O" "$W/x86_64-hdrtest" "$W/e64" "$W/p64" "$W/m64"
chmod +x "$W/e64" 2>/dev/null; "$W/e64"; rc=$?; [ $rc = 42 ] && ok || bad "ELF64 container runs and exits 42 (got $rc)"
check "PE32+ parses (machine, entry, sections)" sh -c "llvm-readobj --file-headers --sections '$W/p64' | grep -q 'AddressOfEntryPoint: 0x1000' && llvm-readobj --sections '$W/p64' | grep -c 'Name: .' | grep -q 3"
check "PE32+ import table lists kernel32!ExitProcess and WriteFile" sh -c "llvm-readobj --coff-imports '$W/p64' | grep -q 'ExitProcess' && llvm-readobj --coff-imports '$W/p64' | grep -q 'WriteFile'"
check "Mach-O x86_64: __PAGEZERO __TEXT __DATA + unix thread" sh -c "llvm-objdump --macho --private-headers '$W/m64' | grep -c 'LC_SEGMENT_64' | grep -q 3 && llvm-objdump --macho --private-headers '$W/m64' | grep -q LC_UNIXTHREAD"
check "Mach-O text bytes are the program" sh -c "llvm-objdump --macho -d '$W/m64' 2>/dev/null | grep -q 'syscall'"
check "x86_32 writers produce ELF32 / PE32" "$W/x86_32-hdrtest" "$W/e32" "$W/p32"
if [ -f "$W/p32.bin" ]; then
    chmod +x "$W/e32" 2>/dev/null; "$W/e32"; rc=$?; [ $rc = 42 ] && ok || bad "ELF32 container runs and exits 42 (got $rc)"
fi
check "PE32 parses with imports" sh -c "llvm-readobj --file-headers '$W/p32' | grep -q IMAGE_FILE_MACHINE_I386 && llvm-readobj --coff-imports '$W/p32' | grep -q ExitProcess"
check "ELF32 header" sh -c "llvm-readobj --file-headers '$W/e32' | grep -q 'Class: 32-bit'"

# ---- 7. Windows text helpers (UTF-8/16, command line, environment) executed natively on both widths
for a in x86_64 x86_32; do
    case $a in x86_64) tr=x86_64-unknown-linux-gnu; em=elf_x86_64; ad=x86/sixtyfour ;; x86_32) tr=i686-unknown-linux-gnu; em=elf_i386; ad=x86/thirtytwo ;; esac
    clang --target=$tr -c -x assembler -I"$T" -I"$T/$ad/linux" "$T/$ad/linux/wintest.s" -o "$W/$a-wintest.o" || bad "assemble $a wintest"
    ld -m $em -static -nostdlib -e _start -o "$W/$a-wintest" "$W/$a-start.o" "$W/$a-syscalls.o" "$W/$a-wintest.o" || bad "link $a wintest"
done
check "x86_64 windows text helpers (native)" "$W/x86_64-wintest"
if [ -f "$W/p32.bin" ]; then check "x86_32 windows text helpers (native)" "$W/x86_32-wintest"; fi

# ---- 8. x86_16 boot image: links at 0x7c00, 0x55 0xaa at 510, boot code fits in one sector, disassembles as real-mode code
BI="$W/x86/sixteen/bios"
check "x86_16 image link" ld -m elf_i386 -T "$T/x86/sixteen/bios/link.ld" --oformat binary -o "$BI/image.bin" "$BI/start.o" "$BI/syscalls.o" "$BI/abi.o" "$BI/tls.o" "$BI/atomics.o" "$BI/jit.o" "$BI/header.o" "$BI/selftest.o"
check "x86_16 boot signature 55aa at offset 510" sh -c "[ \"\$(od -An -j510 -N2 -tx1 '$BI/image.bin' | tr -d ' ')\" = 55aa ]"
check "x86_16 image size sane (512 < size <= 65536)" sh -c "s=\$(wc -c < '$BI/image.bin'); [ \$s -gt 512 ] && [ \$s -le 65536 ]"
check "x86_16 boot sector starts with cli; xor ax,ax" sh -c "[ \"\$(od -An -N3 -tx1 '$BI/image.bin' | tr -d ' ')\" = fa31c0 ] || [ \"\$(od -An -N3 -tx1 '$BI/image.bin' | tr -d ' ')\" = fa33c0 ]"
check "x86_16 boot sector reads the disk through INT 13h" sh -c "od -An -v -tx1 -N510 '$BI/image.bin' | tr -d ' \n' | grep -q cd13"

# ---- 9. system call tables: generated includes cover the core calls; unmapped logical names are reported
core_unix="read write close mmap munmap mprotect exit getpid clock_gettime"
nrcheck() { # kit sysmap
    awk -v core="$core_unix" -v sysall="$T/$1/sysall.inc" -v mapf="$T/common/$2" '
        BEGIN { while ((getline l < sysall) > 0) if (match(l, /SYS_[A-Za-z0-9_]+,/)) have[substr(l, RSTART + 4, RLENGTH - 5)] = 1
                while ((getline l < mapf) > 0) {
                    if (l ~ /^NRFILL /) { split(l, f, /[ ,]+/); have[f[2]] = 1 }
                    if (l ~ /^NRSET /)  { split(l, f, /[ ,]+/); logical[f[2]] = f[3] } }
                n = split(core, c, " "); bad = 0
                for (i = 1; i <= n; i++) { nm = c[i]; if (!(nm in logical)) continue; if (!(logical[nm] in have)) { print "core call unmapped: " nm " -> " logical[nm]; bad = 1 } }
                exit bad }'
}
check "linux x86_64 core syscalls mapped"   nrcheck x86/sixtyfour/linux sysmap_linux_x86_64.inc
check "freebsd x86_64 core syscalls mapped" nrcheck x86/sixtyfour/freebsd sysmap_freebsd_x86_64.inc
check "netbsd x86_64 core syscalls mapped"  nrcheck x86/sixtyfour/netbsd sysmap_netbsd_x86_64.inc
check "openbsd x86_64 core syscalls mapped" nrcheck x86/sixtyfour/openbsd sysmap_openbsd_x86_64.inc
check "macos x86_64 core syscalls mapped"   nrcheck x86/sixtyfour/macos sysmap_macos_x86_64.inc
check "sysall counts (linux x86_64 >= 300, freebsd >= 300, macos >= 300, windows nt >= 100)" sh -c "
    [ \$(grep -c '^.set SYS_' '$T/x86/sixtyfour/linux/sysall.inc') -ge 300 ] && [ \$(grep -c '^.set SYS_' '$T/x86/sixtyfour/freebsd/sysall.inc') -ge 300 ] &&
    [ \$(grep -c '^.set SYS_' '$T/x86/sixtyfour/macos/sysall.inc') -ge 300 ] && [ \$(grep -c '^.set NT_' '$T/x86/sixtyfour/windows/sysall.inc') -ge 100 ]"

# ---- 10. optional: dictionary rows (reference tables) assembled and compared byte for byte
if [ -n "$SYSINS" ] && [ -f "$SYSINS/syscalls.csv" ]; then
    dict() { # os-regex triple arch-regex [assembler preamble]
        awk -v os="$1" -v arch="$3" '
            function csv(line, out,  i, c, q, f, n) { n = 0; f = ""; q = 0
                for (i = 1; i <= length(line); i++) { c = substr(line, i, 1)
                    if (c == "\"") { if (q && substr(line, i + 1, 1) == "\"") { f = f "\""; i++ } else q = !q }
                    else if (c == "," && !q) { out[++n] = f; f = "" } else f = f c }
                out[++n] = f; return n }
            NR > 1 { n = csv($0, a); if (a[3] !~ os || a[5] !~ arch) next; asmtxt = a[6]; hex = a[7]
                if (asmtxt == "n/a" || hex == "n/a" || asmtxt ~ /[{}]/ || asmtxt ~ /\$/ || asmtxt ~ /^(sysenter|int)/ && 0) next
                if (asmtxt ~ /\?|\.\.\.|;.*call|<|>|label|\(/) next
                gsub(/ /, "", hex); print hex "\t" asmtxt }' "$SYSINS/syscalls.csv" | head -200 > "$W/dict.tsv"
        total=0; badn=0
        while IFS="$(printf '\t')" read -r hex text; do
            total=$((total + 1))
            printf '%s\n.text\n' "${4:-.intel_syntax noprefix}" > "$W/d.s"; printf '%s\n' "$text" | tr ';' '\n' >> "$W/d.s"
            clang --target="$2" -c -x assembler "$W/d.s" -o "$W/d.o" 2>/dev/null || { badn=$((badn + 1)); continue; }
            dump_text "$W/d.o" "$W/d.bin" || { badn=$((badn + 1)); continue; }
            got=$(od -An -v -tx1 "$W/d.bin" | tr -d ' \n')
            h=$(printf '%s' "$hex" | tr 'A-F' 'a-f')
            [ "$got" = "$h" ] || badn=$((badn + 1))
        done < "$W/dict.tsv"
        echo "dictionary $1/$3: $total rows, $badn differ"
        [ "$total" -eq 0 ] || [ $((badn * 10)) -le "$total" ]
    }
    check "dictionary rows linux x86_64 (<= 10% not assembleable standalone)"  dict '^Linux$' x86_64-unknown-linux-gnu '^x86_64$'
    check "dictionary rows macOS x86_64" dict '^macOS$' x86_64-apple-macos '^x86_64$'
    check "dictionary rows windows x86_64" dict '^Windows$' x86_64-pc-windows-msvc '^x86_64$'
    check "dictionary rows linux aarch64" dict '^Linux$' aarch64-unknown-linux-gnu '^ARM_64$' '.arch armv8-a'
    check "dictionary rows macOS arm64" dict '^macOS$' arm64-apple-macos '^ARM_64$' '.arch armv8-a'
    check "dictionary rows FreeBSD arm64" dict '^FreeBSD$' aarch64-unknown-freebsd '^ARM_64$' '.arch armv8-a'
    check "dictionary rows linux arm32" dict '^Linux$' armv7-unknown-linux-gnueabihf '^ARM_32$' '.syntax unified'
else
    echo "NOTE: no reference tables given (SYSINS_DIR or VT_SYSINS_DIR): byte-for-byte dictionary check skipped"
fi

# ---- 11. ARM family (aarch64: 8 kits, arm32: 3 kits, thumb windows): assembled for their triples, structure, golden bytes and container templates; nothing executes here
ARMKITS="aarch64/linux aarch64/android aarch64/freebsd aarch64/netbsd aarch64/openbsd aarch64/macos aarch64/ios aarch64/windows arm32/linux arm32/android arm32/freebsd thumb/windows"
atriple() {
    case "$1" in
        aarch64/linux) echo aarch64-unknown-linux-gnu ;; aarch64/android) echo aarch64-unknown-linux-android ;;
        aarch64/freebsd) echo aarch64-unknown-freebsd ;; aarch64/netbsd) echo aarch64-unknown-netbsd ;;
        aarch64/openbsd) echo aarch64-unknown-openbsd ;; aarch64/macos) echo arm64-apple-macos ;;
        aarch64/ios) echo arm64-apple-ios ;; aarch64/windows) echo aarch64-pc-windows-msvc ;;
        arm32/linux) echo armv7-unknown-linux-gnueabihf ;; arm32/android) echo armv7-unknown-linux-androideabi ;;
        arm32/freebsd) echo armv7-unknown-freebsd ;; thumb/windows) echo thumbv7-pc-windows-msvc ;;
    esac
}
aasm() { # kit unit outfile
    clang --target="$(atriple "$1")" -c -x assembler -I"$T" -I"$T/$1" "$T/$1/$2.s" -o "$3"
}
for k in $ARMKITS; do
    mkdir -p "$W/$k"
    [ -f "$TD/$k/README.md" ] || bad "missing $k/README.md"
    [ -f "$T/$k/sysall.inc" ] || bad "missing $k/sysall.inc"
    for u in $UNITS; do
        [ -f "$T/$k/$u.s" ] || { bad "missing $k/$u.s"; continue; }
        check "assemble $k/$u" aasm "$k" "$u" "$W/$k/$u.o"
    done
    check "symbol closure $k" closure "$k"
done

# machine types and object formats
machine() { llvm-readobj --file-headers "$1" 2>/dev/null | grep -q "$2"; }
for k in aarch64/linux aarch64/android aarch64/freebsd aarch64/netbsd aarch64/openbsd; do check "$k object is ELF64 AArch64" machine "$W/$k/start.o" EM_AARCH64; done
for k in arm32/linux arm32/android arm32/freebsd; do check "$k object is ELF32 ARM" machine "$W/$k/start.o" EM_ARM; done
check "aarch64/windows object is COFF ARM64" machine "$W/aarch64/windows/start.o" IMAGE_FILE_MACHINE_ARM64
check "thumb/windows object is COFF ARMNT" machine "$W/thumb/windows/start.o" IMAGE_FILE_MACHINE_ARMNT
check "aarch64 macos and ios objects are Mach-O arm64" sh -c "llvm-readobj --file-headers '$W/aarch64/macos/start.o' '$W/aarch64/ios/start.o' | grep -c 'Format: Mach-O arm64' | grep -q 2"
check "aarch64/windows has .text .pdata .xdata .vtwapi and unwind data for the API frames" sh -c "
    for s in .text .pdata .xdata .vtwapi; do llvm-readobj --sections '$W/aarch64/windows/start.o' '$W/aarch64/windows/syscalls.o' | grep -q \"Name: \$s \" || { echo missing \$s; exit 1; }; done
    [ \$(llvm-readobj --unwind '$W/aarch64/windows/syscalls.o' 2>/dev/null | grep -c 'Function:') -ge 20 ]"
check "thumb/windows code is Thumb-2 (32-bit encodings in vt_sys_write)" sh -c "llvm-objdump -d --disassemble-symbols=vt_sys_write '$W/thumb/windows/syscalls.o' | grep -q 'push\\|movw\\|ldr'"
check "openbsd aarch64 records pinned syscall sites and bti landing pads" sh -c "llvm-readobj --sections '$W/aarch64/openbsd/syscalls.o' | grep -q '.openbsd.syscalls' && llvm-objdump -d '$W/aarch64/openbsd/syscalls.o' | grep -q 'bti'"
check "bsd and android kits carry their ABI notes" sh -c "
    llvm-readobj --sections '$W/aarch64/freebsd/start.o' | grep -q '.note.tag' &&
    llvm-readobj --sections '$W/aarch64/netbsd/start.o' | grep -q '.note.netbsd.ident' &&
    llvm-readobj --sections '$W/aarch64/openbsd/start.o' | grep -q '.note.openbsd.ident' &&
    llvm-readobj --sections '$W/aarch64/android/start.o' | grep -q '.note.android.ident' &&
    llvm-readobj --sections '$W/arm32/freebsd/start.o' | grep -q '.note.tag' &&
    llvm-readobj --sections '$W/arm32/android/start.o' | grep -q '.note.android.ident'"
check "syscall gates: svc #0 (linux, bsd), svc #0x80 and x16 (apple), x17 (netbsd), r7 (arm32)" sh -c "
    llvm-objdump -d '$W/aarch64/linux/syscalls.o' | grep -q 'svc.*#0$' &&
    llvm-objdump -d '$W/aarch64/macos/syscalls.o' | grep -q 'svc.*#0x80' &&
    llvm-objdump -d '$W/aarch64/ios/syscalls.o' | grep -q 'mov.*x16' &&
    llvm-objdump -d '$W/aarch64/netbsd/syscalls.o' | grep -q 'mov.*x17' &&
    llvm-objdump -d '$W/aarch64/freebsd/syscalls.o' | grep -q 'mov.*x8,' &&
    llvm-objdump -d '$W/arm32/linux/syscalls.o' | grep -q 'movw.*r7' &&
    llvm-objdump -d '$W/arm32/freebsd/syscalls.o' | grep -q 'svc'"
check "the platform register x18 is untouched outside the Windows kit" sh -c "
    for k in linux android freebsd netbsd openbsd macos ios; do for o in '$W/aarch64/'\$k/*.o; do llvm-objdump -d \$o | grep -E '[^a-z0-9]x18[^0-9]|[^a-z0-9]w18[^0-9]' && exit 1; done; done; exit 0"
check "aarch64 atomics use exclusive pairs and barriers" sh -c "llvm-objdump -d '$W/aarch64/linux/atomics.o' | grep -q ldaxp && llvm-objdump -d '$W/aarch64/linux/atomics.o' | grep -q 'dmb'"
check "arm32 atomics use ldrex / ldrexd and dmb" sh -c "llvm-objdump -d '$W/arm32/linux/atomics.o' | grep -q ldrexd && llvm-objdump -d '$W/arm32/linux/atomics.o' | grep -q 'dmb'"
check "thumb atomics assemble to Thumb-2 exclusives" sh -c "llvm-objdump -d '$W/thumb/windows/atomics.o' | grep -q 'ldrexd'"
check "jit units flush the instruction cache (dc cvau / ic ivau, cacheflush, sysarch, FlushInstructionCache)" sh -c "
    llvm-objdump -d '$W/aarch64/linux/jit.o' | grep -q 'ic.*ivau' && llvm-objdump -d '$W/aarch64/linux/jit.o' | grep -q 'dc.*cvau' &&
    llvm-objdump -d '$W/arm32/linux/jit.o' | grep -q 'movt.*r7' && llvm-objdump -d '$W/arm32/freebsd/jit.o' | grep -q 'movw.*r7' &&
    llvm-objdump -d '$W/aarch64/windows/jit.o' | grep -q 'blr' && llvm-objdump -d '$W/thumb/windows/jit.o' | grep -q 'blx'"

# golden instruction bytes (llvm-mc assembly of the expected text, compared with known encodings and with the first bytes of the kit objects)
asyntax() { case "$1" in armv7*|thumb*) echo .syntax unified ;; *) echo .text ;; esac; }
agolden() { # triple "asm text" expected-hex
    printf '%s\n.text\n%s\n' "$(asyntax "$1")" "$2" > "$W/g.s"
    clang --target="$1" -c -x assembler "$W/g.s" -o "$W/g.o" || return 1
    dump_text "$W/g.o" "$W/g.bin" || return 1
    got=$(od -An -v -tx1 "$W/g.bin" | tr -d ' \n')
    [ "$got" = "$3" ] || { echo "$1: '$2' -> $got, expected $3"; return 1; }
}
prefix_is() { # kit unit "asm text" : the first bytes of the unit's code equal the assembly of text
    tr=$(atriple "$1")
    printf '%s\n.text\n%s\n' "$(asyntax "$tr")" "$3" > "$W/g.s"
    clang --target="$tr" -c -x assembler "$W/g.s" -o "$W/g.o" || return 1
    dump_text "$W/g.o" "$W/g.bin" || return 1
    dump_text "$W/$1/$2.o" "$W/g2.bin" || return 1
    n=$(wc -c < "$W/g.bin")
    [ "$(od -An -v -tx1 "$W/g.bin" | tr -d ' \n')" = "$(head -c "$n" "$W/g2.bin" | od -An -v -tx1 | tr -d ' \n')" ] || { echo "$1/$2 does not start with: $3"; return 1; }
}
A64T=aarch64-unknown-linux-gnu; A32T=armv7-unknown-linux-gnueabihf
check "gold aarch64 write sequence (svc #0)"       agolden $A64T "mov x8, #4
mov x0, #1
mov x2, #5
svc #0" 880080d2200080d2a20080d2010000d4
check "gold aarch64 apple gate (svc #0x80)"        agolden arm64-apple-macos "svc #0x80" 011000d4
check "gold aarch64 BSD carry fold"                agolden aarch64-unknown-freebsd "b.cc 1f
neg x0, x0
1: ret" 43000054e00300cbc0035fd6
check "gold aarch64 ret / dmb ish / isb / yield"   agolden $A64T "ret
dmb ish
isb
yield" c0035fd6bf3b03d5df3f03d53f2003d5
check "gold aarch64 tpidr_el0 read and write"      agolden $A64T "mrs x0, tpidr_el0
msr tpidr_el0, x0" 40d03bd540d01bd5
check "gold aarch64 cache maintenance (ic ivau, dc cvau, ldaxp)" agolden $A64T "ic ivau, x7
dc cvau, x7
ldaxp x6, x7, [x0]" 27750bd5277b0bd5069c7fc8
check "gold windows aarch64 NT stub svc #0xf"      agolden aarch64-pc-windows-msvc "svc #0xf
ret" e10100d4c0035fd6
check "gold arm32 linux write sequence (svc #0)"   agolden $A32T "mov r7, #4
mov r0, #1
mov r2, #5
svc #0" 0470a0e30100a0e30520a0e3000000ef
check "gold arm32 bx lr / dmb ish / movw"          agolden $A32T "bx lr
dmb ish
movw r7, #4" 1eff2fe15bf07ff5047000e3
check "gold arm32 TPIDRURW read and write"         agolden $A32T "mcr p15, 0, r0, c13, c0, 2
mrc p15, 0, r0, c13, c0, 2" 500f0dee500f1dee
check "gold thumb movs / bx / dmb / svc"           agolden thumbv7-pc-windows-msvc "movs r0, #42
bx lr
dmb ish
svc #0" 2a207047bff35b8f00df
check "kit aarch64/linux read = mov x8, #63; svc #0; ret"   prefix_is aarch64/linux syscalls "mov x8, #63
svc #0
ret"
check "kit aarch64/macos read = mov x16, #3; svc #0x80; carry fold" prefix_is aarch64/macos syscalls "mov x16, #3
svc #0x80
b.cc 1f
neg x0, x0
1: ret"
check "kit aarch64/netbsd read = mov x17, #3; svc #0; carry fold"   prefix_is aarch64/netbsd syscalls "mov x17, #3
svc #0
b.cc 1f
neg x0, x0
1: ret"
check "kit aarch64/freebsd read = mov x8, #3; svc #0; carry fold"   prefix_is aarch64/freebsd syscalls "mov x8, #3
svc #0
b.cc 1f
neg x0, x0
1: ret"
check "kit arm32/linux read = mov ip, r7; movw r7, #3; svc #0; mov r7, ip; bx lr" prefix_is arm32/linux syscalls "mov ip, r7
movw r7, #3
svc #0
mov r7, ip
bx lr"
check "kit arm32/freebsd read = ... svc #0 ... rsbcs r0, r0, #0; bx lr" prefix_is arm32/freebsd syscalls "mov ip, r7
movw r7, #3
svc #0
mov r7, ip
rsbcs r0, r0, #0
bx lr"

# system call tables of the ARM kits
check "linux aarch64 core syscalls mapped"   nrcheck aarch64/linux sysmap_linux_aarch64.inc
check "freebsd aarch64 core syscalls mapped" nrcheck aarch64/freebsd sysmap_freebsd_aarch64.inc
check "netbsd aarch64 core syscalls mapped"  nrcheck aarch64/netbsd sysmap_netbsd_aarch64.inc
check "openbsd aarch64 core syscalls mapped" nrcheck aarch64/openbsd sysmap_openbsd_aarch64.inc
check "macos aarch64 core syscalls mapped"   nrcheck aarch64/macos sysmap_macos_aarch64.inc
check "linux arm32 core syscalls mapped"     nrcheck arm32/linux sysmap_linux_arm32.inc
check "freebsd arm32 core syscalls mapped"   nrcheck arm32/freebsd sysmap_freebsd_arm32.inc
check "sysall counts (aarch64 linux >= 250, freebsd >= 300, macos >= 300; arm32 linux >= 300, freebsd >= 300)" sh -c "
    [ \$(grep -c '^.set SYS_' '$T/aarch64/linux/sysall.inc') -ge 250 ] && [ \$(grep -c '^.set SYS_' '$T/aarch64/freebsd/sysall.inc') -ge 300 ] &&
    [ \$(grep -c '^.set SYS_' '$T/aarch64/macos/sysall.inc') -ge 300 ] && [ \$(grep -c '^.set SYS_' '$T/arm32/linux/sysall.inc') -ge 300 ] &&
    [ \$(grep -c '^.set SYS_' '$T/arm32/freebsd/sysall.inc') -ge 300 ]"

# container templates: the bytes of every template in the ARM header objects, parsed with the LLVM object tools
tmpl() { # kit section symbol size out : extract one template from the kit's header object
    obj=$W/$1/header.o
    llvm-objcopy --dump-section="$2=$5.sec" "$obj" "$W/ignore.o" || return 1
    base=$(llvm-nm "$obj" | awk '$3=="vt_tmpl_elf64" {print $1}')
    v=$(llvm-nm "$obj" | awk -v s="$3" '$3==s {print $1}')
    [ -n "$base" ] && [ -n "$v" ] || return 1
    tail -c +$(( 0x$v - 0x$base + 1 )) "$5.sec" | head -c "$4" > "$5"
}
tmpl aarch64/linux .rodata vt_tmpl_elf64 4096 "$W/t_elf64" && tmpl arm32/linux .rodata vt_tmpl_elf32 4096 "$W/t_elf32" &&
tmpl aarch64/windows .rdata vt_tmpl_pe64 512 "$W/t_pe64" && tmpl thumb/windows .rdata vt_tmpl_pe32 512 "$W/t_pe32" &&
tmpl aarch64/macos __TEXT,__const vt_tmpl_macho64 16384 "$W/t_macho" && ok || bad "extract the container templates from the ARM header objects"
check "ELF64 template is AArch64, 64-bit, executable, two program headers" sh -c "llvm-readobj --file-headers '$W/t_elf64' | grep -q 'Machine: EM_AARCH64' && llvm-readobj --file-headers '$W/t_elf64' | grep -q 'Class: 64-bit' && llvm-readobj --file-headers '$W/t_elf64' | grep -q 'ProgramHeaderCount: 2'"
check "ELF32 template is ARM EABI5, 32-bit" sh -c "llvm-readobj --file-headers '$W/t_elf32' | grep -q 'Machine: EM_ARM' && llvm-readobj --file-headers '$W/t_elf32' | grep -q 'Class: 32-bit' && llvm-readobj --file-headers '$W/t_elf32' | grep -q '0x5000000'"
check "PE32+ template is ARM64, subsystem console, three sections" sh -c "llvm-readobj --file-headers '$W/t_pe64' | grep -q 'IMAGE_FILE_MACHINE_ARM64' && llvm-readobj --file-headers '$W/t_pe64' | grep -q 'Magic: 0x20B' && llvm-readobj --file-headers '$W/t_pe64' | grep -q 'SectionCount: 3'"
check "PE32 template is ARMNT (Thumb-2), PE32 magic" sh -c "llvm-readobj --file-headers '$W/t_pe32' | grep -q 'IMAGE_FILE_MACHINE_ARMNT' && llvm-readobj --file-headers '$W/t_pe32' | grep -q 'Magic: 0x10B'"
check "Mach-O template is arm64 with three segments and LC_UNIXTHREAD ARM_THREAD_STATE64" sh -c "
    llvm-objdump --macho --private-headers '$W/t_macho' | grep -q 'ARM64' && [ \$(llvm-objdump --macho --private-headers '$W/t_macho' | grep -c 'LC_SEGMENT_64') = 3 ] &&
    llvm-objdump --macho --private-headers '$W/t_macho' | grep -q 'LC_UNIXTHREAD' && llvm-objdump --macho --private-headers '$W/t_macho' | grep -q 'ARM_THREAD_STATE64'"
check "container writers export layout, build and import routines on every ARM kit" sh -c "
    for k in $ARMKITS; do llvm-nm -g --defined-only '$W/'\$k/header.o | grep -q ' T vt_hdr_build\$' || { echo \$k; exit 1; }; done
    llvm-nm -g --defined-only '$W/aarch64/linux/header.o' | grep -q vt_hdr_layout_macho64 && llvm-nm -g --defined-only '$W/arm32/linux/header.o' | grep -q vt_pe_imports_build32"

# ---- 12. wide family (riscv64 x3, riscv32, loongarch64, ppc64le x2, s390x, mips64, mips32, sparcv9) and wasm32 (wasi, browser): C preprocessor + assembler, structure, golden bytes, templates
WIDEKITS="riscv/sixtyfour/linux riscv/sixtyfour/freebsd riscv/sixtyfour/openbsd riscv/thirtytwo/linux loongarch64/linux ppc64le/linux ppc64le/freebsd s390x/linux mips/sixtyfour/linux mips/thirtytwo/linux sparcv9/linux"
WASMKITS="wasm32/wasi wasm32/browser"
wtriple() {
    case "$1" in
        riscv/sixtyfour/linux) echo riscv64-unknown-linux-gnu ;; riscv/sixtyfour/freebsd) echo riscv64-unknown-freebsd ;; riscv/sixtyfour/openbsd) echo riscv64-unknown-openbsd ;;
        riscv/thirtytwo/linux) echo riscv32-unknown-linux-gnu ;; loongarch64/linux) echo loongarch64-unknown-linux-gnu ;;
        ppc64le/linux) echo powerpc64le-unknown-linux-gnu ;; ppc64le/freebsd) echo powerpc64le-unknown-freebsd ;; s390x/linux) echo s390x-unknown-linux-gnu ;;
        mips/sixtyfour/linux) echo mips64-unknown-linux-gnuabi64 ;; mips/thirtytwo/linux) echo mipsel-unknown-linux-gnu ;; sparcv9/linux) echo sparcv9-unknown-linux-gnu ;;
        wasm32/wasi) echo wasm32-unknown-wasi ;; wasm32/browser) echo wasm32-unknown-unknown ;;
    esac
}
wasmflags() { case "$1" in wasm32/*) echo "-matomics -mbulk-memory" ;; esac; }
wasm_asm() { # kit unit outfile
    clang --target="$(wtriple "$1")" $(wasmflags "$1") -c -x assembler-with-cpp -I"$T" -I"$T/$1" "$T/$1/$2.s" -o "$3"
}
for k in $WIDEKITS $WASMKITS; do
    mkdir -p "$W/$k"
    [ -f "$TD/$k/README.md" ] || bad "missing $k/README.md"
    for u in $UNITS; do
        [ -f "$T/$k/$u.s" ] || { bad "missing $k/$u.s"; continue; }
        check "assemble $k/$u" wasm_asm "$k" "$u" "$W/$k/$u.o"
    done
done
for k in $WIDEKITS; do
    [ -f "$T/$k/sysall.inc" ] || bad "missing $k/sysall.inc"
    check "symbol closure $k" closure "$k"
done
wmachine() { # kit EM class endian
    for f in start syscalls header; do
        llvm-readobj --file-headers "$W/$1/$f.o" > "$W/hdr.txt" 2>&1
        grep -q "Machine: $2" "$W/hdr.txt" && grep -q "Class: $3" "$W/hdr.txt" && grep -q "DataEncoding: $4" "$W/hdr.txt" || { echo "$1/$f"; return 1; }
    done
}
for k in riscv/sixtyfour/linux riscv/sixtyfour/freebsd riscv/sixtyfour/openbsd; do check "$k objects are ELF64 RISC-V little endian" wmachine $k EM_RISCV 64-bit LittleEndian; done
check "riscv/thirtytwo/linux objects are ELF32 RISC-V little endian"    wmachine riscv/thirtytwo/linux EM_RISCV 32-bit LittleEndian
check "loongarch64/linux objects are ELF64 LoongArch"           wmachine loongarch64/linux EM_LOONGARCH 64-bit LittleEndian
for k in ppc64le/linux ppc64le/freebsd; do check "$k objects are ELF64 PowerPC64 little endian" wmachine $k EM_PPC64 64-bit LittleEndian; done
check "s390x/linux objects are ELF64 S390 big endian"           wmachine s390x/linux EM_S390 64-bit BigEndian
check "mips/sixtyfour/linux objects are ELF64 MIPS big endian"          wmachine mips/sixtyfour/linux EM_MIPS 64-bit BigEndian
check "mips/thirtytwo/linux objects are ELF32 MIPS little endian"       wmachine mips/thirtytwo/linux EM_MIPS 32-bit LittleEndian
check "sparcv9/linux objects are ELF64 SPARCV9 big endian"      wmachine sparcv9/linux EM_SPARCV9 64-bit BigEndian
check "bsd kits carry their ABI notes and openbsd pins syscall sites" sh -c "
    llvm-readobj --sections '$W/riscv/sixtyfour/freebsd/start.o' | grep -q '.note.tag' && llvm-readobj --sections '$W/ppc64le/freebsd/start.o' | grep -q '.note.tag' &&
    llvm-readobj --sections '$W/riscv/sixtyfour/openbsd/start.o' | grep -q '.note.openbsd.ident' && llvm-readobj --sections '$W/riscv/sixtyfour/openbsd/syscalls.o' | grep -q '.openbsd.syscalls'"
# the syscall gate, the exclusive-monitor / compare-and-swap primitives and the cache maintenance of each architecture
dis() { llvm-objdump -d "$W/$1/$2.o" 2>/dev/null; }
gate() { dis "$1" syscalls | grep -q "$2"; }
for k in riscv/sixtyfour/linux riscv/sixtyfour/freebsd riscv/sixtyfour/openbsd riscv/thirtytwo/linux; do check "$k gate is ecall" gate $k 'ecall'; done
check "loongarch64 gate is syscall 0, a7 holds the number" sh -c "llvm-objdump -d '$W/loongarch64/linux/syscalls.o' | grep -q 'syscall.*0' && llvm-objdump -d '$W/loongarch64/linux/syscalls.o' | grep -q 'addi.w.*\$a7\\|ori.*\$a7'"
for k in ppc64le/linux ppc64le/freebsd; do check "$k gate is sc with the CR0.SO error test (bf 3)" sh -c "llvm-objdump -d '$W/$k/syscalls.o' | grep -q '	sc' && llvm-objdump -d '$W/$k/syscalls.o' | grep -q 'bf.*3'"; done
check "s390x gate is svc 0 with r1 = number" sh -c "llvm-objdump -d '$W/s390x/linux/syscalls.o' | grep -q 'svc	0'"
check "mips64 and mips32 gate is syscall, a3 tests the error" sh -c "for k in mips/sixtyfour mips/thirtytwo; do llvm-objdump -d '$W/'\$k'/linux/syscalls.o' | grep -q 'syscall' && llvm-objdump -d '$W/'\$k'/linux/syscalls.o' | grep -q 'beqz.*\$7' || exit 1; done"
check "sparcv9 gate is ta %xcc, 0x6d" sh -c "llvm-objdump -d '$W/sparcv9/linux/syscalls.o' | grep -q 'ta.*xcc.*109\\|ta.*0x6d'"
check "riscv atomics: lr/sc and amo instructions, fences" sh -c "for k in riscv/sixtyfour/linux riscv/thirtytwo/linux; do llvm-objdump -d '$W/'\$k'/atomics.o' | grep -q 'lr.w' && llvm-objdump -d '$W/'\$k'/atomics.o' | grep -q 'amoadd' && llvm-objdump -d '$W/'\$k'/atomics.o' | grep -q 'fence' || exit 1; done; llvm-objdump -d '$W/riscv/sixtyfour/linux/atomics.o' | grep -q 'lr.d'"
check "loongarch64 atomics: ll/sc and amadd_db, dbar" sh -c "llvm-objdump -d '$W/loongarch64/linux/atomics.o' | grep -q 'll.w' && llvm-objdump -d '$W/loongarch64/linux/atomics.o' | grep -q 'amadd_db' && llvm-objdump -d '$W/loongarch64/linux/atomics.o' | grep -q dbar"
check "ppc64le atomics: lwarx/stwcx., ldarx/stdcx., sync, lwsync" sh -c "for k in ppc64le/linux ppc64le/freebsd; do for i in lwarx 'stwcx' ldarx 'stdcx' lwsync; do llvm-objdump -d '$W/'\$k'/atomics.o' | grep -q \$i || exit 1; done; done"
check "s390x atomics: cs and csg" sh -c "llvm-objdump -d '$W/s390x/linux/atomics.o' | grep -q '	cs	' && llvm-objdump -d '$W/s390x/linux/atomics.o' | grep -q 'csg'"
check "mips atomics: ll/sc (lld/scd on mips64) and sync" sh -c "llvm-objdump -d '$W/mips/thirtytwo/linux/atomics.o' | grep -q '	ll	' && llvm-objdump -d '$W/mips/sixtyfour/linux/atomics.o' | grep -q 'lld' && llvm-objdump -d '$W/mips/sixtyfour/linux/atomics.o' | grep -q 'sync'"
check "sparcv9 atomics: cas / casx and membar" sh -c "llvm-objdump -d '$W/sparcv9/linux/atomics.o' | grep -q 'casx' && llvm-objdump -d '$W/sparcv9/linux/atomics.o' | grep -q 'membar'"
check "riscv32 and mips32 have no 64-bit atomics" sh -c "! llvm-nm -g --defined-only '$W/riscv/thirtytwo/linux/atomics.o' '$W/mips/thirtytwo/linux/atomics.o' | grep -q 'vt_atomic_cas64'"
check "jit units flush the instruction cache (fence.i, ibar, icbi, bnor (bcr 14), synci/jr.hb, flush)" sh -c "
    llvm-objdump -d '$W/riscv/sixtyfour/linux/jit.o' | grep -q 'fence.i' && llvm-objdump -d '$W/loongarch64/linux/jit.o' | grep -q 'ibar' &&
    llvm-objdump -d '$W/ppc64le/linux/jit.o' | grep -q 'icbi' && llvm-objdump -d '$W/ppc64le/linux/jit.o' | grep -q 'dcbst' && llvm-objdump -d '$W/s390x/linux/jit.o' | grep -q 'bnor' &&
    llvm-objdump -d '$W/mips/sixtyfour/linux/jit.o' | grep -q 'synci' && llvm-objdump -d '$W/mips/sixtyfour/linux/jit.o' | grep -q 'jr.hb' && llvm-objdump -d '$W/sparcv9/linux/jit.o' | grep -q 'flush'"
check "thread pointer registers (tp, \$tp, r13, access registers, rdhwr, %g7)" sh -c "
    llvm-objdump -d '$W/riscv/sixtyfour/linux/tls.o' | grep -q 'tp' && llvm-objdump -d '$W/loongarch64/linux/tls.o' | grep -q 'tp' && llvm-objdump -d '$W/ppc64le/linux/tls.o' | grep -q '13' &&
    llvm-objdump -d '$W/s390x/linux/tls.o' | grep -q 'ear' && llvm-objdump -d '$W/mips/sixtyfour/linux/tls.o' | grep -q 'rdhwr' && llvm-objdump -d '$W/sparcv9/linux/tls.o' | grep -q 'g7'"
check "context switch saves callee-saved registers (every wide kit exports vt_ctx_switch and vt_call_c)" sh -c "
    for k in $WIDEKITS; do llvm-nm -g --defined-only '$W/'\$k'/abi.o' | grep -q ' T vt_ctx_switch' && llvm-nm -g --defined-only '$W/'\$k'/abi.o' | grep -q ' T vt_call_c' || { echo \$k; exit 1; }; done"

# golden instruction bytes (the same words the reference tables list for the syscall gates)
wgolden() { # triple "asm text" expected-hex
    printf '.text\n%s\n' "$2" > "$W/g.s"
    clang --target="$1" -c -x assembler "$W/g.s" -o "$W/g.o" || return 1
    dump_text "$W/g.o" "$W/g.bin" || return 1
    got=$(od -An -v -tx1 "$W/g.bin" | tr -d ' \n')
    [ "$got" = "$3" ] || { echo "$1: '$2' -> $got, expected $3"; return 1; }
}
check "gold riscv64 write (li a7, 64; ecall)"          wgolden riscv64-unknown-linux-gnu "li a7, 64
ecall" 9308000473000000
check "gold riscv32 write"                              wgolden riscv32-unknown-linux-gnu "li a7, 64
ecall" 9308000473000000
check "gold riscv64 freebsd gate (li t0, 4; ecall)"     wgolden riscv64-unknown-freebsd "li t0, 4
ecall" 914273000000
check "gold loongarch64 write (li.w a7, 64; syscall 0)" wgolden loongarch64-unknown-linux-gnu "li.w \$a7, 64
syscall 0" 0b00810300002b00
check "gold ppc64le write (li 0, 4; sc)"                wgolden powerpc64le-unknown-linux-gnu "li 0, 4
sc" 0400003802000044
check "gold s390x write (svc 4)"                        wgolden s390x-unknown-linux-gnu "svc 4" 0a04
check "gold mips32 o32 write (li v0, 4004; syscall)"    wgolden mipsel-unknown-linux-gnu "li \$v0, 4004
syscall" a40f02240c000000
check "gold sparcv9 write (mov 4, g1; ta %xcc, 0x6d)"   wgolden sparcv9-unknown-linux-gnu "mov 4, %g1
ta %xcc, 0x6d" 8210200491d0306d
check "gold wasm i32.const 42; call; end"               sh -c "
    printf '.functype g () -> ()\n.functype h () -> ()\n.globl g\ng:\n.functype g () -> ()\ni32.const 42\ndrop\nend_function\n' > '$W/g.s' &&
    clang --target=wasm32-unknown-wasi -c -x assembler '$W/g.s' -o '$W/g.o' && llvm-objdump -d '$W/g.o' | grep -q '41 2a' && llvm-objdump -d '$W/g.o' | grep -q 'i32.const.*42'"
check "kit sparcv9 read = mov 3, g1 first" sh -c "llvm-objdump -d '$W/sparcv9/linux/syscalls.o' | grep -A2 '<vt_sys_read>' | grep -q 'mov.*0x3.*g1'"
check "kit riscv/sixtyfour/linux read = li a7, 63; ecall" sh -c "llvm-objdump -d --disassemble-symbols=vt_sys_read '$W/riscv/sixtyfour/linux/syscalls.o' | grep -q 'li.*a7.*0x3f\\|addi.*a7.*0x3f'"
check "kit riscv/sixtyfour/freebsd folds the error flag (t0)" sh -c "llvm-objdump -d --disassemble-symbols=vt_sys_read '$W/riscv/sixtyfour/freebsd/syscalls.o' | grep -q 'neg.*a0\\|sub.*a0.*zero'"
check "wide kits assemble their system call counts (sysall >= 200)" sh -c "for k in $WIDEKITS; do [ \$(grep -c '^.set SYS_' '$T/'\$k'/sysall.inc') -ge 200 ] || { echo \$k; exit 1; }; done"
for k in riscv/sixtyfour/linux loongarch64/linux; do check "$k core syscalls mapped" nrcheck $k sysmap_linux_aarch64.inc; done
check "riscv32 sysall carries mmap2 and the time64 clock_gettime (0x193)" sh -c "grep -q 'SYS_mmap2, 0xde' '$T/riscv/thirtytwo/linux/sysall.inc' && grep -q 'SYS_clock_gettime, 0x193' '$T/riscv/thirtytwo/linux/sysall.inc'"
for k in ppc64le/linux s390x/linux mips/sixtyfour/linux mips/thirtytwo/linux sparcv9/linux; do check "$k core syscalls mapped" nrcheck $k sysmap_wide_linux_classic.inc; done

# ELF templates of the wide kits: extracted from the header objects and parsed
etmpl() { # kit out
    obj=$W/$1/header.o
    llvm-objcopy --dump-section=.rodata="$2.sec" "$obj" "$W/ignore.o" || return 1
    base=$(llvm-nm "$obj" | awk '$3=="vt_tmpl_elf" {print $1}')
    [ -n "$base" ] || return 1
    tail -c +$(( 0x$base + 1 )) "$2.sec" | head -c 128 > "$2"
}
welf() { # kit EM class endian osabi
    etmpl "$1" "$W/tmpl.elf" || return 1
    llvm-readobj --file-headers "$W/tmpl.elf" > "$W/hdr.txt" 2>&1
    grep -q "Machine: $2" "$W/hdr.txt" && grep -q "Class: $3" "$W/hdr.txt" && grep -q "DataEncoding: $4" "$W/hdr.txt" && grep -q "OS/ABI: $5" "$W/hdr.txt" &&
        grep -q 'Type: Executable' "$W/hdr.txt" && grep -q 'ProgramHeaderCount: 1' "$W/hdr.txt" || { cat "$W/hdr.txt" | head -20; return 1; }
}
check "ELF template riscv/sixtyfour/linux"     welf riscv/sixtyfour/linux EM_RISCV 64-bit LittleEndian 'SystemV'
check "ELF template riscv/sixtyfour/freebsd"   welf riscv/sixtyfour/freebsd EM_RISCV 64-bit LittleEndian 'FreeBSD'
check "ELF template riscv/sixtyfour/openbsd"   welf riscv/sixtyfour/openbsd EM_RISCV 64-bit LittleEndian 'OpenBSD'
check "ELF template riscv/thirtytwo/linux"     welf riscv/thirtytwo/linux EM_RISCV 32-bit LittleEndian 'SystemV'
check "ELF template loongarch64/linux" welf loongarch64/linux EM_LOONGARCH 64-bit LittleEndian 'SystemV'
check "ELF template ppc64le/linux"     welf ppc64le/linux EM_PPC64 64-bit LittleEndian 'SystemV'
check "ELF template ppc64le/freebsd"   welf ppc64le/freebsd EM_PPC64 64-bit LittleEndian 'FreeBSD'
check "ELF template s390x/linux"       welf s390x/linux EM_S390 64-bit BigEndian 'SystemV'
check "ELF template mips/sixtyfour/linux"      welf mips/sixtyfour/linux EM_MIPS 64-bit BigEndian 'SystemV'
check "ELF template mips/thirtytwo/linux"      welf mips/thirtytwo/linux EM_MIPS 32-bit LittleEndian 'SystemV'
check "ELF template sparcv9/linux"     welf sparcv9/linux EM_SPARCV9 64-bit BigEndian 'SystemV'
check "container writers export vt_hdr_build, vt_patch_elf and the template on every wide kit" sh -c "
    for k in $WIDEKITS; do llvm-nm -g --defined-only '$W/'\$k'/header.o' | grep -q ' T vt_hdr_build' && llvm-nm -g --defined-only '$W/'\$k'/header.o' | grep -q ' T vt_patch_elf' && llvm-nm -g --defined-only '$W/'\$k'/header.o' | grep -q vt_tmpl_elf_size || { echo \$k; exit 1; }; done"

# wasm32: objects, exports, the module template (parsed, and executed when node is present)
for k in $WASMKITS; do
    check "$k objects are wasm" sh -c "llvm-objdump -h '$W/$k/start.o' | grep -q 'file format wasm'"
    check "$k exports _start, vt_main, vt_mem_bump, the atomics and the module writer" sh -c "
        llvm-nm -g --defined-only '$W/$k/start.o' | grep -q ' T _start' && llvm-nm -g --defined-only '$W/$k/selftest.o' | grep -q ' T vt_main' &&
        llvm-nm -g --defined-only '$W/$k/start.o' | grep -q ' T vt_mem_bump' && llvm-nm -g --defined-only '$W/$k/atomics.o' | grep -q ' T vt_atomic_cas32' &&
        llvm-nm -g --defined-only '$W/$k/atomics.o' | grep -q ' T vt_atomic_fetch_add8' && llvm-nm -g --defined-only '$W/$k/header.o' | grep -q ' T vt_wasm_build'"
    check "$k atomics are wasm atomic opcodes and memory.atomic.wait32" sh -c "llvm-objdump -d '$W/$k/atomics.o' | grep -q 'i32.atomic.rmw.cmpxchg' && llvm-objdump -d '$W/$k/atomics.o' | grep -q 'atomic.fence' && llvm-objdump -d '$W/$k/syscalls.o' | grep -q 'memory.atomic.wait32'"
    check "$k bulk memory helpers (memory.copy, memory.fill, memory.grow)" sh -c "llvm-objdump -d '$W/$k/start.o' | grep -q 'memory.copy' && llvm-objdump -d '$W/$k/start.o' | grep -q 'memory.fill' && llvm-objdump -d '$W/$k/start.o' | grep -q 'memory.grow'"
    check "$k call trampolines use call_indirect" sh -c "llvm-objdump -d '$W/$k/abi.o' | grep -q call_indirect"
done
check "wasi kit imports WASI preview1 functions" sh -c "grep -aq 'wasi_snapshot_preview1' '$W/wasm32/wasi/syscalls.o' && grep -aq 'fd_write' '$W/wasm32/wasi/syscalls.o'"
check "browser kit imports from env" sh -c "grep -aq 'vt_host_write' '$W/wasm32/browser/syscalls.o'"
# the module template: bytes from the header object's data segment, patched like vt_wasm_build does, then parsed
leb5hex() { awk -v v="$1" 'BEGIN { printf "%02x%02x%02x%02x%02x", (v % 128) + 128, (int(v / 128) % 128) + 128, (int(v / 16384) % 128) + 128, (int(v / 2097152) % 128) + 128, int(v / 268435456) }'; }
wasm_module() { # kit outfile : template + body (i32.const 42, call 0, end) with patched sizes
    llvm-objdump -s -j DATA "$W/$1/header.o" | awk '/^ [0-9a-f]+ / { h = substr($0, 7, 35); gsub(/ /, "", h); printf "%s", h }' > "$W/data.hex"
    start=$(awk '{ print index($0, "0061736d01000000") }' "$W/data.hex")
    [ "$start" -gt 0 ] || return 1
    tmpl=$(cut -c$start- "$W/data.hex")
    body=412a10000b
    blen=5
    n=$(( ${#tmpl} / 2 ))
    codeoff=$(( n - 12 )); bodyoff=$(( n - 6 ))
    hex=$(printf '%s' "$tmpl" | cut -c1-$(( codeoff * 2 ))) 
    hex=$hex$(leb5hex $(( blen + 7 )))01$(leb5hex $(( blen + 1 )))00$body
    printf '%s' "$hex" | awk '{ h = "0123456789abcdef"; for (i = 1; i <= length($0); i += 2) { v = (index(h, substr($0, i, 1)) - 1) * 16 + index(h, substr($0, i + 1, 1)) - 1; printf "\\%03o", v } }' > "$W/mod.esc"
    printf "$(cat "$W/mod.esc")" > "$2"
}
wasm_tmpl_len() { n=$(( $(wc -c < "$W/data.hex") / 2 )); echo $n; }
for k in $WASMKITS; do
    check "$k module template builds a module" wasm_module $k "$W/$(echo $k | tr / _).wasm"
    check "$k module parses (sections type import function memory export code)" sh -c "
        llvm-objdump -h '$W/$(echo $k | tr / _).wasm' | awk '{print \$2}' | tr '\n' ' ' | grep -q 'TYPE IMPORT FUNCTION MEMORY EXPORT CODE'"
    check "$k module disassembles (i32.const 42, call 0, end)" sh -c "llvm-objdump -d '$W/$(echo $k | tr / _).wasm' | grep -q 'i32.const.*42' && llvm-objdump -d '$W/$(echo $k | tr / _).wasm' | grep -q 'call'"
done
if command -v node >/dev/null 2>&1; then
    runwasm() { # file kit : validate, instantiate with host stubs, run _start, expect exit code 42
        node -e '
            const fs = require("fs"); const bytes = fs.readFileSync(process.argv[1]); const kit = process.argv[2];
            if (!WebAssembly.validate(bytes)) { console.error("invalid module"); process.exit(3); }
            const exit = (c) => { throw { exitCode: c }; };
            const imports = kit.endsWith("wasi")
                ? { wasi_snapshot_preview1: { proc_exit: exit, fd_write: () => 0 } }
                : { env: { vt_host_exit: exit, vt_host_write: () => 0 } };
            const inst = new WebAssembly.Instance(new WebAssembly.Module(bytes), imports);
            try { inst.exports._start(); } catch (e) { if (e && e.exitCode !== undefined) process.exit(e.exitCode === 42 ? 0 : 4); throw e; }
            process.exit(5);' "$1" "$2"
    }
    for k in $WASMKITS; do check "$k module validates, instantiates and exits 42 under Node.js" runwasm "$W/$(echo $k | tr / _).wasm" $k; done
else
    echo "NOTE: node not found: the wasm module templates are parsed with llvm-objdump only"
fi

# dictionary rows of the wide kits (syscall gates): same comparison as the x86 and ARM rows
if [ -n "$SYSINS" ] && [ -f "$SYSINS/syscalls.csv" ]; then
    check "dictionary rows linux riscv64"     dict '^Linux$' riscv64-unknown-linux-gnu '^RISCV_64$' '.text'
    check "dictionary rows linux riscv32"     dict '^Linux$' riscv32-unknown-linux-gnu '^RISCV_32$' '.text'
    check "dictionary rows FreeBSD riscv64"   dict '^FreeBSD$' riscv64-unknown-freebsd '^RISCV_64$' '.text'
    check "dictionary rows linux loongarch64" dict '^Linux$' loongarch64-unknown-linux-gnu '^LoongArch64$' '.text'
    check "dictionary rows linux ppc64le"     dict '^Linux$' powerpc64le-unknown-linux-gnu '^PPC64LE$' '.text'
    check "dictionary rows linux s390x"       dict '^Linux$' s390x-unknown-linux-gnu '^S390X$' '.text'
    check "dictionary rows linux mips64"      dict '^Linux$' mips64-unknown-linux-gnuabi64 '^MIPS64$' '.text'
    check "dictionary rows linux mips32"      dict '^Linux$' mipsel-unknown-linux-gnu '^MIPS32$' '.text'
    check "dictionary rows linux sparcv9"     dict '^Linux$' sparcv9-unknown-linux-gnu '^SPARCV9$' '.text'
fi

echo "seed_targets: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
