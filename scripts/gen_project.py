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

"""Generate the Origami Studio Xcode project (via XcodeGen) from scripts/targets.json,
or, with --platform ios, the Origami Viewer project (scripts/targets.json plus
scripts/viewer_targets.json: the Viewer's own targets and the iOS settings of
the shared libraries).

Outputs (all under --out, default: the repo root):
  Generated/hmap/public.hmap                clang header map of every library's public headers
                                            (ObjC libs: <Prefix/Basename.h>, flattened like Buck's
                                            header_path_prefix; C++ libs: exact keys such as
                                            <diamond/foundation/value.h>)
  Generated/hmap/private/<Target>.hmap      per-target map of all its headers by basename, for
                                            `#import "Foo.h"` from any subdirectory
  (Swift-generated headers are installed by Xcode into $(BUILT_PRODUCTS_DIR)/include/<Module>/
   and imported as <Module/Module-Swift.h>.)
  Generated/modules/<Module>.modulemap      clang module maps for `modular` ObjC libraries
                                            (imported by the Swift targets)
  Generated/stubs/                          placeholder sources (header-only libraries,
                                            Swift runtime linkage)
  Generated/xcconfig/{Common,Debug,Release}.xcconfig
  project.yml                               XcodeGen spec (JSON syntax, a YAML subset)
  <name>.xcodeproj                          when XcodeGen is available (--no-xcodegen skips)

Libraries or files listed in targets.json but missing from the source tree are
skipped with a warning, and dependency edges to skipped libraries are dropped,
so the same spec keeps working when files are removed from the tree.

Usage: gen_project.py --root <source root> [--out DIR] [--deps .deps/install/deps.json]
                      [--targets A,B,...  (only these + their deps)] [--name Origami]
                      [--platform macos|ios]
Python 3.9 standard library only.
"""

import argparse
import collections
import fnmatch
import glob
import json
import os
import plistlib
import shutil
import subprocess
import sys

SCRIPTS = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(SCRIPTS)
HEADER_EXT = (".h", ".hpp", ".hh", ".inc", ".def")
SOURCE_EXT = (".m", ".mm", ".c", ".cc", ".cpp", ".cxx", ".swift", ".S", ".s")
IOS_SDKS = ("iphonesimulator", "iphoneos")
# Frameworks that exist only on macOS; on iOS they become UIKit.
MACOS_ONLY_FRAMEWORKS = (
    "AppKit",
    "Cocoa",
    "ExceptionHandling",
    "Carbon",
    "IOKit",
    "Quartz",
    "ServiceManagement",
    "ApplicationServices",
)
PRODUCT_TYPES = {
    "library": "library.static",
    "application": "application",
    "xpc-service": "xpc-service",
    "app-extension": "app-extension",
    "tool": "tool",
    "test": "bundle.unit-test",
}

warnings = collections.Counter()
warn_examples = collections.defaultdict(list)


def warn(kind, detail):
    warnings[kind] += 1
    if len(warn_examples[kind]) < 8:
        warn_examples[kind].append(detail)


