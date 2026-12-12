#!/usr/bin/env python3
# Copyright (c) Meta Platforms, Inc. and affiliates.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

"""Summarize an xcodebuild log into a compile-error inventory grouped by root cause.

Usage: error_inventory.py <xcodebuild.log> [--json out.json] [--top N]

Groups:
  missing-header <top-level dir>     fatal 'X/Y.h' file not found, keyed by the include's first component
  missing-module <name>              Swift/clang 'no such module' / unable to resolve module
  undeclared <identifier>            unknown type / undeclared identifier / no interface / no member
  link <symbol family>               undefined symbols at link time
  other: <normalized message>
Unique errors are keyed by (file, line, message); targets come from xcodebuild's
"(in target 'X' ...)" suffix.
"""

import argparse
import collections
import json
import re

ERR = re.compile(
    r"^(?P<file>/[^:]+):(?P<line>\d+):(?P<col>\d+): (?:fatal )?error: (?P<msg>.*?)(?: \(in target '(?P<target>[^']+)'.*\))?$"
)
TGT = re.compile(r"\(in target '([^']+)'")


def classify(msg):
    m = re.search(r"'([^']+)' file not found", msg)
    if m:
        inc = m.group(1)
        return "missing-header " + (inc.split("/")[0] + "/" if "/" in inc else inc)
    m = re.search(
        r"(?:no such module|Unable to resolve module dependency:|could not build module) '([^']+)'",
        msg,
    )
    if m:
        return "missing-module " + m.group(1)
    for rx in (
        r"unknown type name '([^']+)'",
        r"use of undeclared identifier '([^']+)'",
        r"cannot find interface declaration for '([^']+)'",
        r"no type or protocol named '([^']+)'",
        r"cannot find protocol declaration for '([^']+)'",
        r"cannot find '([^']+)' in scope",
        r"no member named '([^']+)'",
        r"use of undeclared type '([^']+)'",
        r"expected a class name after '@interface'",
    ):
        m = re.search(rx, msg)
        if m:
            return "undeclared " + (m.group(1) if m.groups() else msg)
    norm = re.sub(r"'[^']*'", "'…'", msg)
    norm = re.sub(r"\d+", "N", norm)
    return "other: " + norm[:120]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("log")
    ap.add_argument("--json")
    ap.add_argument("--top", type=int, default=40)
    a = ap.parse_args()
    seen = set()
    groups = collections.defaultdict(
        lambda: {
            "count": 0,
            "files": set(),
            "targets": collections.Counter(),
            "example": "",
        }
    )
    targets_failed = collections.Counter()
    undefined = collections.Counter()
    lines = open(a.log, errors="replace").read().splitlines()
    cur_target = "?"
    for i, l in enumerate(lines):
        mt = TGT.search(l)
        if mt and not l.startswith("/"):
            cur_target = mt.group(1)
        m = ERR.match(l)
        if m:
            key = (m.group("file"), m.group("line"), m.group("msg"))
            if key in seen:
                continue
            seen.add(key)
            g = groups[classify(m.group("msg"))]
            g["count"] += 1
            g["files"].add(m.group("file"))
            t = m.group("target") or cur_target
            g["targets"][t] += 1
            targets_failed[t] += 1
            if not g["example"]:
                g["example"] = "%s:%s: %s" % (
                    m.group("file").split("/")[-1],
                    m.group("line"),
                    m.group("msg")[:160],
                )
            continue
        m = re.match(r'^\s+"(?P<sym>[^"]+)", referenced from:', l)
        if m:
            sym = m.group("sym")
            fam = re.sub(r"^_OBJC_(CLASS|METACLASS)_\$_", "objc class ", sym)
            fam = re.sub(r"^__Z\w*?N?(\d+)", lambda mm: "c++ ", fam)
            undefined[fam] += 1
    for sym, c in undefined.items():
        g = groups["link " + sym]
        g["count"] += c
    rows = sorted(groups.items(), key=lambda kv: -kv[1]["count"])
    total = sum(g["count"] for _, g in rows)
    print(
        "unique errors: %d in %d files; %d groups; failing targets: %d"
        % (
            total,
            len({f for _, g in rows for f in g["files"]}),
            len(rows),
            len(targets_failed),
        )
    )
    for k, g in rows[: a.top]:
        tg = ", ".join("%s(%d)" % kv for kv in g["targets"].most_common(4))
        print(
            "%5d  %-55s files=%-4d %s\n       e.g. %s"
            % (g["count"], k[:55], len(g["files"]), tg, g["example"])
        )
    if a.json:
        json.dump(
            {
                "total": total,
                "groups": [
                    {
                        "group": k,
                        "count": g["count"],
                        "files": sorted(g["files"]),
                        "targets": dict(g["targets"]),
                        "example": g["example"],
                    }
                    for k, g in rows
                ],
                "targets": dict(targets_failed),
            },
            open(a.json, "w"),
            indent=1,
        )


if __name__ == "__main__":
    main()
