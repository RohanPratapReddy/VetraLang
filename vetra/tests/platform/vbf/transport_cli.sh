#!/bin/sh
# transport_cli.sh : the pipeline transport driver (platform/vdk/pipeline/transport_main.vtra) over pipes: a corpus module is sent in each protection mode and received byte for byte,
# and a patched byte, a truncation, a wrong key, a wrong mode and an unknown target are refused. Environment: BUILD (function from run.sh), RUN (scratch folder), HERE, VETRA.
KS=000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f
KE=202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f
KW=ff02030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f20
M=$HERE/convert_vtra.vbf
BUILD "$VETRA/platform/vdk/pipeline/transport_main.vtra" "$RUN/tm" || { echo "transport_cli: driver build failed"; exit 1; }
ok=0; bad=0
pass() { ok=$((ok+1)); echo "ok $1"; }
fail() { bad=$((bad+1)); echo "FAIL $1"; }
send() { { printf 'PT send %s 0 2 400 %s %s %s base\n' "$1" "$KS" "$KE" "$2"; cat "$M"; } | "$RUN/tm" > "$3" 2> "$RUN/tm.err"; }
recv() { { printf 'PT receive %s %s %s\n' "$1" "${4:-$KS}" "$KE"; cat "$2"; } | "$RUN/tm" > "$3" 2> "$RUN/tm.err"; }
for mode in 0 1 2 3; do
    send $mode x86_64-unknown-linux-gnu "$RUN/tr$mode" && recv $mode "$RUN/tr$mode" "$RUN/img$mode" && cmp -s "$M" "$RUN/img$mode" && pass "mode $mode: module crosses byte for byte" || fail "mode $mode round trip"
done
if send 3 mips-unknown-none "$RUN/trx"; then fail "unknown target accepted"; else pass "unknown target refused: $(cat "$RUN/tm.err")"; fi
if recv 1 "$RUN/tr3" "$RUN/imgx"; then fail "mode mismatch accepted"; else pass "wrong mode refused: $(cat "$RUN/tm.err")"; fi
if recv 3 "$RUN/tr3" "$RUN/imgx" "$KW"; then fail "wrong key accepted"; else pass "wrong key refused: $(cat "$RUN/tm.err")"; fi
SZ=$(wc -c < "$RUN/tr3")
head -c $((SZ - 40)) "$RUN/tr3" > "$RUN/trt"
if recv 3 "$RUN/trt" "$RUN/imgx"; then fail "truncated transfer accepted"; else pass "truncated transfer refused: $(cat "$RUN/tm.err")"; fi
bits=0; flips=0
for pos in 3 9 20 40 77 150 333 500 800 1200 1700 2100 $((SZ - 5)); do
    cp "$RUN/tr3" "$RUN/trf"
    printf '\377' | dd of="$RUN/trf" bs=1 seek=$pos conv=notrunc 2> /dev/null
    flips=$((flips+1))
    recv 3 "$RUN/trf" "$RUN/imgx" && bits=$((bits+1))
done
[ "$bits" -eq 0 ] && pass "$flips patched bytes of the transfer all refused" || fail "$bits patched transfers accepted"
for mode in 0 1; do
    cp "$RUN/tr$mode" "$RUN/trf"
    # the last byte of the last frame is payload: patched, the frame address of the manifest rejects it (also in plain mode)
    L=$(wc -c < "$RUN/trf"); printf '\125' | dd of="$RUN/trf" bs=1 seek=$((L - 1)) conv=notrunc 2> /dev/null
    if recv $mode "$RUN/trf" "$RUN/imgx"; then fail "mode $mode: patched payload accepted"; else pass "mode $mode: patched payload refused: $(cat "$RUN/tm.err")"; fi
done
echo "transport_cli: $ok ok, $bad failed"
[ "$bad" -eq 0 ]
