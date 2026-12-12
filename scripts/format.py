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

"""Check or apply clang-format with the pinned clang-format release.

Downloads the clang-format pinned in scripts/deps.lock.json ("dev_tools") into
.tools/ (verified by sha256) and runs it with the repository's .clang-format
files. Files matched by a .clang-format-ignore (ThirdParty/, generated code)
are skipped by clang-format itself.

  scripts/format.py --check                 # every tracked C/Objective-C file
  scripts/format.py --check --changed main  # files changed since merge-base with main
  scripts/format.py PATH...                 # reformat these files in place

Python 3.9 standard library only.
"""

import argparse
import hashlib
import json
import os
import shutil
import stat
import subprocess
import sys
import urllib.request
import zipfile

SCRIPTS = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(SCRIPTS)
TOOLS = os.environ.get("ORIGAMI_TOOLS_DIR", os.path.join(REPO, ".tools"))
SUFFIXES = (".h", ".hpp", ".m", ".mm", ".c", ".cc", ".cpp")


def log(msg):
    print("[format] " + msg, flush=True)


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def clang_format():
    with open(os.path.join(SCRIPTS, "deps.lock.json")) as f:
        e = json.load(f)["dev_tools"]["clang-format"]
    dest = os.path.join(TOOLS, "clang-format-%s" % e["version"])
    binary = os.path.join(dest, "clang-format")
    if os.path.exists(binary):
        return binary
    os.makedirs(dest, exist_ok=True)
    archive = os.path.join(dest, os.path.basename(e["url"]))
    log("downloading " + e["url"])
    req = urllib.request.Request(e["url"], headers={"User-Agent": "origami-oss-build"})
    with urllib.request.urlopen(req) as r, open(archive, "wb") as f:
        shutil.copyfileobj(r, f, 1 << 20)
    got = sha256(archive)
    if got != e["sha256"]:
        os.remove(archive)
        sys.exit(
            "sha256 mismatch for %s: expected %s got %s" % (e["url"], e["sha256"], got)
        )
    with zipfile.ZipFile(archive) as z, open(binary, "wb") as out:
        member = e.get("member") or next(
            n for n in z.namelist() if n.endswith("bin/clang-format")
        )
        out.write(z.read(member))
    os.chmod(
        binary, os.stat(binary).st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH
    )
    os.remove(archive)
    return binary


def git_files(args):
    out = subprocess.run(
        ["git"] + args,
        cwd=REPO,
        check=True,
        stdout=subprocess.PIPE,
        universal_newlines=True,
    ).stdout
    return [
        p
        for p in out.splitlines()
        if p.endswith(SUFFIXES) and os.path.exists(os.path.join(REPO, p))
    ]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument(
        "--check", action="store_true", help="report unformatted files, change nothing"
    )
    ap.add_argument(
        "--changed",
        metavar="REF",
        help="only files changed since the merge-base with REF",
    )
    ap.add_argument("paths", nargs="*")
    a = ap.parse_args()
    if a.paths:
        files = [os.path.relpath(os.path.abspath(p), REPO) for p in a.paths]
    elif a.changed:
        base = subprocess.run(
            ["git", "merge-base", a.changed, "HEAD"],
            cwd=REPO,
            check=True,
            stdout=subprocess.PIPE,
            universal_newlines=True,
        ).stdout.strip()
        files = git_files(["diff", "--name-only", "--diff-filter=ACMR", base])
    else:
        files = git_files(["ls-files"])
    if not files:
        log("no files to check")
        return 0
    tool = clang_format()
    mode = ["--dry-run", "-Werror"] if a.check else ["-i"]
    failed = False
    for i in range(0, len(files), 200):
        rc = subprocess.run(
            [tool, "--style=file"] + mode + files[i : i + 200], cwd=REPO
        ).returncode
        failed = failed or rc != 0
    if failed:
        log("formatting issues in the files above (of %d checked)" % len(files))
    else:
        log("%d files OK" % len(files))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
