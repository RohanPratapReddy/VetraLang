#!/bin/sh
# usage: run.sh [compiler]   self test of the math engine kernels. With a compiler path the
# .vtra self test is built and run (exit status = number of failing cases); without one the
# sources are run through the Python translator, which does not show that they compile.
H=$(cd "$(dirname "$0")" && pwd)
cd "$H" || exit 1
if [ -n "$1" ]; then
    mkdir -p /root/.tmp/mathtest
    "$1" selftest.vtra -o /root/.tmp/mathtest/selftest.x || exit 1
    /root/.tmp/mathtest/selftest.x; r=$?
    echo "self test rc=$r"
    rm -f /root/.tmp/mathtest/selftest.x
    exit $r
fi
rc=0
python3 -B run_python.py || rc=1
python3 -B check_kernels.py || rc=1
python3 -B check_engines.py || rc=1
exit $rc
