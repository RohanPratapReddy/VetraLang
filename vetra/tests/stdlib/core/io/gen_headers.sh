#!/bin/sh
# gen_headers.sh [--check] : errno and open flag numbers of the io module against the Linux UAPI headers of the build host (the independent oracle).
# Writes headers_table.vtra and headers_table.expect; --check compares a fresh generation with the committed files. SKIP when the headers are absent.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../support/platform/gen_lib.sh"
export LC_ALL=C
EB=/usr/include/asm-generic/errno-base.h; EN=/usr/include/asm-generic/errno.h; FC=/usr/include/asm-generic/fcntl.h
[ -f "$EB" ] && [ -f "$EN" ] && [ -f "$FC" ] || { echo "SKIP(headers)"; exit 0; }
OUT=$HERE
if [ "${1:-}" = "--check" ]; then OUT=$(mktemp -d "${TMPDIR:-/tmp}/genhdr.XXXXXX") || exit 99; trap 'rm -rf "$OUT"' EXIT; fi
errno_of() { awk -v n="$1" '$1 == "#define" && $2 == n { print $3; exit }' "$EB" "$EN"; }
flag_of() { if [ "$1" = O_SYNC ]; then a=$(flag_of __O_SYNC); b=$(flag_of O_DSYNC); echo $((a | b)); return; fi; v=$(awk -v n="$1" '$1 == "#define" && $2 == n { print $3; exit }' "$FC"); printf '%d' "0$v"; }
gen_init headers_table "$OUT"
gen_import '$stdlib::io;'
gen_group errno_values
for pair in EPERM:PERM ENOENT:NOENT EINTR:INTR EIO:IO EBADF:BADF EAGAIN:AGAIN ENOMEM:NOMEM EACCES:ACCES EFAULT:FAULT EBUSY:BUSY EEXIST:EXIST EXDEV:XDEV \
            ENOTDIR:NOTDIR EISDIR:ISDIR EINVAL:INVAL EMFILE:MFILE ENOTTY:NOTTY EFBIG:FBIG ENOSPC:NOSPC ESPIPE:SPIPE EROFS:ROFS EPIPE:PIPE ENAMETOOLONG:NAMETOOLONG \
            ENOSYS:NOSYS ENOTEMPTY:NOTEMPTY ELOOP:LOOP EILSEQ:ILSEQ ENOBUFS:NOBUFS ETIMEDOUT:TIMEDOUT ECANCELED:CANCELED; do
    name=${pair%%:*}; short=${pair##*:}; v=$(errno_of "$name")
    gen_i "IO_E_$short" "IO_E_$short" "0 - $v"
    gen_s "name_$name" "IoError_errno_name($v)" "$name"
    gen_u "errc_$name" "IoError_errc_code($v)" "$((13000 + v))"
done
gen_group open_flags
for pair in O_CREAT:IO_O_CREAT O_EXCL:IO_O_EXCL O_TRUNC:IO_O_TRUNC O_APPEND:IO_O_APPEND O_NONBLOCK:IO_O_NONBLOCK O_DSYNC:IO_O_DSYNC O_DIRECTORY:IO_O_DIRECTORY \
            O_NOFOLLOW:IO_O_NOFOLLOW O_CLOEXEC:IO_O_CLOEXEC O_SYNC:IO_O_SYNC; do
    gen_u "${pair%%:*}" "${pair##*:}" "$(flag_of "${pair%%:*}")"
done
gen_finish
if [ "${1:-}" = "--check" ]; then gen_compare headers_table "$OUT" "$HERE" || exit 1; echo "gen_headers: current"; fi
