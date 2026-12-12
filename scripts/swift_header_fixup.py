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

"""Make a Swift-generated ObjC header (<Module>-Swift.h) usable from ObjC/ObjC++
compiled without clang modules (-fno-modules, as the Origami libraries are).

swiftc emits the module dependencies only as `@import X;` inside
`#if __has_feature(objc_modules)`. This adds an `#else` branch that #imports the
same APIs textually:
  - a Diamond module with a generated umbrella header -> #import "<umbrella>/X.h"
  - another Swift module                             -> #import <X/X-Swift.h>
  - Darwin/system modules                            -> #import <X/X.h>
(Equivalent of Buck's Swift ObjC-header post-processing.) Idempotent.

Usage: swift_header_fixup.py <Module-Swift.h> <umbrella dir>
"""

import os
import re
import sys

SKIP = {"ObjectiveC", "Darwin", "Swift", "SwiftUI", "_Concurrency", "Lottie"}
MARK = "// origami: non-modular imports"


def main():
    path, umbrella = sys.argv[1], os.path.abspath(sys.argv[2])
    if not os.path.exists(path):
        print("swift_header_fixup: %s not found (nothing to do)" % path)
        return
    text = open(path).read()
    if MARK in text:
        return
    mods = re.findall(r"^@import ([A-Za-z0-9_]+);\s*$", text, re.M)
    if not mods:
        return
    inc_root = os.path.dirname(os.path.dirname(path))  # $(BUILT_PRODUCTS_DIR)/include
    lines = []
    for m in mods:
        if m in SKIP:
            continue
        u = os.path.join(umbrella, m + ".h")
        if os.path.exists(u):
            lines.append('#import "%s"' % u)
        elif os.path.isdir(os.path.join(inc_root, m)):
            lines.append("#import <%s/%s-Swift.h>" % (m, m))
        else:
            lines.append("#import <%s/%s.h>" % (m, m))
    last = text.rfind("@import ")
    endif = text.find("#endif", last)
    if endif < 0:
        return
    block = "#else\n%s\n%s\n" % (MARK, "\n".join(lines))
    text = text[:endif] + block + text[endif:]
    tmp = path + ".tmp"
    open(tmp, "w").write(text)
    os.replace(tmp, path)


if __name__ == "__main__":
    main()
