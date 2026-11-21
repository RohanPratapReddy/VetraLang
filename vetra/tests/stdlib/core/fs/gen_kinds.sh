#!/bin/sh
# gen_kinds.sh [--check] : FsErrorKind (std-fs-library 12.2) against the document table and the Linux UAPI headers: every errno the document names maps to the kind the document
# gives (EROFS to PERMISSION_DENIED; EFBIG, EMLINK, ESTALE, ETIMEDOUT to ERR_FS_IO), the errno numbers come from the headers of the build host.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../support/platform/gen_lib.sh"
export LC_ALL=C
EB=/usr/include/asm-generic/errno-base.h; EN=/usr/include/asm-generic/errno.h
[ -f "$EB" ] && [ -f "$EN" ] || { echo "SKIP(headers)"; exit 0; }
OUT=$HERE
if [ "${1:-}" = "--check" ]; then OUT=$(mktemp -d "${TMPDIR:-/tmp}/genkinds.XXXXXX") || exit 99; trap 'rm -rf "$OUT"' EXIT; fi
errno_of() { v=$(awk -v n="$1" '$1 == "#define" && $2 == n { print $3; exit }' "$EB" "$EN"); case $v in [0-9]*) echo "$v" ;; ?*) errno_of "$v" ;; esac; }
gen_init errno_kinds "$OUT"
gen_import '$stdlib::fs;'
gen_group errno_to_kind
for pair in ENOENT:13940 EACCES:13941 EPERM:13941 EROFS:13941 EEXIST:13942 EISDIR:13943 ENOTDIR:13944 ELOOP:13946 EXDEV:13947 ENOSPC:13948 EDQUOT:13948 \
            ENOTEMPTY:13952 ENAMETOOLONG:13953 EBUSY:13954 ETXTBSY:13954 EINVAL:13955 EMFILE:13956 ENFILE:13956 EWOULDBLOCK:13957 EAGAIN:13957 ENOSYS:13958 \
            EOPNOTSUPP:13958 EIO:13959 EFBIG:13959 EMLINK:13959 ESTALE:13959 ETIMEDOUT:13959 EINTR:13959 EPIPE:13959; do
    name=${pair%%:*}; kind=${pair##*:}; v=$(errno_of "$name")
    [ -n "$v" ] || { echo "gen_kinds: no value for $name"; exit 1; }
    gen_u "kind_of_$name" "FsError_kind_of(0 - $v)" "$kind"
    gen_u "os_code_$name" "FsError_os_code(0 - $v)" "$v"
done
gen_group kinds_without_errno
gen_u unexpected_eof 'FsError_kind_of(IO_E_UNEXPECTED_EOF)' 13945
gen_u invalid_path_encoding 'FsError_kind_of(FS_E_INVALID_PATH_ENCODING)' 13949
gen_u poisoned_file_is_io 'FsError_kind_of(FS_E_POISONED)' 13959
gen_u success_has_no_kind 'FsError_kind_of(5)' 0
gen_u os_code_of_eof 'FsError_os_code(IO_E_UNEXPECTED_EOF)' 0
gen_u os_code_of_path_encoding 'FsError_os_code(FS_E_INVALID_PATH_ENCODING)' 0
gen_group kind_names
i=0
for name in NOT_FOUND PERMISSION_DENIED ALREADY_EXISTS IS_A_DIRECTORY NOT_A_DIRECTORY UNEXPECTED_EOF SYMLINK_LOOP CROSS_DEVICE_LINK STORAGE_FULL INVALID_PATH_ENCODING \
            NVME_DMA_UNALIGNED NVME_IO_TIMEOUT NOT_EMPTY NAME_TOO_LONG BUSY INVALID_ARGUMENT TOO_MANY_OPEN LOCK_CONFLICT UNSUPPORTED IO; do
    code=$((13940 + i)); i=$((i + 1))
    gen_s "name_$code" "FsError_kind_name($code)" "ERR_FS_$name"
    gen_u "enum_$name" "FsErrorKind::ERR_FS_$name as uint64" "$code"
done
gen_s name_below_band 'FsError_kind_name(13939)' ''
gen_s name_above_band 'FsError_kind_name(13960)' ''
n=0
for code in 13940 13941 13942 13943 13944 13945 13946 13947 13948 13949 13950 13951; do
    n=$((n + 1)); gen_s "legacy_$code" "FsError_legacy_name($code)" "$(printf 'ERR_FS_%03d' $n)"
done
gen_s legacy_has_no_row_for_new_kinds 'FsError_legacy_name(13952)' ''
gen_group record
gen_pre '$fn:"mk"() -> FsError { $ret FsError_make(0 - 2, "open", "a/b"); }'
gen_u kind 'mk().kind' 13940
gen_u os_code 'mk().os_code' 2
gen_s operation 'mk().operation' open
gen_s path 'mk().path' a/b
gen_finish
if [ "${1:-}" = "--check" ]; then gen_compare errno_kinds "$OUT" "$HERE" || exit 1; echo "gen_kinds: current"; fi