class Gen:
    def __init__(self, a):
        self.root = os.path.abspath(a.root)
        self.out = os.path.abspath(a.out or self.root)
        self.gen = os.path.join(self.out, "Generated")  # codegen.py output: $(GEN)
        self.ios = a.platform == "ios"
        # Header maps, module maps and xcconfigs; the Viewer project keeps its own next to Studio's.
        self.work = os.path.join(self.gen, "viewer") if self.ios else self.gen
        self.name = a.name
        spec_path = a.spec or os.path.join(SCRIPTS, "targets.json")
        self.spec = json.load(open(spec_path))
        self.bundle_id_prefix = os.environ.get(
            "ORIGAMI_BUNDLE_ID_PREFIX"
        ) or self.spec.get("bundle_id_prefix", "com.origami.oss")
        vpath = a.viewer_spec or os.path.join(SCRIPTS, "viewer_targets.json")
        self.viewer = json.load(open(vpath)) if os.path.exists(vpath) else {}
        deps_root = os.environ.get("ORIGAMI_DEPS_DIR", os.path.join(REPO, ".deps"))
        self.deps_by_sdk = {}
        if self.ios:
            self.merge_viewer_spec()
            for sdk in IOS_SDKS:
                p = os.path.join(deps_root, "install-" + sdk, "deps.json")
                if os.path.exists(p):
                    self.deps_by_sdk[sdk] = json.load(open(p))
            self.deps = next(iter(self.deps_by_sdk.values()), None)
            missing = "install-<sdk>/deps.json for " + "/".join(IOS_SDKS)
        else:
            deps_path = a.deps or os.path.join(deps_root, "install", "deps.json")
            self.deps = (
                json.load(open(deps_path)) if os.path.exists(deps_path) else None
            )
            missing = deps_path
        if not self.deps:
            print(
                "[gen_project] warning: %s missing; run scripts/build_deps.sh" % missing
            )
        self.only = [t for t in (a.targets or "").split(",") if t]
        if self.ios and not self.only:
            self.only = list(self.viewer.get("roots", []))
        self.adopt = not a.no_adopt
        self.strict_checks = a.strict_checks

    def merge_viewer_spec(self):
        """iOS: add the Viewer's targets and apply the iOS settings of shared targets."""
        v = self.viewer
        for k in (
            "deployment_target",
            "global_defines",
            "debug_defines",
            "swift_defines",
        ):
            if k in v:
                self.spec[k] = v[k]
        targets = self.spec["targets"]
        for name, t in v.get("targets", {}).items():
            targets[name] = t
        for name, o in v.get("ios_overrides", {}).items():
            t = targets.get(name)
            if t is None:
                continue
            t.setdefault("srcs", []).extend(o.get("srcs", []))
            t.setdefault("public_headers", {}).update(o.get("public_headers", {}))
            for k in ("frameworks", "deps", "cflags", "linker_flags", "external"):
                t[k] = [x for x in t.get(k, []) if x not in o.get(k + "_remove", [])]
                t[k] += [x for x in o.get(k, []) if x not in t[k]]
            t["_exclude"] = o.get("exclude", [])
            if "resources" in o:
                t["resources"] = o["resources"]
        for t in targets.values():
            fws = t.get("frameworks", [])
            if any(f in MACOS_ONLY_FRAMEWORKS for f in fws):
                fws = [f for f in fws if f not in MACOS_ONLY_FRAMEWORKS]
                if "UIKit" not in fws:
                    fws.append("UIKit")
                t["frameworks"] = fws

    def platform_excluded(self, name, ap):
        """Files a platform does not build: viewer_targets.json `ios_only_files`
        (skipped on macOS), `macos_only_files` and per-target iOS excludes."""
        relp = os.path.relpath(ap, self.root)
        if self.ios:
            pats = self.viewer.get("macos_only_files", []) + self.spec["targets"][
                name
            ].get("_exclude", [])
        else:
            pats = self.viewer.get("ios_only_files", [])
        return any(fnmatch.fnmatch(relp, p) for p in pats)

    # ------------------------------------------------------------ paths
    def src(self, p):
        """spec path -> absolute path, or None if missing."""
        if p.startswith("$(GEN)/"):
            ap = os.path.join(self.gen, p[len("$(GEN)/") :])
        else:
            ap = os.path.join(self.root, p)
        return ap if os.path.exists(ap) else None

    def rel(self, ap):
        """absolute path -> path relative to the project dir (for project.yml)."""
        return os.path.relpath(ap, self.out)

    # ------------------------------------------------------------ resolve targets
    def expand_glob(self, name, t):
        g = t["glob"]
        root = os.path.join(self.root, g["root"])
        if not os.path.isdir(root):
            return None

        def match(patterns):
            out = []
            for pat in patterns:
                for f in glob.glob(os.path.join(root, pat), recursive=True):
                    relf = os.path.relpath(f, root)
                    if any(fnmatch.fnmatch(relf, ex) for ex in g.get("exclude", [])):
                        continue
                    if os.path.isfile(f) and f not in out:
                        out.append(f)
            return sorted(out)

        srcs = match(g.get("srcs", []))
        hdrs = match(g.get("headers", []))
        pub = collections.OrderedDict()
        for h in match(g.get("public_headers", g.get("headers", []))):
            pub.setdefault(t["header_prefix"] + "/" + os.path.basename(h), h)
        return srcs, pub, hdrs

    def resolve(self):
        self.t = collections.OrderedDict()
        for name, t in self.spec["targets"].items():
            r = dict(t)
            if "glob" in t:
                ex = self.expand_glob(name, t)
                if ex is None:
                    warn("missing target (glob root absent)", name)
                    continue
                r["_srcs"], r["_public"], r["_private"] = ex
            else:
                srcs = []
                for s in t.get("srcs", []):
                    ap = self.src(s)
                    if ap:
                        srcs.append(ap)
                    else:
                        warn("missing source file", s)
                pub = collections.OrderedDict()
                for k, s in t.get("public_headers", {}).items():
                    ap = self.src(s)
                    if ap:
                        pub[k] = ap
                    else:
                        warn("missing header file", s)
                priv = [self.src(s) for s in t.get("private_headers", [])]
                r["_srcs"], r["_public"], r["_private"] = (
                    srcs,
                    pub,
                    [p for p in priv if p],
                )
                listed = len(t.get("srcs", [])) + len(t.get("public_headers", {}))
                if listed and not srcs and not pub:
                    warn("missing target (no files left)", name)
                    continue
            r["_srcs"] = [f for f in r["_srcs"] if not self.platform_excluded(name, f)]
            r["_public"] = collections.OrderedDict(
                (k, f)
                for k, f in r["_public"].items()
                if not self.platform_excluded(name, f)
            )
            r["_private"] = [
                f for f in r["_private"] if not self.platform_excluded(name, f)
            ]
            r["_file_flags"] = {
                self.src(k): v
                for k, v in t.get("file_flags", {}).items()
                if self.src(k)
            }
            self.t[name] = r
        if self.adopt:
            self.adopt_new_files()
        # drop edges to missing targets
        for name, r in self.t.items():
            keep = []
            for d in r.get("deps", []):
                if d in self.t:
                    keep.append(d)
                else:
                    warn("dropped dependency on missing target", "%s -> %s" % (name, d))
            r["deps"] = keep
        if self.only:
            want = set()
            stack = list(self.only)
            while stack:
                n = stack.pop()
                if n in want or n not in self.t:
                    continue
                want.add(n)
                stack += self.t[n].get("deps", [])
                for kind in ("xpc_services", "plugins", "executables"):
                    stack += self.t[n].get("embed", {}).get(kind, [])
            self.t = collections.OrderedDict(
                (k, v) for k, v in self.t.items() if k in want
            )

    EXCLUDE_PARTS = (
        "Tests",
        "tests",
        "_tests",
        "android",
        "java",
        "jni",
        "Example",
        "Demo",
    )

    def adopt_new_files(self):
        """Mirror Buck's autoglob: a source/header that sits under a library's directory but
        is not listed anywhere (e.g. a shim added by the OSS export) joins that library.
        The deepest owning directory wins; targets sharing a directory all get the file."""
        listed = set()
        base = {}
        dirs_of = collections.defaultdict(set)
        for name, r in self.t.items():
            for f in r["_srcs"] + list(r["_public"].values()) + r["_private"]:
                dirs_of[name].add(os.path.dirname(f))
            files = [
                os.path.realpath(f)
                for f in r["_srcs"] + list(r["_public"].values()) + r["_private"]
            ]
            listed.update(files)
            if (
                "glob" in self.spec["targets"][name]
                or r["type"] != "library"
                or not r.get("autoglob")
            ):
                continue
            files = [
                f
                for f in r["_srcs"] + list(r["_public"].values()) + r["_private"]
                if not f.startswith(self.gen)
            ]
            if not files:
                continue
            b = os.path.commonpath(files)
            if os.path.isfile(b):
                b = os.path.dirname(b)
            relb = os.path.relpath(b, self.root)
            if relb.count(os.sep) < 2 or relb.startswith(".."):
                continue  # too shallow to own new files safely
            base[name] = b
        by_dir = collections.defaultdict(list)
        for name, b in base.items():
            by_dir[b].append(name)
        adopted = 0
        for b in sorted(by_dir, key=len):
            for d, dirs, files in os.walk(b):
                dirs[:] = [
                    x
                    for x in dirs
                    if not any(p in x for p in self.EXCLUDE_PARTS)
                    and os.path.join(d, x) not in by_dir
                ]
                for f in files:
                    ap = os.path.join(d, f)
                    if (
                        not f.endswith(SOURCE_EXT + HEADER_EXT)
                        or os.path.realpath(ap) in listed
                    ):
                        continue
                    owners = [
                        n
                        for n in by_dir[b]
                        if d in dirs_of[n] and not self.platform_excluded(n, ap)
                    ]
                    for name in owners:
                        r = self.t[name]
                        rel_in = os.path.relpath(ap, b)
                        if f.endswith(HEADER_EXT):
                            if r.get("kind") == "xplat":
                                keys = list(r["_public"].keys())
                                ns = (
                                    os.path.dirname(keys[0]).split("/")[:2]
                                    if keys
                                    else []
                                )
                                key = "/".join(ns + [rel_in]) if ns else rel_in
                                r["_public"].setdefault(key, ap)
                            elif "/Internal/" in ap:
                                r["_private"].append(ap)
                            else:
                                r["_public"].setdefault(
                                    r.get("header_prefix", name) + "/" + f, ap
                                )
                        else:
                            if r.get("kind") == "xplat" and "/android/" in ap:
                                continue
                            r["_srcs"].append(ap)
                        warn(
                            "adopted unlisted file",
                            "%s <- %s" % (name, os.path.relpath(ap, self.root)),
                        )
                    if owners:
                        listed.add(os.path.realpath(ap))
                        adopted += 1

    def closure(self, name):
        seen, order = set(), []

        def visit(n):
            for d in self.t[n].get("deps", []):
                if d not in seen:
                    seen.add(d)
                    visit(d)
                    order.append(d)

        visit(name)
        return order

    def externals(self, names):
        ext = []
        for n in names:
            for e in self.t[n].get("external", []):
                if e not in ext:
                    ext.append(e)
        return ext

    # ------------------------------------------------------------ files on disk
    def symlink(self, target, link):
        os.makedirs(os.path.dirname(link), exist_ok=True)
        if os.path.lexists(link):
            os.remove(link)
        os.symlink(os.path.relpath(target, os.path.dirname(link)), link)

    def write_if_changed(self, path, content):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        if os.path.exists(path) and open(path).read() == content:
            return
        with open(path, "w") as f:
            f.write(content)

    @staticmethod
    def write_hmap(path, mapping):
        """Write a clang header map (key -> absolute header path). Lookups are
        case-insensitive and the included file keeps its real path, so relative
        quoted includes inside headers resolve exactly as in Buck's header maps."""
        import struct

        n = 1
        while n < max(1, len(mapping)) * 2:
            n *= 2
        strings = bytearray(b"\0")
        index = {}

        def sidx(st):
            if st not in index:
                index[st] = len(strings)
                strings.extend(st.encode("utf-8") + b"\0")
            return index[st]

        buckets = [(0, 0, 0)] * n
        maxlen = 0
        for key, val in mapping.items():
            h = 0
            for ch in key.lower():
                h += ord(ch) * 13
            i = h & (n - 1)
            while buckets[i][0]:
                i = (i + 1) & (n - 1)
            pre, suf = os.path.dirname(val) + "/", os.path.basename(val)
            buckets[i] = (sidx(key), sidx(pre), sidx(suf))
            maxlen = max(maxlen, len(val))
        header_size = 24
        strings_off = header_size + 12 * n
        data = struct.pack(
            "<IHHIIII", 0x686D6170, 1, 0, strings_off, len(mapping), n, maxlen
        )
        data += b"".join(struct.pack("<III", *b) for b in buckets) + bytes(strings)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        if not (os.path.exists(path) and open(path, "rb").read() == data):
            open(path, "wb").write(data)

    def header_farms(self):
        """Public header map (all libraries' exported keys) + one private header map
        per ObjC target (every header of the target by basename)."""
        hdir = os.path.join(self.work, "hmap")
        shutil.rmtree(os.path.join(self.work, "include"), ignore_errors=True)
        owner, public = {}, {}
        for name, r in self.t.items():
            for key, ap in r["_public"].items():
                real = os.path.realpath(ap)
                if key in owner and public[key] != real:
                    warn(
                        "include key conflict (first wins)",
                        "%s: %s vs %s" % (key, owner[key], name),
                    )
                    continue
                owner.setdefault(key, name)
                public[key] = real
        self.write_hmap(os.path.join(hdir, "public.hmap"), public)
        self.public_hmap = public
        for name, r in self.t.items():
            if r.get("kind") == "xplat" and r["type"] == "library":
                continue
            seen = {}
            for ap in list(r["_public"].values()) + r["_private"]:
                b = os.path.basename(ap)
                real = os.path.realpath(ap)
                if b in seen and seen[b] != real:
                    warn("private header basename conflict", "%s: %s" % (name, b))
                    continue
                seen[b] = real
            if seen:
                m = dict(seen)
                prefix = r.get("header_prefix")
                if prefix:  # Buck's private header map also has <Prefix/Basename.h> for non-exported headers
                    for b, real in seen.items():
                        m.setdefault(prefix + "/" + b, real)
                self.write_hmap(os.path.join(hdir, "private", name + ".hmap"), m)
                r["_private_hmap"] = True
        self.include_owner = owner

    def module_maps(self):
        mdir = os.path.join(self.work, "modules")
        udir = os.path.join(self.work, "umbrella")
        self.modulemap = {}
        for name, r in self.t.items():
            if not r.get("modular") or r.get("swift"):
                continue
            m = r.get("module_name", name)
            hdrs = [k for k in r["_public"] if k.endswith(".h")]
            if not hdrs:
                continue
            lines = ["module %s {" % m]
            for k in sorted(hdrs):
                lines.append('  header "%s"' % self.public_hmap[k])
            lines += ["  export *", "}", ""]
            p = os.path.join(mdir, m + ".modulemap")
            self.write_if_changed(p, "\n".join(lines))
            self.modulemap[name] = p
            self.write_if_changed(
                os.path.join(self.work, "umbrella", m + ".h"),
                "// Generated umbrella of module %s\n" % m
                + "".join('#import "%s"\n' % self.public_hmap[k] for k in sorted(hdrs)),
            )
        # remove stale files without touching unchanged ones (keeps Swift builds incremental)
        keep = {os.path.basename(p) for p in self.modulemap.values()}
        keep_u = {os.path.splitext(k)[0] + ".h" for k in keep}
        for d, k in ((mdir, keep), (udir, keep_u)):
            if os.path.isdir(d):
                for f in os.listdir(d):
                    if f not in k:
                        os.remove(os.path.join(d, f))

    def stub(self, fname, content):
        p = os.path.join(self.work, "stubs", fname)
        self.write_if_changed(p, content)
        return p

    # ------------------------------------------------------------ settings
    @staticmethod
    def dep_headers(deps):
        hdrs, defs = [], []
        for name, p in (deps or {}).get("packages", {}).items():
            for h in p.get("headers", []):
                if h not in hdrs:
                    hdrs.append(h)
            for d in p.get("defines", []):
                if d not in defs:
                    defs.append(d)
        return hdrs, defs

    def xcconfigs(self):
        hdrs = []
        for d in self.spec.get("extra_include_dirs", []):
            ap = os.path.join(self.root, d)
            if os.path.isdir(ap):
                hdrs.append(ap)
        dep_hdrs, defs = self.dep_headers(self.deps)
        dt = self.spec.get("deployment_target", "12.0")
        q = lambda xs: " ".join('"%s"' % x if " " in x else x for x in xs)
        if self.ios:
            platform = [
                "SDKROOT = iphoneos",
                "SUPPORTED_PLATFORMS = iphoneos iphonesimulator",
                "IPHONEOS_DEPLOYMENT_TARGET = %s" % dt,
                "TARGETED_DEVICE_FAMILY = 1,2",
                "ARCHS = arm64",
                "ONLY_ACTIVE_ARCH = YES",
            ]
            # Third-party libraries are built per SDK (build_deps.sh ORIGAMI_DEPS_PLATFORM=...).
            for sdk, deps in sorted(self.deps_by_sdk.items()):
                h, _ = self.dep_headers(deps)
                platform += [
                    "SYSTEM_HEADER_SEARCH_PATHS[sdk=%s*] = $(inherited) %s"
                    % (sdk, q(hdrs + h)),
                    "LIBRARY_SEARCH_PATHS[sdk=%s*] = $(inherited) %s"
                    % (sdk, deps.get("lib_dir", "")),
                ]
            local = os.path.join(SCRIPTS, "Local.xcconfig")
            signing = [
                "// Simulator builds need no signing; device builds use your own team from",
                "// scripts/Local.xcconfig (see scripts/Local.xcconfig.example).",
                "ORIGAMI_BUNDLE_ID_PREFIX = %s" % self.bundle_id_prefix,
                "ORIGAMI_DEVELOPMENT_TEAM = ",
                '#include? "%s"' % local,
                "CODE_SIGN_IDENTITY[sdk=iphonesimulator*] = -",
                "CODE_SIGN_IDENTITY[sdk=iphoneos*] = Apple Development",
                "CODE_SIGN_STYLE = Automatic",
                "DEVELOPMENT_TEAM = $(ORIGAMI_DEVELOPMENT_TEAM)",
            ]
        else:
            hdrs += dep_hdrs
            platform = [
                "SDKROOT = macosx",
                "MACOSX_DEPLOYMENT_TARGET = %s" % dt,
                "ARCHS = $(NATIVE_ARCH_ACTUAL)",
                "ONLY_ACTIVE_ARCH = YES",
            ]
            signing = [
                "CODE_SIGN_IDENTITY = -",
                "CODE_SIGN_STYLE = Manual",
                "DEVELOPMENT_TEAM = ",
                "ENABLE_HARDENED_RUNTIME = NO",
            ]
        common = (
            ["// Generated by scripts/gen_project.py - do not edit."]
            + platform
            + [
                "CLANG_CXX_LANGUAGE_STANDARD = c++20",
                "CLANG_CXX_LIBRARY = libc++",
                "GCC_C_LANGUAGE_STANDARD = gnu17",
                "GCC_ENABLE_CPP_EXCEPTIONS = YES",
                "GCC_ENABLE_CPP_RTTI = YES",
                "CLANG_ENABLE_OBJC_ARC = YES",
                "CLANG_ENABLE_MODULES = NO",
                "GCC_NO_COMMON_BLOCKS = YES",
                "GCC_TREAT_WARNINGS_AS_ERRORS = NO",
                "SWIFT_TREAT_WARNINGS_AS_ERRORS = NO",
                "CLANG_WARN_QUOTED_INCLUDE_IN_FRAMEWORK_HEADER = NO",
                "CLANG_WARN_DOCUMENTATION_COMMENTS = NO",
                "OTHER_CFLAGS = $(inherited) -fstrict-aliasing -ftrivial-auto-var-init=pattern -fno-objc-arc-exceptions",
                "GCC_PREPROCESSOR_DEFINITIONS = $(inherited) %s %s"
                % (q(self.spec.get("global_defines", [])), q(defs)),
                "OTHER_SWIFT_FLAGS = $(inherited) %s"
                % " ".join("-D " + d for d in self.spec.get("swift_defines", [])),
                "SWIFT_VERSION = 5.0",
                "ORIGAMI_GEN = %s" % self.work,
                "HEADER_SEARCH_PATHS = $(inherited) $(ORIGAMI_GEN)/hmap/public.hmap $(BUILT_PRODUCTS_DIR)/include",
                "SYSTEM_HEADER_SEARCH_PATHS = $(inherited) %s" % q(hdrs),
                "LIBRARY_SEARCH_PATHS = $(inherited) %s"
                % ((self.deps or {}).get("lib_dir", "")),
                "USE_HEADERMAP = NO",
                "ALWAYS_SEARCH_USER_PATHS = NO",
            ]
            + signing
            + [
                "ENABLE_USER_SCRIPT_SANDBOXING = NO",
                "DEAD_CODE_STRIPPING = YES",
                "ENABLE_DEBUG_DYLIB = NO",
                "// No -rdynamic: keeps dead-stripping effective (the SkSL subset relies on it, as with Buck)",
                "LD_EXPORT_GLOBAL_SYMBOLS = NO",
                "ENABLE_TESTABILITY = NO",
                "COMPILER_INDEX_STORE_ENABLE = NO",
                "",
            ]
        )
        xc = os.path.join(self.work, "xcconfig")
        self.write_if_changed(os.path.join(xc, "Common.xcconfig"), "\n".join(common))
        dbg = [
            '#include "Common.xcconfig"',
            "GCC_PREPROCESSOR_DEFINITIONS = $(inherited) %s"
            % " ".join(self.spec.get("debug_defines", [])),
            "SWIFT_ACTIVE_COMPILATION_CONDITIONS = $(inherited) DEBUG",
            "",
        ]
        rel = [
            '#include "Common.xcconfig"',
            "GCC_PREPROCESSOR_DEFINITIONS = $(inherited) NDEBUG=1",
            "",
        ]
        self.write_if_changed(os.path.join(xc, "Debug.xcconfig"), "\n".join(dbg))
        self.write_if_changed(os.path.join(xc, "Release.xcconfig"), "\n".join(rel))
        return {
            "Debug": self.rel(os.path.join(xc, "Debug.xcconfig")),
            "Release": self.rel(os.path.join(xc, "Release.xcconfig")),
        }

    # ------------------------------------------------------------ targets
    def sources_entry(self, ap, flags=None, phase=None, ftype=None):
        e = {"path": self.rel(ap)}
        if flags:
            e["compilerFlags"] = flags
        if phase:
            e["buildPhase"] = phase
        if ftype:
            e["type"] = ftype
        return e

    def resources(self, names):
        files, dirs, cats = [], [], []
        for n in names:
            res = self.t[n].get("resources", {})
            for f in res.get("files", []):
                ap = self.src(f)
                if not ap:
                    warn("missing resource", f)
                elif ap not in files:
                    files.append(ap)
            for d in res.get("dirs", []):
                ap = self.src(d)
                if not ap:
                    warn("missing resource", d)
                elif d.endswith(".lproj"):
                    for f in sorted(os.listdir(ap)):
                        fp = os.path.join(ap, f)
                        if os.path.isfile(fp) and fp not in files:
                            files.append(fp)
                elif ap not in dirs:
                    dirs.append(ap)
            for c in res.get("asset_catalogs", []):
                ap = self.src(c)
                if not ap:
                    warn("missing resource", c)
                elif ap not in cats:
                    cats.append(ap)
        out = [self.sources_entry(f, phase="resources") for f in files]
        out += [self.sources_entry(d, phase="resources", ftype="folder") for d in dirs]
        out += [self.sources_entry(c, phase="resources") for c in cats]
        return out

    def target(self, name, r):
        ttype = r["type"]
        x = {
            "type": PRODUCT_TYPES[ttype],
            "platform": "iOS" if self.ios else "macOS",
            "sources": [],
            "dependencies": [],
        }
        base = {"PRODUCT_NAME": name if ttype != "application" else name}
        srcs = list(r["_srcs"])
        has_swift = any(s.endswith(".swift") for s in srcs)
        if ttype == "library" and not srcs:
            srcs = [
                self.stub(
                    "%s_stub.c" % name.replace(" ", "_"),
                    "/* header-only library %s */\n" % name,
                )
            ]
        for s in srcs:
            x["sources"].append(self.sources_entry(s, flags=r["_file_flags"].get(s)))
        for h in sorted(set(list(r["_public"].values()) + r["_private"])):
            x["sources"].append(self.sources_entry(h, phase="none"))
        cflags = [f for f in r.get("cflags", [])]
        if cflags:
            base["OTHER_CFLAGS"] = ["$(inherited)"] + cflags
        hmaps = [name] if r.get("_private_hmap") else []
        # Buck gives a library's test bundle (`<Lib>Tests`) the library's private headers.
        tested = (
            name[: -len("Tests")]
            if ttype == "test" and name.endswith("Tests")
            else None
        )
        if tested in self.t and self.t[tested].get("_private_hmap"):
            hmaps.append(tested)
        if hmaps:
            # -I (not -iquote) like Buck, so `#import <Foo.h>` of an own header also resolves
            base["HEADER_SEARCH_PATHS"] = [
                "$(ORIGAMI_GEN)/hmap/private/%s.hmap" % h for h in hmaps
            ] + ["$(inherited)"]
        clos = self.closure(name)
        if has_swift:
            m = r.get("module_name", name)
            base.update(
                {
                    "CLANG_ENABLE_MODULES": "YES",
                    "PRODUCT_MODULE_NAME": m,
                    "SWIFT_VERSION": r.get("swift_version", "5") + ".0"
                    if "." not in r.get("swift_version", "5")
                    else r["swift_version"],
                    "SWIFT_STRICT_CONCURRENCY": r.get("swift_concurrency", "targeted"),
                    "SWIFT_OBJC_INTERFACE_HEADER_NAME": "%s-Swift.h" % m,
                    "SWIFT_INSTALL_OBJC_HEADER": "YES",
                }
            )
            mm = [
                "-Xcc -fmodule-map-file=%s" % self.modulemap[d]
                for d in clos
                if d in self.modulemap
            ]
            if mm:
                base["OTHER_SWIFT_FLAGS"] = ["$(inherited)"] + mm
            for feat in r.get("swift_upcoming_features", []):
                base[
                    "SWIFT_UPCOMING_FEATURE_%s"
                    % "".join(
                        "_" + c if c.isupper() else c.upper() for c in feat
                    ).lstrip("_")
                ] = "YES"
            # With SWIFT_INSTALL_OBJC_HEADER, Xcode copies <Module>-Swift.h to
            # $(BUILT_PRODUCTS_DIR)/include/<Module>/, which is on HEADER_SEARCH_PATHS,
            # so ObjC code imports it as <Module/Module-Swift.h> like with Buck.
            # ObjC targets compile without -fmodules (as with Buck), so the header's
            # `@import X;` lines are rewritten to #imports (Buck's objc header postprocessing).
            x["postBuildScripts"] = [
                {
                    "name": "Rewrite @import in %s-Swift.h" % m,
                    "basedOnDependencyAnalysis": False,
                    "script": '/usr/bin/python3 "%s" "$BUILT_PRODUCTS_DIR/include/%s/%s-Swift.h" "%s"\n'
                    % (
                        os.path.join(SCRIPTS, "swift_header_fixup.py"),
                        m,
                        m,
                        os.path.join(self.work, "umbrella"),
                    ),
                }
            ]
        fws = list(r.get("frameworks", []))
        ldflags = list(r.get("linker_flags", []))
        if ttype == "library":
            # build-order edges only where needed: Swift modules / generated -Swift.h headers
            for d in r.get("deps", []):
                if self.needs_order(d):
                    x["dependencies"].append({"target": d, "link": False})
            pk = (self.deps or {}).get("packages", {})
            for e in r.get("external", []):
                if "spm_path" in pk.get(e, {}):
                    x["dependencies"].append(
                        {
                            "package": pk[e]["product"],
                            "product": pk[e]["product"],
                            "link": False,
                        }
                    )
                    # an unlinked package product adds no header search path
                    for h in pk[e].get("spm_headers", []):
                        base.setdefault("HEADER_SEARCH_PATHS", ["$(inherited)"]).insert(
                            0, h
                        )
        else:
            libs = [d for d in clos if self.t[d]["type"] == "library"]
            for d in libs:
                x["dependencies"].append({"target": d, "link": True})
                for f in self.t[d].get("frameworks", []):
                    if f not in fws:
                        fws.append(f)
                for l in self.t[d].get("linker_flags", []):
                    if l not in ldflags:
                        ldflags.append(l)
            ext = self.externals([name] + libs)
            pk = (self.deps or {}).get("packages", {})
            for e in ext:
                p = pk.get(e)
                if not p:
                    warn("unknown external package", e)
                    continue
                if "spm_path" in p:
                    x["dependencies"].append(
                        {"package": p["product"], "product": p["product"]}
                    )
                for l in p.get("libs", []):
                    if "-l" + l not in ldflags:
                        ldflags.append("-l" + l)
            if any(self.t[d].get("swift") for d in libs) and not has_swift:
                x["sources"].append(
                    self.sources_entry(
                        self.stub(
                            "SwiftLinkStub.swift",
                            "// Forces Swift runtime linkage for static Swift libraries.\n",
                        )
                    )
                )
                base["SWIFT_VERSION"] = "5.0"
            # Buck links tests with -all_load; force-loading only our own libraries keeps that
            # semantics (static registrations, categories) without dragging every object of the
            # prebuilt third-party archives (e.g. libsksl's unused Skia core) into the bundle.
            force = (
                ["-Wl,-force_load,$(BUILT_PRODUCTS_DIR)/lib%s.a" % d for d in libs]
                if ttype == "test"
                else []
            )
            # -lc++: libraries are C++ even when the product's own sources are ObjC-only (Buck links libc++ always)
            base["OTHER_LDFLAGS"] = (
                ["$(inherited)", "-ObjC", "-lc++"]
                + force
                + [l for l in ldflags if l not in ("-all_load", "-lc++")]
            )
            x["sources"] += self.resources([name] + libs)
            if ttype == "test":
                base["GENERATE_INFOPLIST_FILE"] = "YES"
                base["PRODUCT_BUNDLE_IDENTIFIER"] = (
                    "com.origami.oss.tests.%s" % name.replace("_", "-")
                )
                if self.ios:
                    base["CODE_SIGNING_ALLOWED"] = "NO"
            else:
                if r.get("info_plist"):
                    ip = self.src(r["info_plist"])
                    if ip:
                        base["INFOPLIST_FILE"] = self.rel(ip)
                    else:
                        warn("missing Info.plist", r["info_plist"])
                        base["GENERATE_INFOPLIST_FILE"] = "YES"
                if r.get("bundle_id"):
                    base["PRODUCT_BUNDLE_IDENTIFIER"] = r["bundle_id"]
                if r.get("entitlements") and self.src(r["entitlements"]):
                    base["CODE_SIGN_ENTITLEMENTS"] = self.rel(
                        self.src(r["entitlements"])
                    )
                for k, v in r.get("plist_settings", {}).items():
                    base[k] = v
                if r.get("app_icon"):
                    base["ASSETCATALOG_COMPILER_APPICON_NAME"] = r["app_icon"]
                base["LD_RUNPATH_SEARCH_PATHS"] = [
                    "$(inherited)",
                    "@executable_path/Frameworks"
                    if self.ios
                    else "@executable_path/../Frameworks",
                ]
            for kind, dest in (
                ("xpc_services", None),
                ("plugins", None),
                ("executables", "executables"),
            ):
                for e in r.get("embed", {}).get(kind, []):
                    if e not in self.t:
                        warn("missing embedded product", e)
                        continue
                    dep = {"target": e, "embed": True}
                    if dest:
                        dep["copy"] = {"destination": dest}
                    x["dependencies"].append(dep)
        if "XCTest" in fws:
            # XCTest lives in the platform's developer frameworks, not the SDK; test bundles link it.
            fws.remove("XCTest")
            base["ENABLE_TESTING_SEARCH_PATHS"] = "YES"
        if fws:
            for f in fws:
                x["dependencies"].append({"sdk": f + ".framework"})
        x["settings"] = {"base": base}
        return x

    def needs_order(self, d):
        """True if `d` (or anything below it) is a Swift library, whose module or
        generated header must exist before dependents compile."""
        if not hasattr(self, "_swift_below"):
            self._swift_below = {}
        if d in self._swift_below:
            return self._swift_below[d]
        res = bool(self.t[d].get("swift")) or any(
            self.needs_order(x) for x in self.t[d].get("deps", [])
        )
        self._swift_below[d] = res
        return res

    # ------------------------------------------------------------ main
    def run(self, run_xcodegen=True):
        os.makedirs(self.work, exist_ok=True)
        self.resolve()
        self.header_farms()
        self.module_maps()
        cfg = self.xcconfigs()
        packages = {}
        for e, p in ((self.deps or {}).get("packages", {})).items():
            if "spm_path" in p:
                packages[p["product"]] = {"path": self.rel(p["spm_path"])}
        targets = collections.OrderedDict()
        for name, r in self.t.items():
            targets[name] = self.target(name, r)
        used_pk = {
            d["package"]
            for t in targets.values()
            for d in t["dependencies"]
            if "package" in d
        }
        tests = [n for n, r in self.t.items() if r["type"] == "test"]
        app = [n for n, r in self.t.items() if r["type"] == "application"]
        schemes = {}
        if app:
            schemes[app[0]] = {
                "build": {"targets": {app[0]: "all"}},
                "run": {"config": "Debug"},
                "test": {"config": "Debug", "targets": tests},
            }
        if tests:
            schemes["AllTests"] = {
                "build": {"targets": {t: ["test"] for t in tests}},
                "test": {"config": "Debug", "targets": tests},
            }
        proj = collections.OrderedDict(
            [
                ("name", self.name),
                (
                    "options",
                    {
                        "bundleIdPrefix": "com.origami.oss",
                        "createIntermediateGroups": True,
                        "deploymentTarget": {
                            ("iOS" if self.ios else "macOS"): self.spec.get(
                                "deployment_target", "12.0"
                            )
                        },
                        "defaultConfig": "Debug",
                        "groupSortPosition": "top",
                        "generateEmptyDirectories": False,
                        "transitivelyLinkDependencies": False,
                    },
                ),
                ("configs", {"Debug": "debug", "Release": "release"}),
                ("configFiles", cfg),
                # Project-level: overrides XcodeGen's Debug preset (ENABLE_TESTABILITY=YES implies -rdynamic,
                # which disables dead-stripping that the SkSL subset relies on).
                # libc++ hardening off in every configuration, as in the Buck build; --strict-checks
                # turns on debug hardening (precondition and strict-weak-ordering checks) in Debug.
                (
                    "settings",
                    {
                        "base": {
                            "ENABLE_TESTABILITY": "NO",
                            "LD_EXPORT_GLOBAL_SYMBOLS": "NO",
                            "CLANG_CXX_STANDARD_LIBRARY_HARDENING": "none",
                        },
                        "configs": {
                            "Debug": {"CLANG_CXX_STANDARD_LIBRARY_HARDENING": "debug"}
                        }
                        if self.strict_checks
                        else {},
                    },
                ),
                ("packages", {k: v for k, v in packages.items() if k in used_pk}),
                ("targets", targets),
                ("schemes", schemes),
            ]
        )
        yml = os.path.join(
            self.out, "project-viewer.yml" if self.ios else "project.yml"
        )
        self.write_if_changed(
            yml,
            "# Generated by scripts/gen_project.py from scripts/targets.json - do not edit.\n"
            + json.dumps(proj, indent=1)
            + "\n",
        )
        if self.strict_checks:
            print("[gen_project] strict checks: libc++ debug hardening in Debug")
        print(
            "[gen_project] %d targets (%s) -> %s"
            % (
                len(targets),
                ", ".join(
                    "%d %s" % (c, k)
                    for k, c in collections.Counter(
                        r["type"] for r in self.t.values()
                    ).items()
                ),
                yml,
            )
        )
        for k, c in sorted(warnings.items()):
            print(
                "[gen_project] warning: %d x %s, e.g. %s"
                % (c, k, "; ".join(warn_examples[k][:3]))
            )
        json.dump(
            {"warnings": warnings, "examples": warn_examples},
            open(os.path.join(self.work, "gen_project_warnings.json"), "w"),
            indent=1,
        )
        if run_xcodegen:
            xg = os.path.join(
                os.environ.get("ORIGAMI_TOOLS_DIR", os.path.join(REPO, ".tools")),
                "bin",
                "xcodegen",
            )
            if not os.path.exists(xg):
                xg = shutil.which("xcodegen")
            if not xg:
                sys.exit("xcodegen not found; run scripts/fetch_deps.py")
            xg = os.path.realpath(xg)
            subprocess.run(
                [
                    xg,
                    "generate",
                    "--spec",
                    yml,
                    "--project",
                    self.out,
                    "--quiet",
                    "--use-cache",
                    "--cache-path",
                    os.path.join(self.work, "xcodegen.cache"),
                ],
                check=True,
            )
            self._write_workspace_settings()
            print(
                "[gen_project] wrote %s"
                % os.path.join(self.out, self.name + ".xcodeproj")
            )

    def _write_workspace_settings(self):
        # The project ships its schemes; without this, Xcode offers to create one scheme per target.
        shared = os.path.join(
            self.out,
            self.name + ".xcodeproj",
            "project.xcworkspace",
            "xcshareddata",
        )
        os.makedirs(shared, exist_ok=True)
        with open(os.path.join(shared, "WorkspaceSettings.xcsettings"), "wb") as f:
            plistlib.dump(
                {"IDEWorkspaceSharedSettings_AutocreateContextsIfNeeded": False}, f
            )


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=REPO)
    ap.add_argument("--out")
    ap.add_argument("--spec")
    ap.add_argument("--deps")
    ap.add_argument("--targets")
    ap.add_argument("--name", default="Origami")
    ap.add_argument("--platform", choices=("macos", "ios"), default="macos")
    ap.add_argument(
        "--viewer-spec",
        help="Origami Viewer targets and iOS settings (default scripts/viewer_targets.json)",
    )
    ap.add_argument(
        "--strict-checks",
        action="store_true",
        default=os.environ.get("ORIGAMI_STRICT_CHECKS") == "1",
        help="libc++ debug hardening in Debug (default: off; also ORIGAMI_STRICT_CHECKS=1)",
    )
    ap.add_argument("--no-xcodegen", action="store_true")
    ap.add_argument(
        "--no-adopt",
        action="store_true",
        help="do not add unlisted files found in library directories",
    )
    a = ap.parse_args()
    Gen(a).run(not a.no_xcodegen)


if __name__ == "__main__":
    main()
