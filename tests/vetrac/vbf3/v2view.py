"""The sections of version 2 of a container, whichever major the file has: the tests that look into the sections of what compl writes use this.
The compilers write the container of major 3; the view turns its tables back into the sections the checks were written against."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import flow  # noqa: E402
import transcode as tc  # noqa: E402


def view(data):
    major = int.from_bytes(data[8:10], "little")
    if major == 3:
        return flow.to_v2_full(data)
    return tc.v2_sections(data)


def sections_of(data):
    return view(data)["sections"]


def rebuild(data, kind, payload, required_or=0):
    """The container of major 3 with one section replaced and the hashes made again"""
    v2 = view(data)
    v2["sections"][kind] = payload
    v2["required"] |= required_or
    assert int.from_bytes(data[8:10], "little") == 3, "only the container of major 3 is written"
    return flow.to_v3_full(v2)[0]


def parse_module(data):
    """The module as the checks edit it: flags, required and optional features, and the sections [kind, flags, payload] in the order of their kinds"""
    v2 = view(data)
    return dict(flags=v2["flags"], req=v2["required"], opt=0, secs=[[k, 0, v] for k, v in sorted(v2["sections"].items())])


def build_module(m):
    """The container of major 3 of an edited module, with its hashes"""
    return flow.to_v3_full(dict(flags=m["flags"], required=m["req"], sections={k: p for k, _, p in m["secs"]}))[0]
