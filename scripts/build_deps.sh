#!/bin/bash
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

# Build the third-party C++ dependencies of Origami Studio into
# $ORIGAMI_DEPS_DIR/install (default <repo>/.deps/install) for the host arch,
# or, for the Origami Viewer, into install-iphonesimulator / install-iphoneos
# (arm64, iOS 17) with ORIGAMI_DEPS_PLATFORM=iphonesimulator|iphoneos.
#
#   double-conversion, fmt, glog, libevent  - upstream CMake, static
#   folly (subset), Skia SkSL (subset), yoga, muparser
#                                           - scripts/deps/CMakeLists.txt
#   Hermes (static_h stable)                - upstream CMake: hermesvm_a +
#                                             compileJS + jsi merged into
#                                             libhermes.a; internal parser
#                                             headers used from the source tree
#
# Writes <install>/deps.json (header paths, defines and libraries per package),
# which gen_project.py turns into Xcode build settings. An iOS Hermes build
# imports the host compilers (hermesc) from the macOS build in build/hermes,
# building just hermesc there when needed.
# Incremental: CMake/Ninja rebuild only what changed. Requires fetch_deps.py.
#   Env: JOBS (default 8), ORIGAMI_DEPS_DIR, ORIGAMI_TOOLS_DIR,
#        DEPS_CONFIG (Release|Debug, default Release),
#        ORIGAMI_DEPS_PLATFORM (macosx|iphonesimulator|iphoneos, default macosx)
#   Args: optional list of steps (dconv fmt glog libevent origami hermes json)
set -euo pipefail

SCRIPTS="$(cd "$(dirname "$0")" && pwd)"
REPO="$(dirname "$SCRIPTS")"
DEPS="${ORIGAMI_DEPS_DIR:-$REPO/.deps}"
TOOLS="${ORIGAMI_TOOLS_DIR:-$REPO/.tools}"
SRC="$DEPS/src"
JOBS="${JOBS:-8}"
CONFIG="${DEPS_CONFIG:-Release}"
PLATFORM="${ORIGAMI_DEPS_PLATFORM:-macosx}"
HOST_BUILD="$DEPS/build"
PLATFORM_ARGS=()
case "$PLATFORM" in
  macosx)
    BUILD="$DEPS/build"
    PREFIX="$DEPS/install"
    ARCH="$(uname -m)"
    DEPLOYMENT_TARGET="12.0"   # MACOSX_DEPLOYMENT_TARGET of the Buck build (-target arm64-apple-macosx12.0)
    ;;
  iphonesimulator|iphoneos)
    BUILD="$DEPS/build-$PLATFORM"
    PREFIX="$DEPS/install-$PLATFORM"
    ARCH="arm64"
    DEPLOYMENT_TARGET="17.0"   # IPHONEOS_DEPLOYMENT_TARGET of the Origami Viewer
    # Cross builds re-root find_package() under the SDK; the deps install into $PREFIX outside it.
    PLATFORM_ARGS=(-DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_SYSROOT="$PLATFORM"
      -DCMAKE_FIND_ROOT_PATH_MODE_PACKAGE=BOTH -DCMAKE_FIND_ROOT_PATH_MODE_LIBRARY=BOTH
      -DCMAKE_FIND_ROOT_PATH_MODE_INCLUDE=BOTH)
    ;;
  *) echo "unknown ORIGAMI_DEPS_PLATFORM $PLATFORM" >&2; exit 2 ;;
esac
CMAKE="$TOOLS/bin/cmake"
NINJA="$TOOLS/bin/ninja"

[ -x "$CMAKE" ] && [ -x "$NINJA" ] || { echo "run scripts/fetch_deps.py first" >&2; exit 1; }
mkdir -p "$BUILD" "$PREFIX/include" "$PREFIX/lib"

log() { echo "[build_deps:$PLATFORM] $*"; }

BASE=(
  -G Ninja
  -DCMAKE_MAKE_PROGRAM="$NINJA"
  -DCMAKE_BUILD_TYPE="$CONFIG"
  -DCMAKE_OSX_ARCHITECTURES="$ARCH"
  -DCMAKE_OSX_DEPLOYMENT_TARGET="$DEPLOYMENT_TARGET"
  -DCMAKE_INSTALL_PREFIX="$PREFIX"
  -DCMAKE_PREFIX_PATH="$PREFIX"
  -DCMAKE_FIND_PACKAGE_PREFER_CONFIG=ON
  -DCMAKE_IGNORE_PREFIX_PATH="/opt/homebrew;/usr/local"
  -DCMAKE_POLICY_VERSION_MINIMUM=3.5
  -DCMAKE_POSITION_INDEPENDENT_CODE=ON
  -DBUILD_SHARED_LIBS=OFF
  -DBUILD_TESTING=OFF
  -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
)
# ${a[@]+"${a[@]}"}: empty arrays under set -u in macOS bash 3.2
COMMON=("${BASE[@]}" ${PLATFORM_ARGS[@]+"${PLATFORM_ARGS[@]}"})

