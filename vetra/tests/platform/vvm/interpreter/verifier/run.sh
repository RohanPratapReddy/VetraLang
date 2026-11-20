#!/bin/sh
# tests/platform/vvm/interpreter/verifier/run.sh : layer "verifier" = accept corpus (every case must verify "ok"), reject corpus (every case must be rejected with
# exactly the payload line in <case>.expect and exit status 65), and a coverage table: every one of the 13 checks needs at least one accepting case (a
# "# checks:" line in the case header) and at least one rejecting case (the check name that starts its payload).
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
t_init verifier
D=$T_DIR
CHECKS="header profile opcode regbounds branch consts typestate refmap ownmove stack exc native osr"
: > "$D/accept_checks"
: > "$D/reject_checks"
n_acc=0
n_rej=0
for src in "$HERE"/accept/${VERIFIER_ONLY:-*}.vasm; do
    [ -f "$src" ] || continue
    name=$(basename "$src" .vasm)
    n_acc=$((n_acc + 1))
    if ! t_asm "$src" "$D/a_$name.vmar"; then t_fail "accept.$name.assemble" "$(head -c 200 "$D/aerr" | tr '\n' '|')"; continue; fi
    opts=
    [ -f "$HERE/accept/$name.opts" ] && opts=$(cat "$HERE/accept/$name.opts")
    # shellcheck disable=SC2086
    t_exec "$VMTOOL" verify $opts "$D/a_$name.vmar"
    if [ "$T_RC" = 0 ] && [ "$(cat "$D/out")" = ok ]; then t_pass "accept.$name"; else t_fail "accept.$name" "rejected: $(head -c 200 "$D/out" | tr '\n' '|')"; fi
    sed -n 's/^# checks:[ ]*//p' "$src" | tr ' ' '\n' >> "$D/accept_checks"
done
for src in "$HERE"/reject/${VERIFIER_ONLY:-*}.vasm; do
    [ -f "$src" ] || continue
    name=$(basename "$src" .vasm)
    n_rej=$((n_rej + 1))
    if ! t_asm "$src" "$D/r_$name.vmar"; then t_fail "reject.$name.assemble" "$(head -c 200 "$D/aerr" | tr '\n' '|')"; continue; fi
    if [ -f "$HERE/reject/$name.patch" ] && ! t_patch "$D/r_$name.vmar" "$HERE/reject/$name.patch"; then t_fail "reject.$name.patch" "bad patch file"; continue; fi
    opts=
    [ -f "$HERE/reject/$name.opts" ] && opts=$(cat "$HERE/reject/$name.opts")
    # shellcheck disable=SC2086
    t_exec "$VMTOOL" verify $opts "$D/r_$name.vmar"
    want=$(cat "$HERE/reject/$name.expect")
    got=$(cat "$D/out")
    if [ "$T_RC" != 65 ]; then t_fail "reject.$name" "exit status $T_RC, want 65 (stdout: $got)"; continue; fi
    if [ "$got" != "$want" ]; then t_fail "reject.$name" "payload '$got', want '$want'"; continue; fi
    t_pass "reject.$name"
    echo "$want" | sed 's/:.*//' >> "$D/reject_checks"
done
# generated limit cases: a function with many basic blocks (fused branches to the next instruction) and one that exceeds the state budget
gen_jumps() {   # gen_jumps <count> <nregs> <flags>
    awk -v k="$1" -v nregs="$2" -v flags="$3" 'BEGIN { print ".module \"m\" isa 1 profile P0"; printf ".fn 0 \"main\" nregs %d argc 0 nret 1 %s\n        LOAD_IMM v0, 0\n", nregs, flags; for (i = 0; i < k; i++) printf "        CMP_EQ_I64_JMP v0, v0 -> %d\n", 3 + 2 * i; print "        RET v0\n.end" }'
}
for spec in "limit_blocks 8300 8 - typestate: fn=main pc=16385 the function has more basic blocks than the verifier limit of 8192" "limit_budget 200 65535 flags_wide typestate: fn=main pc=0 the function exceeds the verifier state budget of 8388608 block-register cells"; do
    set -- $spec
    name=$1; cnt=$2; nr=$3; fl=$4; shift 4
    [ "$fl" = flags_wide ] && fl="flags wide" || fl=""
    gen_jumps "$cnt" "$nr" "$fl" > "$D/$name.vasm"
    n_rej=$((n_rej + 1))
    if ! t_asm "$D/$name.vasm" "$D/$name.vmar"; then t_fail "reject.$name.assemble" "$(head -c 200 "$D/aerr" | tr "\n" "|")"; continue; fi
    t_exec "$VMTOOL" verify "$D/$name.vmar"
    if [ "$T_RC" = 65 ] && [ "$(cat "$D/out")" = "$*" ]; then t_pass "reject.$name"; echo "$*" | sed "s/:.*//" >> "$D/reject_checks"; else t_fail "reject.$name" "got '$(head -c 200 "$D/out")' (status $T_RC)"; fi
done
for c in $CHECKS; do
    a=$(grep -c "^$c\$" "$D/accept_checks")
    r=$(grep -c "^$c\$" "$D/reject_checks")
    [ -n "${T_VERBOSE:-}" ] && echo "coverage $c: $a accepting, $r rejecting"
    if [ "$a" -ge 1 ]; then t_pass "coverage.$c.accept"; else t_fail "coverage.$c.accept" "no accepting case tagged '# checks: $c'"; fi
    if [ "$r" -ge 1 ]; then t_pass "coverage.$c.reject"; else t_fail "coverage.$c.reject" "no rejecting case for $c"; fi
done
[ -n "${T_VERBOSE:-}" ] && echo "verifier corpus: $n_acc accepting, $n_rej rejecting"
t_summary
