#!/bin/sh
# cmp_archive_gate.sh : MEASURED size gate of the solid archive (vsa.sh create, context mixing coder, one stream) against `tar | zstd -19` and `tar | xz -9e` on two realistic multi-file corpora taken from the repository itself: docs/platform/vvm (Markdown text) and vetra/platform/vvm/compression/base (source code). Checks per corpus: the archive is smaller than both tar pipelines; verify reports no damaged file; extract restores a tree equal to the corpus (diff -r). Prints "info <corpus> archive=<n> tar_zstd19=<n> tar_xz9e=<n> corpus=<n>" lines and "gate: <n> checks, <f> failed". SKIP (exit 0) without zstd, xz, tar or diff. Minutes of run time: not part of the default gate. Environment: BOOT_COMPILER, TMPDIR.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
REPO=$(cd "$VETRA/.." && pwd)
for t in zstd xz tar diff; do command -v $t >/dev/null 2>&1 || { echo "gate: SKIP (no $t)"; exit 0; }; done
T=$(mktemp -d "${TMPDIR:-/tmp}/archivegate.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
export VSA_BIN=$T/vsa
n=0; f=0
chk() { n=$((n + 1)); if [ "$2" = "$3" ]; then echo "ok $1"; else echo "fail $1 (got $2 want $3)"; f=$((f + 1)); fi; }
one() {
    name=$1; dir=$2
    sh "$VETRA/platform/vvm/compression/solid_archive/tool/vsa.sh" create "$T/$name.vsa" "$dir" m 1 || { chk "${name}_create" 1 0; return; }
    a=$(wc -c < "$T/$name.vsa" | tr -d ' ')
    z=$(cd "$dir" && tar --sort=name --numeric-owner -cf - . | zstd -19 -q -c | wc -c | tr -d ' ')
    x=$(cd "$dir" && tar --sort=name --numeric-owner -cf - . | xz -9e -c | wc -c | tr -d ' ')
    c=$(cd "$dir" && find . -type f -exec cat {} + | wc -c | tr -d ' ')
    echo "info $name archive=$a tar_zstd19=$z tar_xz9e=$x corpus=$c"
    chk "${name}_beats_tar_zstd19" "$([ "$a" -lt "$z" ] && echo 1 || echo 0)" 1
    chk "${name}_beats_tar_xz9e" "$([ "$a" -lt "$x" ] && echo 1 || echo 0)" 1
    chk "${name}_verify_intact" "$(sh "$VETRA/platform/vvm/compression/solid_archive/tool/vsa.sh" verify "$T/$name.vsa" | awk '{print $4}')" 0
    mkdir "$T/$name.out"
    sh "$VETRA/platform/vvm/compression/solid_archive/tool/vsa.sh" extract "$T/$name.vsa" "$T/$name.out" && diff -r "$dir" "$T/$name.out" > /dev/null
    chk "${name}_extract_equals_corpus" "$?" 0
}
one docs "$REPO/docs/platform/vvm"
one code "$VETRA/platform/vvm/compression/base"
echo "gate: $n checks, $f failed"
[ "$f" = 0 ]
