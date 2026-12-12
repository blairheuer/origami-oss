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

"""Pick an iPhone simulator for the Origami Viewer.

  simulator.py udid     print the UDID of a booted iPhone simulator, else of an available
                        one on the newest iOS runtime (creating one if there is none)
  simulator.py boot     the same, and boot it (waits until it finished booting)

Needs an iOS Simulator runtime (Xcode > Settings > Components).
Python 3.9 standard library only.
"""

import json
import subprocess
import sys


def simctl(*args):
    return subprocess.run(
        ["xcrun", "simctl", *args],
        check=True,
        stdout=subprocess.PIPE,
        universal_newlines=True,
    ).stdout


def runtime_version(identifier):
    # com.apple.CoreSimulator.SimRuntime.iOS-27-1 -> (27, 1)
    tail = identifier.rsplit("iOS-", 1)[-1]
    return tuple(int(p) for p in tail.split("-") if p.isdigit())


def pick():
    devices = json.loads(simctl("list", "devices", "available", "-j"))["devices"]
    ios = {
        rt: [
            d
            for d in ds
            if d.get("isAvailable", True) and d["name"].startswith("iPhone")
        ]
        for rt, ds in devices.items()
        if ".SimRuntime.iOS-" in rt
    }
    for ds in ios.values():
        for d in ds:
            if d["state"] == "Booted":
                return d["udid"]
    for rt in sorted(ios, key=runtime_version, reverse=True):
        if ios[rt]:
            return ios[rt][0]["udid"]
    runtimes = [
        r
        for r in json.loads(simctl("list", "runtimes", "-j"))["runtimes"]
        if r.get("platform") == "iOS" and r.get("isAvailable")
    ]
    if not runtimes:
        sys.exit(
            "No iOS Simulator runtime is installed (Xcode > Settings > Components)."
        )
    runtime = max(runtimes, key=lambda r: runtime_version(r["identifier"]))
    phones = [
        t
        for t in runtime.get("supportedDeviceTypes", [])
        if t["name"].startswith("iPhone")
    ]
    if not phones:
        sys.exit("The iOS runtime %s supports no iPhone." % runtime["name"])
    return simctl(
        "create", "Origami Viewer", phones[-1]["identifier"], runtime["identifier"]
    ).strip()


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else "udid"
    udid = pick()
    if cmd == "boot":
        subprocess.run(["xcrun", "simctl", "boot", udid], check=False)
        simctl("bootstatus", udid, "-b")
    elif cmd != "udid":
        sys.exit(__doc__)
    print(udid)


if __name__ == "__main__":
    main()
