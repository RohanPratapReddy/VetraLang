# A progress bar for the test scripts (sourced). progress_start <label> <total>, then progress_step <what has just been run>.
# The bar is written to the file $PROGRESS_FILE (default $TMPDIR/test_progress): watch it from another terminal with
#   watch -n1 cat /root/.tmp/test_progress
PROGRESS_FILE=${PROGRESS_FILE:-${PROGRESS_HOME:-${TMPDIR:-/root/.tmp}}/test_progress}
PROGRESS_HOME=$(dirname "$PROGRESS_FILE")
export PROGRESS_FILE PROGRESS_HOME
progress_start() {
  progress_label=$1; progress_total=$2; progress_done=0; progress_began=$(date +%s)
  progress_draw "starting"
}
progress_draw() {
  [ "$progress_total" -gt 0 ] || progress_total=1
  [ "$progress_done" -le "$progress_total" ] || progress_total=$progress_done
  _filled=$((progress_done * 40 / progress_total)); _bar=""; _i=0
  while [ $_i -lt 40 ]; do if [ $_i -lt $_filled ]; then _bar="$_bar#"; else _bar="$_bar."; fi; _i=$((_i + 1)); done
  printf '%s [%s] %3d%% %d/%d  %ds  %s\n' "$progress_label" "$_bar" $((progress_done * 100 / progress_total)) \
    "$progress_done" "$progress_total" $(($(date +%s) - progress_began)) "$1" > "$PROGRESS_FILE"
}
progress_step() { progress_done=$((progress_done + 1)); progress_draw "${1:-}"; }
