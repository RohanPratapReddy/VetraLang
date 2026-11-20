#!/bin/sh
# run.sh : deterministic tests of the x86 seed kits (platform/vdk/seed/targets). POSIX sh + clang/llvm tools + GNU ld + awk.
# Usage: sh run.sh [SYSINS_DIR]     SYSINS_DIR (or $VT_SYSINS_DIR) optionally points at the reference syscall tables for the byte-for-byte check.
# Scratch lives in one mktemp directory; only files are removed (rm -f), then the directories (rmdir). Exit 0 only when no check failed.
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../.." && pwd)
T=$ROOT/platform/vdk/seed/targets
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
KITS="x86_64/linux x86_64/android x86_64/freebsd x86_64/netbsd x86_64/openbsd x86_64/macos x86_64/windows x86_32/linux x86_32/android x86_32/freebsd x86_32/windows x86_16/bios"
UNITS="start syscalls abi tls atomics jit header selftest"
triple() {
    case "$1" in
        x86_64/linux) echo x86_64-unknown-linux-gnu ;; x86_64/android) echo x86_64-unknown-linux-android ;;
        x86_64/freebsd) echo x86_64-unknown-freebsd ;; x86_64/netbsd) echo x86_64-unknown-netbsd ;;
        x86_64/openbsd) echo x86_64-unknown-openbsd ;; x86_64/macos) echo x86_64-apple-macos ;;
        x86_64/windows) echo x86_64-pc-windows-msvc ;; x86_32/linux) echo i686-unknown-linux-gnu ;;
        x86_32/android) echo i686-unknown-linux-android ;; x86_32/freebsd) echo i686-unknown-freebsd ;;
        x86_32/windows) echo i686-pc-windows-msvc ;; x86_16/bios) echo i386-pc-none-elf ;;
    esac
}
asm() { # kit unit outfile
    clang --target="$(triple "$1")" -c -x assembler -I"$T" -I"$T/$1" "$T/$1/$2.s" -o "$3"
}

# ---- 1. every unit of every kit assembles for its triple; all 8 files are present
for k in $KITS; do
    mkdir -p "$W/$k"
    [ -f "$T/$k/README.md" ] || bad "missing $k/README.md"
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
        llvm-readobj --sections '$W/x86_64/windows/start.o' '$W/x86_64/windows/syscalls.o' 2>/dev/null | grep -q \"Name: \$s \" || { echo missing \$s; exit 1; }
    done"
check "windows x64 unwind records for every API frame" sh -c "[ \$(llvm-readobj --unwind '$W/x86_64/windows/syscalls.o' 2>/dev/null | grep -c StartAddress) -ge 40 ]"
check "windows x86_32 object is COFF i386" sh -c "llvm-readobj --file-headers '$W/x86_32/windows/start.o' | grep -q IMAGE_FILE_MACHINE_I386"
check "macos objects are Mach-O with __text" sh -c "llvm-readobj --sections '$W/x86_64/macos/syscalls.o' | grep -q 'Name: __text'"
check "macos syscall numbers carry class 2 (0x2000000)" sh -c "llvm-objdump -d '$W/x86_64/macos/syscalls.o' | grep -q 'movl.*\\\$0x200000'"
check "linux x86_64 exports vt_sys_read as FUNC" sh -c "llvm-readobj --symbols '$W/x86_64/linux/syscalls.o' | grep -A8 'Name: vt_sys_read' | grep -q 'Type: Function'"
check "openbsd records pinned syscall sites" sh -c "llvm-readobj --sections '$W/x86_64/openbsd/syscalls.o' | grep -q '.openbsd.syscalls'"
check "freebsd/netbsd/openbsd kits carry ABI notes" sh -c "
    llvm-readobj --sections '$W/x86_64/freebsd/start.o' | grep -q '.note.tag' &&
    llvm-readobj --sections '$W/x86_64/netbsd/start.o' | grep -q '.note.netbsd.ident' &&
    llvm-readobj --sections '$W/x86_64/openbsd/start.o' | grep -q '.note.openbsd.ident'"
check "android kit carries the .note.android.ident" sh -c "llvm-readobj --sections '$W/x86_64/android/start.o' | grep -q '.note.android.ident'"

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
check "link x86_64/linux" link_run x86_64/linux elf_x86_64
check "RUN x86_64/linux selftest (syscalls atomics futex pipe signal tls coroutine jit thread)" run_selftest x86_64/linux
for k in x86_64/android x86_64/freebsd x86_64/netbsd x86_64/openbsd; do check "link-only $k" link_run "$k" elf_x86_64; done
for k in x86_32/linux x86_32/android x86_32/freebsd; do check "link-only $k" link_run "$k" elf_i386; done
cat > "$W/p32.s" <<'EOF'
.intel_syntax noprefix
.globl _start
_start: mov eax, 1
        mov ebx, 7
        int 0x80
