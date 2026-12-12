# Builds the parts of third-party C++ dependencies that Origami Studio needs
# but whose upstream build is either heavyweight (Skia: GN + many deps) or
# builds far more than needed (folly: full CMake build with ~15 deps).
#   sksl   - Skia m103 SkSL compiler subset (sksl_sources.txt + stub)
#   folly  - folly subset used by xplat/diamond (folly_sources.txt)
# Invoked by build_deps.sh with -DDEPS_SRC=<.deps/src> and the install prefix
# (which already holds fmt, glog, double-conversion, libevent, boost).
cmake_minimum_required(VERSION 3.21)
project(origami_deps LANGUAGES C CXX ASM)

set(CMAKE_POSITION_INDEPENDENT_CODE ON)
set(CMAKE_CXX_EXTENSIONS OFF)

function(read_list out file)
  file(STRINGS "${file}" lines)
  set(result "")
  foreach(l IN LISTS lines)
    string(STRIP "${l}" l)
    if(l AND NOT l MATCHES "^#")
      list(APPEND result "${l}")
    endif()
  endforeach()
  set(${out} "${result}" PARENT_SCOPE)
endfunction()

# ---------------------------------------------------------------- sksl
set(SKIA "${DEPS_SRC}/skia")
read_list(SKSL_LIST "${CMAKE_CURRENT_SOURCE_DIR}/sksl_sources.txt")
list(TRANSFORM SKSL_LIST PREPEND "${SKIA}/")
add_library(sksl STATIC ${SKSL_LIST} "${CMAKE_CURRENT_SOURCE_DIR}/sksl_gr_stub.cpp")
target_include_directories(sksl PUBLIC "${SKIA}")
target_compile_definitions(sksl PUBLIC SK_ENABLE_SKSL SK_SUPPORT_GPU=1 PRIVATE SKIA_IMPLEMENTATION=1)
target_compile_features(sksl PRIVATE cxx_std_17)
# Hidden visibility: the subset is only complete after dead-stripping (unused GLSL/SPIR-V/
# Metal/WGSL backends and Skia core helpers are referenced but not compiled). In a test
# bundle or dylib every exported symbol is a dead-strip root, so keep these unexported.
target_compile_options(sksl PRIVATE -w -fvisibility=hidden -fvisibility-inlines-hidden)

# ---------------------------------------------------------------- folly
set(FOLLY "${DEPS_SRC}/folly")
read_list(FOLLY_LIST "${CMAKE_CURRENT_SOURCE_DIR}/folly_sources.txt")
list(TRANSFORM FOLLY_LIST PREPEND "${FOLLY}/folly/")
find_package(fmt CONFIG REQUIRED)
find_package(glog CONFIG REQUIRED)
find_package(double-conversion CONFIG REQUIRED)
add_library(folly STATIC ${FOLLY_LIST})
# folly-config.h is installed next to folly's headers (build_deps.sh copies it).
target_include_directories(folly PUBLIC
  "${CMAKE_INSTALL_PREFIX}/include"
  "${FOLLY}"
  "${DEPS_SRC}/boost"
  "${DEPS_SRC}/fast_float/include")
target_compile_features(folly PUBLIC cxx_std_20)
target_compile_options(folly PRIVATE -w -fno-omit-frame-pointer)
target_link_libraries(folly PUBLIC fmt::fmt glog::glog double-conversion::double-conversion)
# libevent headers (folly/portability/Event.h)
target_include_directories(folly PUBLIC "${CMAKE_INSTALL_PREFIX}/include")
set_source_files_properties(${FOLLY_LIST} PROPERTIES LANGUAGE CXX)
foreach(s IN LISTS FOLLY_LIST)
  if(s MATCHES "\\.S$")
    set_source_files_properties("${s}" PROPERTIES LANGUAGE ASM)
  endif()
endforeach()

install(TARGETS sksl folly ARCHIVE DESTINATION lib)

# ---------------------------------------------------------------- yoga
set(YOGA "${DEPS_SRC}/yoga")
file(GLOB_RECURSE YOGA_SRCS CONFIGURE_DEPENDS "${YOGA}/yoga/*.cpp")
add_library(yogacore STATIC ${YOGA_SRCS})
target_include_directories(yogacore PUBLIC "${YOGA}")
target_compile_features(yogacore PRIVATE cxx_std_20)
target_compile_options(yogacore PRIVATE -w)

# ---------------------------------------------------------------- muparser
set(MUP "${DEPS_SRC}/muparser")
file(GLOB MUP_SRCS CONFIGURE_DEPENDS "${MUP}/src/*.cpp")
add_library(muparser STATIC ${MUP_SRCS})
target_include_directories(muparser PUBLIC "${MUP}/include")
target_compile_options(muparser PRIVATE -w)
install(DIRECTORY "${MUP}/include/" DESTINATION include/muparser FILES_MATCHING PATTERN "*.h")

install(TARGETS yogacore muparser ARCHIVE DESTINATION lib)