# cmake_step <name> <source dir> [extra cmake args...]  -> configure once, build, install
cmake_step() {
  local name="$1" src="$2"; shift 2
  local b="$BUILD/$name"
  local t0=$SECONDS
  if [ ! -f "$b/CMakeCache.txt" ]; then
    log "configure $name"
    "$CMAKE" -S "$src" -B "$b" "${COMMON[@]}" "$@" > "$b.configure.log" 2>&1 || { tail -40 "$b.configure.log"; exit 1; }
  fi
  log "build $name"
  "$CMAKE" --build "$b" -j "$JOBS" > "$b.build.log" 2>&1 || { grep -E "error|FAILED" "$b.build.log" | head -40; exit 1; }
  "$CMAKE" --install "$b" > "$b.install.log" 2>&1 || { tail -20 "$b.install.log"; exit 1; }
  log "$name done ($((SECONDS - t0))s)"
}

step_dconv()    { cmake_step double-conversion "$SRC/double-conversion"; }
step_fmt()      { cmake_step fmt "$SRC/fmt" -DFMT_TEST=OFF -DFMT_DOC=OFF -DFMT_INSTALL=ON; }
step_glog()     { cmake_step glog "$SRC/glog" -DWITH_GFLAGS=OFF -DWITH_GTEST=OFF -DWITH_UNWIND=none -DWITH_PKGCONFIG=OFF; }
step_libevent() {
  cmake_step libevent "$SRC/libevent" -DEVENT__LIBRARY_TYPE=STATIC -DEVENT__DISABLE_OPENSSL=ON \
    -DEVENT__DISABLE_BENCHMARK=ON -DEVENT__DISABLE_TESTS=ON -DEVENT__DISABLE_REGRESS=ON \
    -DEVENT__DISABLE_SAMPLES=ON -DEVENT__DISABLE_DEBUG_MODE=ON
}
step_origami() {
  mkdir -p "$PREFIX/include/folly"
  # copy only when changed: a new mtime would rebuild all of folly
  cmp -s "$SCRIPTS/deps/folly-config.h" "$PREFIX/include/folly/folly-config.h" \
    || cp "$SCRIPTS/deps/folly-config.h" "$PREFIX/include/folly/folly-config.h"
  cmake_step origami-deps "$SCRIPTS/deps" -DDEPS_SRC="$SRC"
}
# Hermes compiles its internal JavaScript with hermesc at build time; a cross
# build imports the host hermesc from the macOS build directory.
hermes_host_compilers() {
  local hb="$HOST_BUILD/hermes"
  if [ ! -f "$hb/CMakeCache.txt" ]; then
    log "configure host hermes (for hermesc)"
    mkdir -p "$HOST_BUILD"
    "$CMAKE" -S "$SRC/hermes" -B "$hb" "${BASE[@]}" -DCMAKE_OSX_ARCHITECTURES="$(uname -m)" \
      -DCMAKE_OSX_DEPLOYMENT_TARGET=12.0 -DCMAKE_INSTALL_PREFIX="$DEPS/install" "${HERMES_ARGS[@]}" \
      > "$hb.configure.log" 2>&1 || { tail -40 "$hb.configure.log"; exit 1; }
  fi
  log "build host hermesc"
  "$CMAKE" --build "$hb" -j "$JOBS" --target hermesc > "$hb.hermesc.log" 2>&1 \
    || { grep -E "error|FAILED" "$hb.hermesc.log" | head -40; exit 1; }
}

HERMES_ARGS=(
  -DHERMES_ENABLE_DEBUGGER=ON -DHERMES_ENABLE_INTL=OFF -DHERMES_ENABLE_TEST_SUITE=OFF
  -DHERMES_BUILD_SHARED_JSI=OFF -DHERMES_SLOW_DEBUG=OFF -DHERMES_BUILD_APPLE_FRAMEWORK=OFF
  -DHERMES_ENABLE_WERROR=OFF -DHERMES_ENABLE_CORE_EXTENSIONS=ON -DHERMES_ENABLE_CONTRIB_EXTENSIONS=ON
)

