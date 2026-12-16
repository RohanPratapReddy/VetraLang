#!/usr/bin/env python3
"""Print {unit: {name: [type, value]}} for Python constants, read from the installed modules.

usage: python3 -I tools/port_consts/pyconst.py < want.json      (importing runs the modules' own code)
"""
import contextlib
import enum
import getpass
import importlib
import io
import json
import os
import platform
import sys

SKIP = ("antigravity", "this", "idlelib", "tkinter", "turtle", "turtledemo", "__main__", "test", "site", "sysconfig")
# values that describe this machine or this process are not constants of the library
LOCAL = [x for x in (os.path.expanduser("~"), platform.node(), os.getcwd(), sys.prefix, "/usr/", "/home/") if len(x) > 3]
VOLATILE = {"sys": {"argv", "path", "prefix", "exec_prefix", "base_prefix", "executable", "flags"},
            "os": {"environ"}}
USER = getpass.getuser()


def resolve(unit):
    parts = unit.split(".")
    for n in range(len(parts), 0, -1):
        try:
            found = importlib.import_module(".".join(parts[:n]))
        except BaseException:
            continue
        for p in parts[n:]:
            found = getattr(found, p)
        return found
    raise ImportError(unit)


def entry(value):
    if isinstance(value, enum.Enum):
        value = value.value
    if isinstance(value, bool):
        return ["bool", value]
    if isinstance(value, int):
        return ["int", str(int(value))]
    if isinstance(value, float):
        return ["float", float(value)]
    if isinstance(value, str) and value != USER and not any(x in value for x in LOCAL):
        return ["str", str(value)]
    return None


want = json.load(sys.stdin)
out = {}
for unit, names in sorted(want.items()):
    if unit.split(".")[0] in SKIP:
        continue
    with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
        try:
            holder = resolve(unit)
        except BaseException:
            continue
        for name in names:
            if name.startswith("__") or name in VOLATILE.get(unit, ()):
                continue
            try:
                value = holder
                for p in name.split("."):
                    value = getattr(value, p)
                found = entry(value)
            except BaseException:
                continue
            if found:
                out.setdefault(unit, {})[name] = found
json.dump(out, sys.__stdout__)
sys.__stdout__.flush()
os._exit(0)
