/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#pragma once

#include <optional>

#include <diamond/foundation/PatchIDLoopIndex.h>
#include <diamond/foundation/types.h>
#include <folly/container/small_vector.h>

/// PatchIndexPath uses folly::small_vector to store up to this number of
/// PatchIDLoopIndex structs on the stack for efficiency as they will commmonly
/// fit this way. If more elements are needed folly::small_vector automatically
/// uses the heap instead.
#define PatchIndexPathMaxFixedCount 8

// Turn this on to print patch index paths as hex strings.
#define PrintIndexPathAsHex 0

namespace diamond::engine {
using PatchIndexPathStorage =
    folly::small_vector<PatchIDLoopIndex, PatchIndexPathMaxFixedCount>;

struct PatchIndexPathF;

/// Struct that holds the path through containers to a specific patch instance,
/// serving as a unique identifier. This replaces the old system of using a
/// patch identifier + loop index, as loops of loops makes that system no longer
/// uniquely identify a specific patch instance.
///
/// Note that this describes the path to get from the root to a patch instance
/// going through all the intermediate containers. The parent path is the path
/// to the container that it is in, it is has nothing to do with the parent in
/// terms of layer hierarchy. The root is also implied, so it is not captured as
/// part of the path as it is never looped.
///
/// For example, if you have a component with ID 1000 in the root, you would
/// have a path like [ { 1000, 0 } ] for the zeroth loop of that component. If
/// that component had a layer with ID 2000 that was looped 3 times, you could
/// have a path like [ { 1000, 0 }, {2000, 2 } ] for the third loop of the
/// instance of that 2000 layer in the zeroth loop of the 1000 component.  If
/// that layer had a sublayer with ID 3000, it would still be in the same parent
/// container so this path would have no information about that layer hierarchy
/// relationship and its path would be something like [ { 1000, 0 }, {3000, 2 }
/// ].
struct PatchIndexPath {
 public:
  /// Constructors. The default constructor is necessary for the generated file
  /// pack/unpack.
  PatchIndexPath(void) = default;
  PatchIndexPath(const PatchID patchID, const LoopIndex loopIndex);
  PatchIndexPath(const PatchIndexPath& other); // copy constructor
  PatchIndexPath(PatchIndexPath&& other) noexcept; // move constructor
  PatchIndexPath& operator=(const PatchIndexPath& other); // copy assignment
  PatchIndexPath& operator=(PatchIndexPath&& other) noexcept; // move assignment
  ~PatchIndexPath(void) = default;

  /// Returns the legacy patch ID for compatibility with files that still use
  /// the patch identifier + loop index system.
  PatchID legacyPatchID(void) const;

  /// Returns the legacy loop index for compatibility with files that still use
  /// the patch identifier + loop index system.
  LoopIndex legacyLoopIndex(void) const;

  /// Returns the last PatchID in the path.
  PatchID lastPatchID(void) const;

  /// Returns the last LoopIndex in the path.
  LoopIndex lastLoopIndex(void) const;

  /// Appends a child patch to the existing PatchIndexPath and returns a new
  /// PatchIndexPath.
  PatchIndexPath child(const PatchID patchID, const LoopIndex loopIndex) const;

  /// Returns the parent of the current PatchIndexPath (e.g. the path except for
  /// the current patch + iteration) unless the current path only has one step,
  /// in which case it returns std::nullopt.
  std::optional<PatchIndexPath> parent(void) const;

  /// Returns a PatchIndexPath with the last loop index changed to the specified
  /// one.
  PatchIndexPath withLastLoopIndex(const LoopIndex loopIndex) const;

  /// Returns the depth of the path.
  size_t depth(void) const;

  /// Whether this is an empty path.
  bool empty(void) const;

  /// Enumerates the path from the root to the last element. Continues to
  /// enumerate as long as you return true.
  void enumerate(
      std::function<bool(
          const PatchID patchID,
          const LoopIndex loopIndex,
          const size_t depth)> eachFn) const;

  size_t hash() const;
  bool operator==(const PatchIndexPath& other) const;
  bool operator!=(const PatchIndexPath& other) const;
  bool operator<(const PatchIndexPath& other) const;

  /// Check if this PatchIndexPath has a parent matching potentialParent. This
  /// is equivalent to this.parent() == potentialParent
  bool isDirectChildOf(const PatchIndexPath& potentialParent) const;

  /// This is similar to ==, but it is useful when you don't want to compare the
  /// loop index
  bool matchesParentAndPatchID(
      const PatchIndexPath& potentialParent,
      const PatchID patchID) const;

  // We want to keep the underlying data private but flatbuffers needs to access
  // them for packing/unpacking so declare those functions as friends so that
  // they can access our private members.
  friend PatchIndexPath unpack(const PatchIndexPathF* object);
  friend dflatbuffers::Offset<PatchIndexPathF> pack(
      dflatbuffers::FlatBufferBuilder& _fbb,
      const PatchIndexPath& object);

  friend std::ostream& operator<<(std::ostream& os, const PatchIndexPath& p);
  friend std::string to_string(const PatchIndexPath& p);
#if PrintIndexPathAsHex
  friend std::string to_hexstring(const PatchIndexPath& p);
#endif

 private:
  /// The storage of elements. Can be stored on stack or heap.
  PatchIndexPathStorage storage_;
};

/// Returns an empty PatchIndexPath to use for the root of a evalation tree.
const PatchIndexPath& emptyPatchIndexPath(void);

/// Pretty printer for PatchIndexPath.
std::string to_string(const PatchIndexPath& p);

std::vector<std::string> split(
    const std::string& str,
    const std::string& delimiter);

/// Generate PatchIndexPath from string.
PatchIndexPath from_string(const std::string& str);

/// Pretty printer for PatchIndexPath.
std::ostream& operator<<(std::ostream& os, const PatchIndexPath& p);
} // namespace diamond::engine

namespace std {
template <>
struct hash<diamond::engine::PatchIndexPath> {
  size_t operator()(
      const diamond::engine::PatchIndexPath& patchIndexPath) const;
};
} // namespace std
