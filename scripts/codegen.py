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

"""Code generation steps of the Origami Studio build (replaces Buck genrules).

  1. Preferences generator (Apps/Diamond/Preferences/generate.py):
       $(GEN)/Preferences/objc/DEPreferencesBase.{h,mm}
       $(GEN)/Preferences/cpp/PreferencesBase.{h,cpp}
  2. Docs/patches.yaml -> $(GEN)/Resources/patches.plist
  3. License screen: $(GEN)/Resources/Licenses.rtf from scripts/licenses.json,
     the license files of every dependency in scripts/deps.lock.json (fetched
     into .deps/src) and of ThirdParty/

Each step reruns only when an input is newer than its outputs.
Usage: codegen.py --root <repo root> --gen <generated dir>
Python 3.9 standard library only.
"""

import argparse
import json
import os
import re
import subprocess
import sys
import textwrap


def log(m):
    print("[codegen] " + m, flush=True)


def newer(inputs, outputs):
    if not all(os.path.exists(o) for o in outputs):
        return True
    oldest = min(os.path.getmtime(o) for o in outputs)
    return any(os.path.getmtime(i) > oldest for i in inputs)


def tree(path):
    out = []
    for d, _, files in os.walk(path):
        out += [os.path.join(d, f) for f in files]
    return out


def run_preferences(gen_script, args):
    subprocess.run([sys.executable, gen_script] + args, check=True)


# ---------------------------------------------------------------- licenses

ROOT_LICENSE_RX = re.compile(
    r"(?i)^(licen[cs]e|copying|copyright|notice|patents)([-._].*)?$"
)


def read(path):
    with open(path, encoding="utf-8", errors="replace") as f:
        return f.read()


def comment_block(text, marker):
    """The comment (a /* */ block or a run of // lines) containing marker,
    without comment markers."""
    lines = text.splitlines()
    i = 0
    while i < len(lines):
        s = lines[i].strip()
        if s.startswith("//"):
            j = i
            while j < len(lines) and lines[j].strip().startswith("//"):
                j += 1
            block = [ln.strip()[2:] for ln in lines[i:j]]
        elif "/*" in s:
            j = i
            while (
                j < len(lines)
                and "*/" not in lines[j][lines[j].find("/*") + 2 if j == i else 0 :]
            ):
                j += 1
            j += 1
            block = [re.sub(r"^\s*(/\*+|\*+/|\*(?!/))?", "", ln) for ln in lines[i:j]]
            block = [ln.replace("*/", "").rstrip() for ln in block]
        else:
            i += 1
            continue
        if marker in "\n".join(block):
            return textwrap.dedent("\n".join(block)).strip()
        i = max(j, i + 1)
    return None


def license_text(base, t):
    if "text" in t:
        return t["text"]
    path = os.path.join(base, t["file"])
    if not os.path.exists(path):
        if not t.get("optional"):
            log("warning: license file missing: %s" % path)
        return None
    text = read(path)
    if "comment" in t:
        text = comment_block(text, t["comment"])
        if text is None:
            log("warning: no comment containing %r in %s" % (t["comment"], path))
    return text.strip() if text else None


def dependency_entries(root, deps_dir, spec):
    lock = json.loads(read(os.path.join(root, "scripts", "deps.lock.json")))
    entries = []
    for name, src in lock["sources"].items():
        if name in spec.get("exclude", []):
            continue
        base = os.path.join(deps_dir, "src", name)
        files = []
        if os.path.isdir(base):
            files = sorted(
                f
                for f in os.listdir(base)
                if ROOT_LICENSE_RX.match(f) and os.path.isfile(os.path.join(base, f))
            )
        else:
            log(
                "warning: %s not fetched (%s); run scripts/fetch_deps.py" % (name, base)
            )
        texts = [{"file": f} for f in files] + spec.get("extra", {}).get(name, [])
        if not files:
            log("warning: no license file found for %s" % name)
        entries.append(
            {
                "name": "%s %s"
                % (spec.get("names", {}).get(name, name), src.get("version", "")),
                "url": src.get("git") or src.get("url", ""),
                "base": base,
                "texts": texts,
            }
        )
    return entries


def rtf_escape(text):
    out = []
    for ch in text:
        o = ord(ch)
        if ch in "\\{}":
            out.append("\\" + ch)
        elif ch == "\n":
            out.append("\\line\n")
        elif ch == "\t":
            out.append("\\tab ")
        elif o < 128:
            out.append(ch)
        elif o < 0x10000:
            out.append("\\u%d?" % (o if o < 0x8000 else o - 0x10000))
        else:
            o -= 0x10000
            for u in (0xD800 + (o >> 10), 0xDC00 + (o & 0x3FF)):
                out.append("\\u%d?" % (u - 0x10000))
    return "".join(out)


