#!/bin/sh
# perf_large.sh : multi megabyte performance report of the compression engine (no thresholds, never fails on speed; NOT part of the default gate). Per configuration and input kind it builds perf_large_unit twice (phase 0: generate the input and encode; phase 1: also decode and compare), times both runs with the shell clock and prints one line: configuration, input kind, input bytes, output bytes, ratio, encode MB/s, decode MB/s, round trip ok. The encode time includes generating the input (a few percent of the run); the decode time is the difference of the two runs. A round trip that does not restore the input exactly makes the script exit 1 (speed never does); a refusal of the codec (ERR_CMP_OUTPUT_LIMIT for incompressible input, ERR_CMP_DST_TOO_SMALL when the output would not fit) is printed as refused(code) and is not a failure. A rate of 0.0 means below 0.05 MB/s or below the timer resolution.
#   Environment: BOOT_COMPILER, TMPDIR, KIB (input size in KiB of the byte oriented configurations, default 4096, at most 4096), SLOW_KIB (input size of the neural configurations, default 256), CONFIGS (default "0 1 2 3 4 5 6"), KINDS (default "0 1 2": text like, pseudo random, structured binary).
#   Configurations: 0 zstd frame, 1 deflate frame, 2 block router (zstd route), 3 neural_ac built in model, 4 neural_blocks with the integer formula predictor, 5 rank_pack automatic unit, 6 BPE (456 tokens) with rank_pack (encode only: the tokenizer round trip is covered by the gate).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../.." && pwd)
[ -n "${BOOT_COMPILER:-}" ] || BOOT_COMPILER=$(sh "$VETRA/tests/stdlib/support/runtime/toolchain.sh") || { echo "perf: no compiler"; exit 1; }
export BOOT_COMPILER
T=$(mktemp -d "${TMPDIR:-/tmp}/perflarge.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
rc=0
echo "cfg kind in_bytes out_bytes ratio enc_MBps dec_MBps ok"
ms() { s=$(date +%s%N); "$@" > "$T/out" 2> "$T/err"; e=$(date +%s%N); echo $(( (e - s) / 1000000 )); }
for cfg in ${CONFIGS:-0 1 2 3 4 5 6}; do
    kib=${KIB:-4096}
    case $cfg in 3|4) kib=${SLOW_KIB:-256} ;; 6) kib=${KIB:-1024}; [ "$kib" -gt 1024 ] && kib=1024 ;; esac
    for kind in ${KINDS:-0 1 2}; do
        for phase in 0 1; do
            sed "s/@CFG@/$cfg/g; s/@KIND@/$kind/g; s/@KIB@/$kib/g; s/@PHASE@/$phase/g" "$HERE/perf_large_unit.vtra" > "$T/perf_large_unit.vtra"
            if ! sh "$HERE/build_unit.sh" "$T/perf_large_unit.vtra" "$T/unit$phase.bin" > "$T/build.log" 2>&1; then echo "$cfg $kind build failed"; head -3 "$T/build.log"; rc=1; continue 2; fi
        done
        t0=$(ms "$T/unit0.bin"); cp "$T/out" "$T/out0"
        t1=$(ms "$T/unit1.bin"); cp "$T/out" "$T/out1"
        line=$(awk -v t0="$t0" -v t1="$t1" '$1 == "perf" { n = $4; ratio = ($4 > 0) ? $5 / $4 : 0; enc = (t0 > 0) ? n / 1048.576 / t0 : 0; d = t1 - t0; dec = (d > 0) ? n / 1048.576 / d : 0; ok = $6; if (ok == 8383 || ok == 8384) ok = "refused(" ok ")"; printf "%s %s %s %s %.4f %.1f %.1f %s\n", $2, $3, $4, $5, ratio, enc, dec, ok }' "$T/out1")
        [ -n "$line" ] || { echo "$cfg $kind run failed"; head -3 "$T/err"; rc=1; continue; }
        echo "$line"
        case $line in *" 1"|*" refused("*) : ;; *) rc=1 ;; esac
    done
done
[ "$rc" -eq 0 ] && echo "perf large: every round trip exact" || echo "perf large: a configuration failed"
exit $rc
