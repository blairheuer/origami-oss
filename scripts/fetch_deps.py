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

"""Fetch every pinned third-party input of the Origami Studio OSS build.

Reads scripts/deps.lock.json and populates:
  $ORIGAMI_TOOLS_DIR (default <repo>/.tools)   CMake, Ninja, XcodeGen release binaries
  $ORIGAMI_DEPS_DIR  (default <repo>/.deps)    src/<name> source trees, downloads/

Git sources are fetched shallow (depth 1, blob-less + sparse where the lock asks
for it) at the pinned commit SHA and the checked-out HEAD is verified against
it. Archives and binaries are verified by sha256. Idempotent: a dependency whose
stamp file matches the lock entry is skipped. Optional local patches live in
scripts/patches/<name>/*.patch and are applied once after checkout.

Usage: fetch_deps.py [--only name1,name2] [--force]
Python 3.9 standard library only (macOS /usr/bin/python3).
"""

import argparse
import hashlib
import json
import os
import shutil
import subprocess
import sys
import tarfile
import urllib.request
import zipfile

SCRIPTS = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(SCRIPTS)
LOCK = os.path.join(SCRIPTS, "deps.lock.json")
DEPS = os.environ.get("ORIGAMI_DEPS_DIR", os.path.join(REPO, ".deps"))
TOOLS = os.environ.get("ORIGAMI_TOOLS_DIR", os.path.join(REPO, ".tools"))
DL = os.path.join(DEPS, "downloads")


def log(msg):
    print("[fetch_deps] " + msg, flush=True)


def run(cmd, cwd=None, quiet=False):
    if not quiet:
        log("$ " + " ".join(cmd))
    subprocess.run(cmd, cwd=cwd, check=True)


def out(cmd, cwd=None):
    return subprocess.run(
        cmd, cwd=cwd, check=True, stdout=subprocess.PIPE, universal_newlines=True
    ).stdout.strip()


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def stamp_key(entry):
    return json.dumps(entry, sort_keys=True)


def stamp_ok(dest, entry):
    p = os.path.join(dest, ".origami-stamp")
    return os.path.exists(p) and open(p).read() == stamp_key(entry)


def write_stamp(dest, entry):
    with open(os.path.join(dest, ".origami-stamp"), "w") as f:
        f.write(stamp_key(entry))


def download(url, expected):
    os.makedirs(DL, exist_ok=True)
    path = os.path.join(DL, os.path.basename(url))
    if os.path.exists(path) and sha256(path) == expected:
        return path
    tmp = path + ".part"
    log("downloading " + url)
    req = urllib.request.Request(url, headers={"User-Agent": "origami-oss-build"})
    with urllib.request.urlopen(req) as r, open(tmp, "wb") as f:
        shutil.copyfileobj(r, f, 1 << 20)
    got = sha256(tmp)
    if got != expected:
        os.remove(tmp)
        sys.exit("sha256 mismatch for %s: expected %s got %s" % (url, expected, got))
    os.replace(tmp, path)
    return path


def extract(archive, dest, members=None, strip=None):
    tmp = dest + ".tmp"
    shutil.rmtree(tmp, ignore_errors=True)
    os.makedirs(tmp)
    if archive.endswith(".zip"):
        # zipfile drops exec bits; use ditto which preserves them.
        run(["/usr/bin/ditto", "-x", "-k", archive, tmp], quiet=True)
    else:
        cmd = ["/usr/bin/tar", "-xf", archive, "-C", tmp]
        if strip:
            cmd += ["--strip-components", str(strip.count("/") + 1)]
        cmd += members or []
        run(cmd, quiet=True)
    shutil.rmtree(dest, ignore_errors=True)
    os.replace(tmp, dest)


def git_fetch(name, e, dest):
    commit = e["commit"]
    if os.path.isdir(os.path.join(dest, ".git")):
        try:
            if out(["git", "rev-parse", "HEAD"], cwd=dest) == commit and stamp_ok(
                dest, e
            ):
                log("%s: up to date (%s)" % (name, commit[:12]))
                return False
        except subprocess.CalledProcessError:
            pass
    shutil.rmtree(dest, ignore_errors=True)
    os.makedirs(dest)
    g = ["git", "-c", "advice.detachedHead=false"]
    run(g + ["init", "-q"], cwd=dest)
    run(g + ["remote", "add", "origin", e["git"]], cwd=dest, quiet=True)
    fetch = g + ["fetch", "-q", "--depth", "1", "--no-tags"]
    if e.get("sparse"):
        fetch += ["--filter=blob:none"]
        run(g + ["sparse-checkout", "set", "--cone"] + e["sparse"], cwd=dest)
    run(fetch + ["origin", commit], cwd=dest)
    run(g + ["checkout", "-q", "FETCH_HEAD"], cwd=dest)
    head = out(["git", "rev-parse", "HEAD"], cwd=dest)
    if head != commit:
        sys.exit("%s: HEAD %s != pinned %s" % (name, head, commit))
    apply_patches(name, dest)
    write_stamp(dest, e)
    return True


def apply_patches(name, dest):
    pdir = os.path.join(SCRIPTS, "patches", name)
    if not os.path.isdir(pdir):
        return
    for p in sorted(os.listdir(pdir)):
        if p.endswith(".patch"):
            run(
                ["git", "apply", "--whitespace=nowarn", os.path.join(pdir, p)], cwd=dest
            )


def fetch_archive(name, e, dest):
    if stamp_ok(dest, e):
        log("%s: up to date" % name)
        return False
    a = download(e["url"], e["sha256"])
    log("extracting %s" % name)
    extract(a, dest, e.get("extract"), e.get("strip"))
    apply_patches(name, dest)
    write_stamp(dest, e)
    return True


def fetch_tool(name, e):
    dest = os.path.join(TOOLS, "%s-%s" % (name, e["version"]))
    if not stamp_ok(dest, e):
        a = download(e["url"], e["sha256"])
        extract(a, dest)
        write_stamp(dest, e)
    os.makedirs(os.path.join(TOOLS, "bin"), exist_ok=True)
    link = os.path.join(TOOLS, "bin", name)
    target = os.path.join(dest, e["bin"])
    if not os.path.exists(target):
        sys.exit("%s: expected binary %s missing" % (name, target))
    if os.path.islink(link) or os.path.exists(link):
        os.remove(link)
    os.symlink(target, link)
    log("%s %s -> %s" % (name, e["version"], link))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    ap.add_argument("--force", action="store_true")
    args = ap.parse_args()
    lock = json.load(open(LOCK))
    only = set(filter(None, args.only.split(",")))
    for name, e in lock["tools"].items():
        if not only or name in only:
            fetch_tool(name, e)
    for name, e in lock["sources"].items():
        if only and name not in only:
            continue
        dest = os.path.join(DEPS, "src", name)
        if args.force:
            shutil.rmtree(dest, ignore_errors=True)
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        if "git" in e:
            git_fetch(name, e, dest)
        else:
            fetch_archive(name, e, dest)
    log("done: sources in %s, tools in %s" % (os.path.join(DEPS, "src"), TOOLS))


if __name__ == "__main__":
    main()
