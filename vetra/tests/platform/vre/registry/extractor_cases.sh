#!/bin/sh
# extractor_cases.sh : extract_errors.sh on a throwaway tree: every constant spelling, the module rule, the ignored forms, band comments and the band
# table of the document. The expected text is written by hand.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
export LC_ALL=C
T=$(mktemp -d "${TMPDIR:-/tmp}/regextract.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
mkdir -p "$T/vetra/std/pkg" "$T/vetra/std/loose"
: > "$T/vetra/std/pkg/vpi.vtra"
cat > "$T/vetra/std/pkg/errors.vtra" <<'EOS'
# errors of pkg, band E0010..E0019
$const: int64 ERR_PKG_DEC <- 11;
$const: int64 PKG_E_HEX <- 0x20;
$const: int64 PKG_ERR_NEG <- 0 - 300;
$const: int64 ERR_PKG_SIGN <- -301;
$const: int64 PKG_E_NOENT <- -2;
$const: int64 PKG_E_ALIAS <- Other::ERR_X as int64;
$const: int64 ERR_PKG_EXPR <- BASE + 4;
$const: int64 ERR_PKG_ZERO <- 0;
$const: int64 PKG_BAND_FIRST_ERR <- 5;
$const: int64 PKG_E_BAND_FIRST <- 10;
$const: int64 PKG_E_BAND_LAST <- 19;
$const: int64 ERROR_NOT_ONE <- 5;
$const: int64 EXIT_CODE <- 5;
$const: int64 ERR_TWO_ON_ONE_LINE <- 12; $const: int64 ERR_SECOND <- 13;
EOS
printf '# E0001..E0002 mentioned in a loose file\n$const: int64 LOOSE_E_ONE <- 1;\n' > "$T/vetra/std/loose/part.vtra"
mkdir -p "$T/docs"
printf '| `E0001`–`E0099` | Alpha domain | x | y |\n| `E0100`–`E0199` | Reserved (growth) | - | |\n### 8.2.1 later\n| `E0001`–`E0050` | not read | x | y |\n' > "$T/docs/doc.md"
sh "$VETRA/platform/vre/registry/tools/extract_errors.sh" -r "$T/vetra" -d "$T/docs/doc.md" > "$T/got" || { echo "extractor_cases: run failed"; exit 1; }
printf 'D\t0001\t0099\tAlpha domain\nD\t0100\t0199\t-\nB\tstd/loose/part\tstd/loose/part.vtra\t1\t0001\t0002\nC\tstd/loose/part\tstd/loose/part.vtra\t2\tLOOSE_E_ONE\t1\nB\tstd/pkg\tstd/pkg/errors.vtra\t1\t0010\t0019\nC\tstd/pkg\tstd/pkg/errors.vtra\t2\tERR_PKG_DEC\t11\nC\tstd/pkg\tstd/pkg/errors.vtra\t3\tPKG_E_HEX\t32\nC\tstd/pkg\tstd/pkg/errors.vtra\t4\tPKG_ERR_NEG\t-300\nC\tstd/pkg\tstd/pkg/errors.vtra\t5\tERR_PKG_SIGN\t-301\nN\tstd/pkg\tstd/pkg/errors.vtra\t6\tPKG_E_NOENT\t-2\nA\tstd/pkg\tstd/pkg/errors.vtra\t7\tPKG_E_ALIAS\tOther::ERR_X as int64\nX\tstd/pkg\tstd/pkg/errors.vtra\t8\tERR_PKG_EXPR\tBASE + 4\nC\tstd/pkg\tstd/pkg/errors.vtra\t15\tERR_TWO_ON_ONE_LINE\t12\nC\tstd/pkg\tstd/pkg/errors.vtra\t15\tERR_SECOND\t13\n' > "$T/want"
cmp -s "$T/want" "$T/got" || { echo "extractor_cases: output differs"; diff "$T/want" "$T/got"; exit 1; }
echo "extractor_cases: ok"
