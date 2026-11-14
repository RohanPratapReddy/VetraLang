#!/bin/sh
# selftest.sh : proves that run.sh passes for a faithful candidate and fails for deliberately wrong ones.
# Wrappers around the reference compiler: flip one output byte; change a diagnostic tag; change a diagnostic line; change a message;
# turn a rejection into an exit status 0. Also checks that a waiver turns the message mutation into a pass.
# Usage: sh selftest.sh      (uses QUICK=1; exit 0 only if every expectation holds)
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../primitive" && pwd)
: "${PRIMITIVE_DEBUG:=unused}" "${PRIMITIVE_SELFTEST:=unused}"
export PRIMITIVE_DEBUG PRIMITIVE_SELFTEST
. "$PRIM/lib.sh"
t_init differential-selftest
REAL=$PRIMITIVE
W=$T_DIR/wrap
mkdir -p "$W"

mk() { # name, body
    { printf '#!/bin/sh\nPATH=/usr/bin:/bin\nREAL=%s\n' "$REAL"; cat; } > "$W/$1"
    chmod +x "$W/$1"
}
mk flip_byte <<'W1'
"$REAL" "$@"; rc=$?
if [ $rc -eq 0 ] && [ -f "$3" ]; then
    b=$(od -An -tu1 -j 200 -N 1 "$3" | tr -d ' ')
    n=$(( (b + 1) % 256 ))
    printf "$(printf '\\%03o' $n)" | dd of="$3" bs=1 seek=200 conv=notrunc 2>/dev/null
fi
exit $rc
W1
mk wrong_tag <<'W2'
e=$(mktemp); "$REAL" "$@" 2> "$e"; rc=$?; sed 's/ERR_BOOT_001/ERR_BOOT_004/' "$e" >&2; rm -f "$e"; exit $rc
W2
mk wrong_line <<'W3'
e=$(mktemp); "$REAL" "$@" 2> "$e"; rc=$?; sed 's/:[0-9][0-9]*)$/:999)/' "$e" >&2; rm -f "$e"; exit $rc
W3
mk wrong_message <<'W4'
e=$(mktemp); "$REAL" "$@" 2> "$e"; rc=$?; sed 's/^\(\[ERR_BOOT_[0-9]*\]\) /\1 changed: /' "$e" >&2; rm -f "$e"; exit $rc
W4
mk silent_accept <<'W5'
"$REAL" "$@" 2>/dev/null; rc=$?; [ $rc -eq 1 ] && exit 0; exit $rc
W5

SELF=$HERE/run.sh
# expect_pass NAME ENV...  /  expect_fail NAME PATTERN ENV...
expect_pass() {
    n=$1; shift
    if env QUICK=1 PRIMITIVE="$PRIMITIVE" "$@" sh "$SELF" > "$T_DIR/o" 2>&1; then t_pass "$n"; else t_fail "$n" "run.sh failed: $(head -n 3 "$T_DIR/o" | tr '\n' '|')"; fi
}
expect_fail() {
    n=$1; pat=$2; shift 2
    if env QUICK=1 PRIMITIVE="$PRIMITIVE" "$@" sh "$SELF" > "$T_DIR/o" 2>&1; then t_fail "$n" "run.sh passed a wrong candidate"
    elif grep -q -- "$pat" "$T_DIR/o"; then t_pass "$n"
    else t_fail "$n" "run.sh failed but not for the expected reason: $(head -n 3 "$T_DIR/o" | tr '\n' '|')"; fi
}
expect_pass reference_is_candidate
expect_pass candidate_is_wrapper_without_change CANDIDATE="$REAL"
expect_fail flipped_output_byte 'output executables differ' CANDIDATE="$W/flip_byte"
expect_fail wrong_tag 'tag candidate ERR_BOOT_004' CANDIDATE="$W/wrong_tag"
expect_fail wrong_line 'location candidate' CANDIDATE="$W/wrong_line"
expect_fail wrong_message "message candidate 'changed: " CANDIDATE="$W/wrong_message"
expect_fail silent_accept 'exit status candidate 0, reference 1' CANDIDATE="$W/silent_accept"
# waivers for the message of every tag turn the message mutation into a pass; a tag mutation stays a failure
printf 'tag ERR_BOOT_001 message W2 selftest waiver\ntag ERR_BOOT_002 message W2 selftest waiver\ntag ERR_BOOT_004 message W2 selftest waiver\n' > "$W/waive_message.list"
expect_pass waiver_accepts_message_change CANDIDATE="$W/wrong_message" WAIVERS="$W/waive_message.list"
expect_fail waiver_does_not_hide_tag_change 'tag candidate' CANDIDATE="$W/wrong_tag" WAIVERS="$W/waive_message.list"
# the fuzz differential must fail for the same wrong candidates and pass for the faithful one
FSELF=$HERE/fuzz.sh
fuzz_pass() {
    n=$1; shift
    if env FUZZ_ITER=36 PRIMITIVE="$PRIMITIVE" "$@" sh "$FSELF" > "$T_DIR/o" 2>&1; then t_pass "$n"; else t_fail "$n" "fuzz.sh failed: $(head -n 3 "$T_DIR/o" | tr '\n' '|')"; fi
}
fuzz_fail() {
    n=$1; pat=$2; shift 2
    if env FUZZ_ITER=36 PRIMITIVE="$PRIMITIVE" "$@" sh "$FSELF" > "$T_DIR/o" 2>&1; then t_fail "$n" "fuzz.sh passed a wrong candidate"
    elif grep -q -- "$pat" "$T_DIR/o"; then t_pass "$n"
    else t_fail "$n" "fuzz.sh failed but not for the expected reason: $(head -n 3 "$T_DIR/o" | tr '\n' '|')"; fi
}
fuzz_pass fuzz_reference_is_candidate
fuzz_fail fuzz_flipped_output_byte 'output executables differ' CANDIDATE="$W/flip_byte"
fuzz_fail fuzz_wrong_tag 'diagnostic differs' CANDIDATE="$W/wrong_tag"
fuzz_fail fuzz_silent_accept 'exit status candidate 0, reference 1' CANDIDATE="$W/silent_accept"
t_summary
