#!/bin/sh
# check_rules.sh : rules_data.vtra equals the generation from rules.table, and every row has eight fields.
HERE=$(cd "$(dirname "$0")" && pwd)
awk -F'\t' '/^#/ { next } NF != 8 { print "check_rules: row " NR " has " NF " fields"; bad = 1 } END { exit bad }' "$HERE/rules.table" || exit 1
sh "$HERE/gen_rules.sh" -c
