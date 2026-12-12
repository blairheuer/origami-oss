# Building Origami Studio

Requirements: a Mac with Xcode (latest release) and its command line tools. Nothing else:
the build downloads pinned CMake, Ninja and XcodeGen binaries into `.tools/` and third-party
sources into `.deps/` (about 1 GB, first run ≈ 6 minutes on an M-series Mac).

```sh
./build.sh            # deps + codegen + Origami.xcodeproj
./build.sh --build    # ... and build "Origami Studio.app" (build/DerivedData/Build/Products/Debug)
./build.sh --test     # ... and run all XCTest bundles (scheme AllTests)
./build.sh --open     # ... and open the project in Xcode
```

Re-run `./build.sh` after pulling or after adding/removing files: every step is incremental.

## Pieces

| Script | What it does |
|---|---|
| `scripts/deps.lock.json` | Every pinned third-party input: git commit SHAs, archive/binary sha256s. |
| `scripts/fetch_deps.py` | Downloads tools into `.tools/` and sources into `.deps/src/`, verifying every pin. Skia is fetched sparse (only `include/`, `src/`). |
| `scripts/build_deps.sh` | Builds static libraries into `.deps/install/lib` for the host architecture (macOS 12.0 deployment target): double-conversion, fmt, glog, libevent (upstream CMake); the folly subset, Skia's SkSL compiler subset, yoga and muparser (`scripts/deps/CMakeLists.txt`); Hermes (upstream CMake, merged into `libhermes.a`). Writes `.deps/install/deps.json` (header paths, defines, libraries per package). |
| `scripts/codegen.py` | Generated sources: Preferences (`Apps/Diamond/Preferences/generate.py`), `Docs/patches.yaml` → `patches.plist`. Output in `Generated/`. |
| `scripts/targets.json` | The build graph: one entry per Xcode target (static library per original library, the app, `OrigamiPreviewXPC`, the QuickLook extension, `origami-mcp`, the test bundles) with sources, headers, flags, frameworks, dependencies and resources. Edit this file when adding a file or a library. |
| `scripts/gen_project.py` | Writes clang header maps (`<Prefix/Header.h>` imports), module maps for Swift, xcconfigs and `project.yml`, then runs XcodeGen to produce `Origami.xcodeproj`. Files or libraries missing from the tree are skipped with a warning. |
| `scripts/viewer_targets.json` | The Origami Viewer (iOS) targets and the iOS settings of the shared libraries. `gen_project.py --platform ios` merges it into `targets.json` and writes `Origami Viewer.xcodeproj` (header maps and xcconfigs in `Generated/viewer/`). `ORIGAMI_DEPS_PLATFORM=iphonesimulator` (or `iphoneos`) `scripts/build_deps.sh` builds the dependencies for iOS 17, arm64, into `.deps/install-<sdk>/`. |
| `scripts/simulator.py` | Picks (or creates) and boots an iPhone simulator for `./build.sh --viewer --test`. |
| `scripts/Local.xcconfig.example` | Your team and bundle identifier prefix for Viewer device builds (copy to `scripts/Local.xcconfig`). |
| `scripts/error_inventory.py` | Groups the errors of an `xcodebuild` log by root cause. |

Environment overrides: `ORIGAMI_DEPS_DIR`, `ORIGAMI_TOOLS_DIR` (share one `.deps`/`.tools` across
checkouts), `JOBS` (dependency build parallelism, default 8), `DEPS_CONFIG` (Release|Debug),
`ORIGAMI_BUNDLE_ID_PREFIX` (below).

## Build settings

C++20 / libc++ / gnu17 / ObjC ARC, exceptions and RTTI on, arm64 (host) only, no `-Werror`,
ad-hoc code signing (`CODE_SIGN_IDENTITY = -`, no certificate needed). Global defines:
`ORIGAMI_TARGET_STUDIO=1 HERMES_PARSE_FLOW=1`; Debug adds `DEBUG=1 ENABLE_LOGGING=1`.

libc++ hardening (`CLANG_CXX_STANDARD_LIBRARY_HARDENING`) is `none` in every configuration of both
projects (Xcode would otherwise default Debug to `debug`).
`./build.sh --strict-checks`, `ORIGAMI_STRICT_CHECKS=1 ./build.sh` or `gen_project.py --strict-checks`
sets it to `debug` for Debug: libc++ then checks preconditions (`std::clamp` bounds, strict weak
ordering of `std::sort`/`std::set` comparators, bounds of `operator[]`) and aborts on a violation.
The setting lives in the generated project; regenerate without the option to turn it off.

Origami Viewer's bundle identifier is `<prefix>.viewer`, from one setting, `ORIGAMI_BUNDLE_ID_PREFIX`
(default `com.origami.oss`, `bundle_id_prefix` in `scripts/targets.json`). Override it in
`scripts/Local.xcconfig` (read by Xcode on every build) or with `ORIGAMI_BUNDLE_ID_PREFIX=... ./build.sh --viewer`
(written into the generated xcconfig). Origami Studio's bundle identifiers are fixed.
