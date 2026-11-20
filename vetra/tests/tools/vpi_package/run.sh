#!/bin/sh
# run.sh : tests of the directory-package (vpi.vtra) rules of the layout tools: platform/vdk/tools/vpi_rules.awk through lint_names.sh and check_layout.sh.
# Usage: sh run.sh      Exit 0 only when every case passed.
HERE=$(cd "$(dirname "$0")" && pwd)
sh "$HERE/vpi_rules_test.sh"
