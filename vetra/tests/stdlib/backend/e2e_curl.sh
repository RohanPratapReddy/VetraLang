#!/bin/sh
# e2e_curl.sh : builds e2e/serve_demo.src and checks the real server with curl and nc over the loopback (static files, ranges, validators, chunked bodies, gzip, CORS, smuggling, traversal, slowloris).
# Usage: sh e2e_curl.sh   (BOOT_COMPILER as for run.sh; scratch under TMPDIR or /root/.tmp)
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
export LC_ALL=C
W=$(mktemp -d "${TMPDIR:-/root/.tmp}/bke_e2e.XXXXXX") || exit 99
trap 'kill $PID 2>/dev/null; rm -rf "$W"' EXIT
[ -x "${BOOT_COMPILER:-}" ] || { echo "e2e_curl.sh: set BOOT_COMPILER" >&2; exit 2; }
cp "$HERE/e2e/serve_demo.src" "$W/serve_demo.vtra" && sed -i '1s/.*/#/' "$W/serve_demo.vtra"
"$BOOT_COMPILER" "$W/serve_demo.vtra" -o "$W/demo" --arena-mb 48 --root sc="$VETRA/std/core" --root stdlib="$VETRA/std/core" --root sb="$VETRA/std/backend" --root cr="$VETRA/std/crypto" --root sn="$VETRA/std/net" --root sd="$VETRA/std/db" --root sf="$VETRA/std/file" --root bt="$VETRA/platform/vdk/lib" --lang 9 || { echo "build failed"; exit 1; }
mkdir -p "$W/run/www/sub" && cd "$W/run" || exit 1
printf 'hello static file\n' > www/a.txt; printf '<h1>idx</h1>' > www/sub/index.html; printf 'secret\n' > "$W/secret.txt"; ln -s "$W/secret.txt" www/link.txt
"$W/demo" & PID=$!
i=0; while [ ! -s port.txt ] && [ $i -lt 100 ]; do sleep 0.1; i=$((i+1)); done
P=$(cat port.txt); B="http://127.0.0.1:$P"
n=0; bad=0
chk() { n=$((n+1)); if [ "$2" = "$3" ]; then echo "ok $1"; else echo "fail $1 (got '$2' want '$3')"; bad=$((bad+1)); fi; }
chk static_get "$(curl -s $B/static/a.txt)" "hello static file"
chk static_status "$(curl -s -o /dev/null -w '%{http_code}' $B/static/a.txt)" 200
E=$(curl -s -D - -o /dev/null $B/static/a.txt | tr -d '\r' | awk -F': ' 'tolower($1)=="etag"{print $2}')
chk etag_present "$([ -n "$E" ] && echo y)" y
chk if_none_match_304 "$(curl -s -o /dev/null -w '%{http_code}' -H "If-None-Match: $E" $B/static/a.txt)" 304
chk if_match_mismatch_412 "$(curl -s -o /dev/null -w '%{http_code}' -H 'If-Match: "zzz"' $B/static/a.txt)" 412
chk range_206 "$(curl -s -H 'Range: bytes=0-4' $B/static/a.txt)" "hello"
chk range_status "$(curl -s -o /dev/null -w '%{http_code}' -H 'Range: bytes=-6' $B/static/a.txt)" 206
chk range_416 "$(curl -s -o /dev/null -w '%{http_code}' -H 'Range: bytes=900-999' $B/static/a.txt)" 416
chk head_status "$(curl -s -I -o /dev/null -w '%{http_code}' $B/static/a.txt)" 200
chk dir_index "$(curl -s $B/static/sub/)" "<h1>idx</h1>"
chk dir_redirect "$(curl -s -o /dev/null -w '%{http_code}' $B/static/sub)" 308
chk missing_404 "$(curl -s -o /dev/null -w '%{http_code}' $B/static/none.txt)" 404
chk symlink_403 "$(curl -s -o /dev/null -w '%{http_code}' $B/static/link.txt)" 403
chk traversal_encoded "$(curl -s --path-as-is -o /dev/null -w '%{http_code}' "$B/static/%2e%2e/%2e%2e/etc/passwd")" 403
chk traversal_raw "$(curl -s --path-as-is -o /dev/null -w '%{http_code}' "$B/static/../../etc/passwd")" 403
chk encoded_slash_403 "$(curl -s --path-as-is -o /dev/null -w '%{http_code}' "$B/static/sub%2findex.html")" 403
chk post_echo "$(curl -s -d 'payload' $B/echo)" payload
chk chunked_echo "$(curl -s -H 'Transfer-Encoding: chunked' -d 'chunky' $B/echo)" chunky
chk body_413 "$(curl -s -o /dev/null -w '%{http_code}' --data-binary @"$W/secret.txt" -H 'Content-Length: 99999' -m 3 $B/echo)" 413
chk gzip "$(curl -s --compressed $B/text | head -c 9)" "the quick"
chk gzip_header "$(curl -s -D - -o /dev/null -H 'Accept-Encoding: gzip' $B/text | tr -d '\r' | grep -ci '^content-encoding: gzip')" 1
chk cors_allowed "$(curl -s -D - -o /dev/null -H 'Origin: https://good.example' $B/ | tr -d '\r' | grep -ci '^access-control-allow-origin: https://good.example')" 1
chk cors_denied "$(curl -s -D - -o /dev/null -H 'Origin: https://evil.example' $B/ | tr -d '\r' | grep -ci '^access-control-allow-origin')" 0
chk preflight "$(curl -s -o /dev/null -w '%{http_code}' -X OPTIONS -H 'Origin: https://good.example' -H 'Access-Control-Request-Method: POST' $B/echo)" 204
chk livez "$(curl -s $B/livez)" ok
chk request_id "$(curl -s -D - -o /dev/null $B/ | tr -d '\r' | grep -ci '^x-request-id: ')" 1
# raw protocol attacks with nc
chk smuggle_cl_te "$(printf 'POST /echo HTTP/1.1\r\nHost: a\r\nContent-Length: 4\r\nTransfer-Encoding: chunked\r\n\r\n0\r\n\r\nGET /admin HTTP/1.1\r\nHost: a\r\n\r\n' | nc -q1 127.0.0.1 $P | head -1 | tr -d '\r')" "HTTP/1.1 400 Bad Request"
chk smuggle_te_te "$(printf 'POST /echo HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\nTransfer-Encoding: x\r\n\r\n0\r\n\r\n' | nc -q1 127.0.0.1 $P | head -1 | tr -d '\r')" "HTTP/1.1 400 Bad Request"
chk bad_chunk "$(printf 'POST /echo HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\n\r\nzz\r\n\r\n' | nc -q1 127.0.0.1 $P | head -1 | tr -d '\r')" "HTTP/1.1 400 Bad Request"
chk oversize_header "$(printf 'GET / HTTP/1.1\r\nHost: a\r\nX: %s\r\n\r\n' "$(head -c 4000 /dev/zero | tr '\0' a)" | nc -q1 127.0.0.1 $P | head -1 | tr -d '\r')" "HTTP/1.1 431 Request Header Fields Too Large"
chk http_two "$(printf 'GET / HTTP/2.0\r\nHost: a\r\n\r\n' | nc -q1 127.0.0.1 $P | head -1 | tr -d '\r')" "HTTP/1.1 505 HTTP Version Not Supported"
chk no_host "$(printf 'GET / HTTP/1.1\r\n\r\n' | nc -q1 127.0.0.1 $P | head -1 | tr -d '\r')" "HTTP/1.1 400 Bad Request"
# slowloris: a head that never completes is answered 408 and closed; a second client is served meanwhile (fork mode)
( printf 'GET / HTTP/1.1\r\nHost: a\r\nX-Slow: '; sleep 3 ) | nc -q5 127.0.0.1 $P > "$W/slow.out" &
SL=$!
sleep 0.2
chk served_during_slowloris "$(curl -s -m 2 $B/)" root
wait $SL
chk slowloris_408 "$(head -1 "$W/slow.out" | tr -d '\r')" "HTTP/1.1 408 Request Timeout"
echo "e2e: $n checks, $bad failed"
[ $bad -eq 0 ]
