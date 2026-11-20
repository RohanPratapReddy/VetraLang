#!/bin/sh
# Adjusts "$HERE/../../.." style climbs to the vetra root in moved trees. Args: none. Run from vetra/.
# table: new-dir old-depth-of-tree-root-below-vetra new-depth
TABLE='tests/platform/vdk/compiler 2 4
tests/platform/vdk/seed 2 4
tests/platform/vvm/interpreter 2 4
tests/platform/vvm/interpreter_engine 3 4
tests/platform/vvm/executor 3 4
tests/platform/vvm/debugger 3 4
tests/platform/vdk/compilation 3 4
tests/platform/vdk/translational 3 4
platform/vdk/seed 2 3
platform/vdk/lib 2 3
platform/vdk/gate 2 3
platform/vdk/tools 2 3
platform/vdk/compiler/spec 2 4
platform/vdk/compiler/parts 3 4
platform/vdk/compiler/unit 3 4
platform/vdk/compilation 2 3
platform/vdk/translational 2 3
platform/vvm/interpreter 2 3
platform/vvm/executor 2 3
platform/vvm/debugger 2 3'
ups() { n=$1; s=..; i=1; while [ $i -lt $n ]; do s=$s/..; i=$((i+1)); done; printf '%s' "$s"; }
echo "$TABLE" | while read -r d op np; do
  [ -d "$d" ] || continue
  find "$d" -type f \( -name '*.sh' -o -name '*.awk' \) | while read -r f; do
    rel=${f#"$d"/}; sub=$(dirname "$rel"); m=0
    [ "$sub" != . ] && m=$(printf '%s' "$sub" | awk -F/ '{print NF}')
    k=$((op+m)); nk=$((np+m))
    sed -E -i "s#(HERE\"?/)\.\.(/\.\.){$((k-1))}(/[^.]|[^/.]|\$)#\1$(ups $nk)\3#g" "$f"
  done
done
