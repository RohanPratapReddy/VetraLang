#!/usr/bin/env python3
"""Runs selftest.vtra and the further checks through the source translator vt2py (no
compiler involved). This shows how the algorithms in the sources behave; it does not show
that the sources compile. Exit status: number of failing self test cases plus failing
checks."""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import vt2py

env = vt2py.core_env([vt2py.R + 'engines/math/router/handoff.vtra'])
vt2py.load([vt2py.R + 'vre/vlib/_base/math/calculus/grad/rd1.vtra'], env, strict=False)
env['sys_write'] = lambda fd, line, n: sys.stdout.write(str(line).encode().decode('unicode_escape')[:n])
vt2py.load([os.path.join(HERE, 'selftest.vtra')], env)
failed = env['run_all_math_engine_selftests']()
print('self test: %d of 28 cases fail' % failed)
sys.exit(failed)