def render_rtf(sections):
    out = [
        "{\\rtf1\\ansi\\ansicpg1252\\uc1\\deff0",
        "{\\fonttbl{\\f0\\fnil\\fcharset0 HelveticaNeue;}{\\f1\\fmodern\\fcharset0 Menlo;}}",
        "\\margl1440\\margr1440\\f0\\fs24",
    ]
    for title, url, texts in sections:
        out.append("\\pard\\sb240\\sa60{\\b\\fs28 %s}\\par" % rtf_escape(title))
        if url:
            out.append("\\pard\\sa120{\\fs22 %s}\\par" % rtf_escape(url))
        for label, text in texts:
            if label:  # "" marks prose in the body font
                out.append("\\pard\\sb120\\sa60{\\i\\fs22 %s}\\par" % rtf_escape(label))
            font = "\\f0\\fs24" if label == "" else "\\f1\\fs20"
            out.append("\\pard\\sa120{%s %s}\\par" % (font, rtf_escape(text)))
    out.append("}")
    return "\n".join(out) + "\n"


def run_licenses(root, deps_dir, out):
    spec = json.loads(read(os.path.join(root, "scripts", "licenses.json")))
    sections = [
        (
            spec["title"],
            "",
            [
                ("", spec["intro"]),
                (None, read(os.path.join(root, spec["license_file"])).strip()),
            ],
        )
    ]
    entries = dependency_entries(root, deps_dir, spec["dependencies"])
    entries += [dict(e, base=root) for e in spec["entries"]]
    for e in sorted(entries, key=lambda e: e["name"].lower()):
        texts = []
        for t in e["texts"]:
            text = license_text(e["base"], t)
            if text:
                texts.append((t.get("label"), text))
        if not texts:
            log("warning: no license text for %s" % e["name"])
        sections.append((e["name"], e["url"], texts))
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w", encoding="ascii") as f:
        f.write(render_rtf(sections))
    log("Licenses.rtf: %d entries" % (len(sections) - 1))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", required=True)
    ap.add_argument("--gen", required=True)
    ap.add_argument(
        "--deps", help="dependency dir (default: $ORIGAMI_DEPS_DIR or <root>/.deps)"
    )
    a = ap.parse_args()
    root, gen = os.path.abspath(a.root), os.path.abspath(a.gen)
    deps_dir = a.deps or os.environ.get("ORIGAMI_DEPS_DIR", os.path.join(root, ".deps"))
    D = os.path.join(root, "Apps", "Diamond")

    # 1. Preferences
    pdir = os.path.join(D, "Preferences")
    gen_py = os.path.join(pdir, "generate.py")
    if os.path.exists(gen_py):
        cfg = os.path.join(pdir, "config")
        for sub, hdr, impl in (
            ("objc", "DEPreferencesBase.h.template", "DEPreferencesBase.mm.template"),
            ("cpp", "PreferencesBase.h.template", "PreferencesBase.cpp.template"),
        ):
            out = os.path.join(gen, "Preferences", sub)
            outs = [
                os.path.join(out, hdr.replace(".template", "")),
                os.path.join(out, impl.replace(".template", "")),
            ]
            ins = [gen_py, os.path.join(pdir, hdr), os.path.join(pdir, impl)] + tree(
                cfg
            )
            if newer(ins, outs):
                log("Preferences (%s)" % sub)
                run_preferences(
                    gen_py,
                    [
                        "--json",
                        cfg,
                        "--header",
                        os.path.join(pdir, hdr),
                        "--impl",
                        os.path.join(pdir, impl),
                        "--output",
                        out,
                    ],
                )
    else:
        log("warning: %s missing; skipping Preferences generator" % gen_py)

    # 2. patches.plist
    conv = os.path.join(D, "Docs", "yaml_to_plist_converter_standalone.py")
    yml = os.path.join(D, "Docs", "patches.yaml")
    out = os.path.join(gen, "Resources", "patches.plist")
    if os.path.exists(conv) and os.path.exists(yml):
        if newer([conv, yml], [out]):
            log("patches.yaml -> patches.plist")
            os.makedirs(os.path.dirname(out), exist_ok=True)
            subprocess.run(
                [sys.executable, conv, yml, out], check=True, stdout=subprocess.DEVNULL
            )
    else:
        log("warning: patches.yaml or its converter missing; skipping")

    # 3. Licenses.rtf (always regenerated: its inputs span the whole tree)
    log("Licenses.rtf")
    run_licenses(root, deps_dir, os.path.join(gen, "Resources", "Licenses.rtf"))

    log("done")


if __name__ == "__main__":
    main()