step_hermes() {
  local b="$BUILD/hermes" t0=$SECONDS
  local cross=()
  if [ "$PLATFORM" != macosx ]; then
    hermes_host_compilers
    # Hermes picks the SDK from HERMES_APPLE_TARGET_PLATFORM (as in its build-apple-framework.sh).
    cross=(-DHERMES_APPLE_TARGET_PLATFORM="$PLATFORM" -DIMPORT_HOST_COMPILERS="$HOST_BUILD/hermes/ImportHostCompilers.cmake")
  fi
  if [ ! -f "$b/CMakeCache.txt" ]; then
    log "configure hermes"
    "$CMAKE" -S "$SRC/hermes" -B "$b" "${BASE[@]}" "${HERMES_ARGS[@]}" ${cross[@]+"${cross[@]}"} \
      > "$b.configure.log" 2>&1 || { tail -40 "$b.configure.log"; exit 1; }
  fi
  log "build hermes (hermesvm_a compileJS jsi)"
  "$CMAKE" --build "$b" -j "$JOBS" --target hermesvm_a compileJS jsi > "$b.build.log" 2>&1 \
    || { grep -E "error|FAILED" "$b.build.log" | head -40; exit 1; }
  local libs
  libs=$(find "$b" -name 'libhermesvm_a.a' -o -name 'libcompileJS.a' -o -name 'libjsi.a' -o -name 'libboost_context*.a' | sort)
  local out="$PREFIX/lib/libhermes.a" stale=0 l
  for l in $libs; do [ "$l" -nt "$out" ] && stale=1; done
  if [ ! -f "$out" ] || [ $stale -eq 1 ]; then
    log "merging into libhermes.a: $(echo $libs | tr '\n' ' ')"
    /usr/bin/libtool -static -no_warning_for_no_symbols -o "$out" $libs 2>/dev/null
  fi
  log "hermes done ($((SECONDS - t0))s)"
}

step_json() {
  /usr/bin/python3 - "$SRC" "$BUILD" "$PREFIX" "$DEPLOYMENT_TARGET" "$PLATFORM" <<'PY'
import json, os, shlex, sys
src, build, prefix, dt, platform = sys.argv[1:]
def hermes_defines():
    cc = os.path.join(build, "hermes", "compile_commands.json")
    for e in json.load(open(cc)):
        if e["file"].endswith("API/hermes/hermes.cpp"):
            args = shlex.split(e["command"]) if "command" in e else e["arguments"]
            return sorted({a[2:] for a in args if a.startswith("-D")
                           and not a.startswith(("-DNDEBUG", "-D_GNU", "-D__STD", "-DBOOST_", "-DHERMES_RELEASE_VERSION", "-DHERMES_ENABLE_CORE_EXT", "-DHERMES_ENABLE_CONTRIB_EXT"))})
    sys.exit("hermes.cpp not found in compile_commands.json")
h = os.path.join(src, "hermes"); hb = os.path.join(build, "hermes")
pkgs = {
  "boost":    {"headers": [os.path.join(src, "boost")]},
  "folly":    {"headers": [os.path.join(prefix, "include"), os.path.join(src, "folly"), os.path.join(src, "boost"),
                           os.path.join(src, "fast_float", "include")],
               "defines": ["GLOG_USE_GLOG_EXPORT", "GLOG_NO_ABBREVIATED_SEVERITIES"],
               "libs": ["folly", "fmt", "glog", "double-conversion", "event_core", "event_extra", "event"]},
  "hermes":   {"headers": [os.path.join(h, "API"), os.path.join(h, "API", "jsi"), os.path.join(h, "public"),
                           os.path.join(h, "include"), os.path.join(hb, "include"), os.path.join(hb, "lib", "config"),
                           os.path.join(h, "external", "llvh", "include"), os.path.join(h, "external", "llvh", "gen", "include"),
                           os.path.join(hb, "external", "llvh", "include")],
               "defines": hermes_defines(), "libs": ["hermes"]},
  "yoga":     {"headers": [os.path.join(src, "yoga")], "libs": ["yogacore"]},
  "skia":     {"headers": [os.path.join(src, "skia")], "defines": ["SK_ENABLE_SKSL", "SK_SUPPORT_GPU=1"], "libs": ["sksl"]},
  "muparser": {"headers": [os.path.join(prefix, "include")], "libs": ["muparser"]},
  "lottie":   {"spm_path": os.path.join(src, "lottie-ios"), "product": "Lottie"},
  "ocmock":   {"spm_path": os.path.join(src, "ocmock"), "product": "OCMock",
               "spm_headers": [os.path.join(src, "ocmock", "Source")]},
}
for p in pkgs.values():
    for l in p.get("libs", []):
        if not os.path.exists(os.path.join(prefix, "lib", "lib%s.a" % l)):
            print("[build_deps] warning: missing lib%s.a" % l)
out = {"prefix": prefix, "lib_dir": os.path.join(prefix, "lib"), "deployment_target": dt,
       "platform": platform, "packages": pkgs}
json.dump(out, open(os.path.join(prefix, "deps.json"), "w"), indent=2)
print("[build_deps] wrote %s" % os.path.join(prefix, "deps.json"))
PY
}

STEPS=("$@")
[ ${#STEPS[@]} -eq 0 ] && STEPS=(dconv fmt glog libevent origami hermes json)
T0=$SECONDS
for s in "${STEPS[@]}"; do "step_$s"; done
log "all done in $((SECONDS - T0))s"
