#!/bin/sh
# run.sh : tests of the directory-package (pk.vtra) rules of the layout tools: bootstrap/tools/pk_rules.awk through lint_names.sh and check_layout.sh.
# Usage: sh run.sh      Exit 0 only when every case passed.
HERE=$(cd "$(dirname "$0")" && pwd)
sh "$HERE/pk_rules_test.sh"