EOF
if clang --target=i686-unknown-linux-gnu -c -x assembler "$W/p32.s" -o "$W/p32.o" && ld -m elf_i386 -static -nostdlib -e _start -o "$W/p32.bin" "$W/p32.o" && "$W/p32.bin"; [ $? = 7 ]; then
    if "$W/p32.bin" >/dev/null 2>&1; [ $? = 7 ]; then
        check "RUN x86_32/linux selftest (int 0x80 / vdso, set_thread_area, clone)" run_selftest x86_32/linux
    fi
else
    echo "NOTE: 32-bit executables cannot run on this host: x86_32 linux selftest is assemble/link only"
fi

# ---- 6. container writers: run hdrtest natively, execute ELF outputs, parse PE and Mach-O outputs with llvm-readobj
for a in x86_64 x86_32; do
    case $a in x86_64) tr=x86_64-unknown-linux-gnu; em=elf_x86_64 ;; x86_32) tr=i686-unknown-linux-gnu; em=elf_i386 ;; esac
    for u in start syscalls hdrtest; do clang --target=$tr -c -x assembler -I"$T" -I"$T/$a/linux" "$T/$a/linux/$u.s" -o "$W/$a-$u.o" || bad "assemble $a hdrtest/$u"; done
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
    case $a in x86_64) tr=x86_64-unknown-linux-gnu; em=elf_x86_64 ;; x86_32) tr=i686-unknown-linux-gnu; em=elf_i386 ;; esac
    clang --target=$tr -c -x assembler -I"$T" -I"$T/$a/linux" "$T/$a/linux/wintest.s" -o "$W/$a-wintest.o" || bad "assemble $a wintest"
    ld -m $em -static -nostdlib -e _start -o "$W/$a-wintest" "$W/$a-start.o" "$W/$a-syscalls.o" "$W/$a-wintest.o" || bad "link $a wintest"
done
check "x86_64 windows text helpers (native)" "$W/x86_64-wintest"
if [ -f "$W/p32.bin" ]; then check "x86_32 windows text helpers (native)" "$W/x86_32-wintest"; fi

# ---- 8. x86_16 boot image: links at 0x7c00, 0x55 0xaa at 510, boot code fits in one sector, disassembles as real-mode code
BI="$W/x86_16/bios"
check "x86_16 image link" ld -m elf_i386 -T "$T/x86_16/bios/link.ld" --oformat binary -o "$BI/image.bin" "$BI/start.o" "$BI/syscalls.o" "$BI/abi.o" "$BI/tls.o" "$BI/atomics.o" "$BI/jit.o" "$BI/header.o" "$BI/selftest.o"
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
check "linux x86_64 core syscalls mapped"   nrcheck x86_64/linux sysmap_linux_x86_64.inc
check "freebsd x86_64 core syscalls mapped" nrcheck x86_64/freebsd sysmap_freebsd_x86_64.inc
check "netbsd x86_64 core syscalls mapped"  nrcheck x86_64/netbsd sysmap_netbsd_x86_64.inc
check "openbsd x86_64 core syscalls mapped" nrcheck x86_64/openbsd sysmap_openbsd_x86_64.inc
check "macos x86_64 core syscalls mapped"   nrcheck x86_64/macos sysmap_macos_x86_64.inc
check "sysall counts (linux x86_64 >= 300, freebsd >= 300, macos >= 300, windows nt >= 100)" sh -c "
    [ \$(grep -c '^.set SYS_' '$T/x86_64/linux/sysall.inc') -ge 300 ] && [ \$(grep -c '^.set SYS_' '$T/x86_64/freebsd/sysall.inc') -ge 300 ] &&
    [ \$(grep -c '^.set SYS_' '$T/x86_64/macos/sysall.inc') -ge 300 ] && [ \$(grep -c '^.set NT_' '$T/x86_64/windows/sysall.inc') -ge 100 ]"

# ---- 10. optional: dictionary rows (reference tables) assembled and compared byte for byte
if [ -n "$SYSINS" ] && [ -f "$SYSINS/syscalls.csv" ]; then
    dict() { # os-regex triple arch-regex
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
            printf '.intel_syntax noprefix\n.text\n' > "$W/d.s"; printf '%s\n' "$text" | tr ';' '\n' >> "$W/d.s"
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
else
    echo "NOTE: no reference tables given (SYSINS_DIR or VT_SYSINS_DIR): byte-for-byte dictionary check skipped"
fi

echo "seed_targets: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
