# Third-party code

Vendored libraries in this directory, with the upstream revision each copy is
based on and the local changes it carries.

| Library | Upstream | Revision | License | Local changes |
|---|---|---|---|---|
| peertalk | https://github.com/rsms/peertalk | 1e30f1f (2014-02-25) | MIT | Seven PTUSBHub.m robustness fixes (USB unplug, fd leaks, nil callbacks), prefixed imports, NSLog silenced. |
| pop | https://github.com/facebook/pop | 1.0.12 (dca6722) | BSD-3-Clause + PATENTS | Deadlock fix, layer-safety checks, ProMotion FPS API, using-namespace and VLA removal, atomics, switch-enum fixes; FBReport replaced by NSLog. |
| zipzap | https://github.com/pixelglow/ZipZap | 8.1.2 (88cf773) | BSD-2-Clause | Central-directory signature check fix, VLA to std::vector, switch-enum fixes, <zipzap/...> imports. |
| GHMarkdownParser | https://github.com/OliverLetterer/GHMarkdownParser | 0.1.2 (4ac90a8) with discount dcf1b68 | MIT; discount BSD-3-Clause | NS_OPTIONS for GHMarkdownOptions; discount modern-clang fixes ((void) prototypes, ANSI definitions, fallthrough). |
| OEXTokenField | https://github.com/octiplex/OEXTokenField | 22da2f6 | BSD-3-Clause | Overridable margins, draw refactor, weak delegates, shadowed-variable fixes. |
| LetsMove | https://github.com/potionfactory/LetsMove | v1.21 (1eed108) | Public domain (dedication in upstream README.md) | Always /Applications, sanitized child environment, custom text, PFMoveOutcome API, ARC. |
| KiteJSONValidator | https://github.com/samskiter/KiteJSONValidator | develop @ 5ea2651 (v0.2.2 + 18 commits) | MIT | validateRootSchema: parameter, initWithRootSchema, fixed error checks. |
| elkjs | https://github.com/kieler/elkjs | 720f63d (elk core eclipse/elk b715fb1) | EPL-2.0 (upstream is EPL-2.0 OR GPL-3.0-or-later; used here under EPL-2.0) | None: unreleased 0.13.0 build output, resources only. |
| dflatbuffers | https://github.com/google/flatbuffers | 06c5c7ed (2.0.8) | Apache-2.0 | dflatbuffers namespace and include directory in every file, and diamond_* code generator attributes (see README.origami); each modified file starts with a modification notice. Generated files carry a plain @generated marker. Files without a license header (e.g. base.h, namer.h) have none upstream either; LICENSE.txt applies. |

## Downloaded by the build

`./build.sh` downloads these at the pinned revisions in
[`scripts/deps.lock.json`](../scripts/deps.lock.json) into `.deps/` (not checked in),
verifies them, and `scripts/build_deps.sh` builds them into static libraries in
`.deps/install/`. Build tools go into `.tools/`.

| Dependency | Source | Pinned revision | License |
|---|---|---|---|
| skia | https://skia.googlesource.com/skia.git | m103 (3f8fc145, 2022-04-25) - SkSL subset only (`3f8fc145ba67`) | BSD-3-Clause |
| folly | https://github.com/facebook/folly.git | main @ 0434766f8 (2026-12-10; nearest tag v2026.12.07.00) (`0434766f8cf2`) | Apache-2.0 |
| boost | https://github.com/boostorg/boost/releases/download/boost-1.86.0/boost-1.86.0-b2-nodocs.tar.xz | 1.86.0 (headers only) (`a4d99d032ab7`) | BSL-1.0 |
| fmt | https://github.com/fmtlib/fmt.git | 12.2.0 (`1be298e1bd68`) | MIT |
| double-conversion | https://github.com/google/double-conversion.git | v3.3.1 (`ae0dbfeb9744`) | BSD-3-Clause |
| fast_float | https://github.com/fastfloat/fast_float.git | v8.0.0 (`77cc847c842c`) | Apache-2.0 OR MIT OR BSL-1.0 |
| glog | https://github.com/google/glog.git | v0.7.1 (`7b134a5c82c0`) | BSD-3-Clause |
| libevent | https://github.com/libevent/libevent.git | 2.1.12-stable (`5df3037d1055`) | BSD-3-Clause |
| hermes | https://github.com/facebook/hermes.git | static hermes stable 260318099.0.0-stable (bytecode 99) (`7c25ce75a14d`) | MIT |
| yoga | https://github.com/facebook/yoga.git | main @ 2026-12-02 (`b6c58a6325ca`) | MIT |
| lottie-ios | https://github.com/airbnb/lottie-ios.git | 4.4.3 (`769b88d83a42`) | Apache-2.0 |
| muparser | https://github.com/beltoforion/muparser.git | v2.2.6.1 (`b7511e190272`) | MIT |
| ocmock | https://github.com/erikdoe/ocmock.git | v3.9.4 (`2c0bfd373289`) | Apache-2.0 |

| Tool | Version | Source |
|---|---|---|
| cmake | 4.5.1 | https://github.com/Kitware/CMake/releases/download/v4.5.1/cmake-4.5.1-macos-universal.tar.gz |
| ninja | 1.13.2 | https://github.com/ninja-build/ninja/releases/download/v1.13.2/ninja-mac.zip |
| xcodegen | 2.49.0 | https://github.com/yonaskolb/XcodeGen/releases/download/2.49.0/xcodegen.zip |

## Bundled in `Apps/Diamond/DesignTools/ColorPickerKit/dist/main.bundle.js`

The prebuilt colour-picker bundle contains these npm packages; their license
texts are in [`THIRD_PARTY_NOTICES.txt`](../Apps/Diamond/DesignTools/ColorPickerKit/dist/THIRD_PARTY_NOTICES.txt) next to the bundle.

| Package | Version | License |
|---|---|---|
| aphrodite | 1.2.5 | MIT |
| asap | 2.0.6 | MIT |
| base64-js | 1.2.1 | MIT |
| buffer | 4.9.1 | MIT |
| classnames | 2.2.5 | MIT |
| clone | 1.0.2 | MIT |
| color | 0.11.4 | MIT |
| color-convert | 1.9.0 | MIT |
| color-name | 1.1.3 | MIT |
| color-string | 0.3.0 | MIT |
| create-react-class | 15.6.2 | MIT |
| css-in-js-utils | 2.0.0 | MIT |
| fbjs | 0.8.16 | MIT |
| hyphenate-style-name | 1.0.2 | BSD-3-Clause |
| ieee754 | 1.1.8 | BSD-3-Clause |
| inline-style-prefixer | 3.0.8 | MIT |
| isarray | 1.0.0 | MIT |
| lodash | 4.17.4 | MIT |
| object-assign | 4.1.1 | MIT |
| process | 0.11.10 | MIT |
| prop-types | 15.6.0 | MIT |
| react | 15.6.2 | MIT |
| react-dom | 15.6.2 | MIT |
| string-hash | 1.1.3 | CC0-1.0 |
| webpack | 2.7.0 | MIT |
