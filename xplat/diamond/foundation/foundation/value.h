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

#include <boost/variant/variant.hpp>
#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/ResourceReference.h>
#include <diamond/foundation/defs.h>
#include <diamond/foundation/layer_effects.h>
#include <diamond/foundation/path.h>
#include <diamond/foundation/text_attributes.h>
#include <diamond/foundation/type_classes.h>
#include <diamond/foundation/unstructured.h>
#include <folly/Traits.h>
#include <folly/container/F14Map-fwd.h>
#include <folly/container/F14Set-fwd.h>

namespace diamond::engine {
using DValueMap = folly::F14FastMap<ID, Value>;

/**
 The API for Value as follows:

 Constructors allow you to make a Value on demand from one of the diamond
 primitive type: Value(0.25) Value((FloatVec4){0, 1, 0}) Value("blah")

 You cannot initialize Value as such Value{.type = UNDEFINED}, etc due to a
 limitation in clang

 */
struct Value {
  // For internal use, please ignore. (unless you're working on Origami in which
  // case I think it's ok)
  using Resource = ResourceReference;

 private:
  // Boost variant only supports 20 types out of the box. You can compile it to
  // support more See
  // https://stackoverflow.com/questions/34702612/how-to-increase-the-number-of-types-that-can-handled-by-boostvariant
  // for reference For now it's easier to try and keep this list below 20,
  // Previously ModelID was removed because it's not used anywhere.
  // But we also moved all Resource ID types, to one Resource, freeing up some
  // extra space here for more important types and also simplifying the
  // management of this very similar types.

  boost::variant<
      Integer,
      Float,
      FloatVec2,
      FloatVec3,
      FloatVec4,
      Bool,
      Resource,
      std::shared_ptr<const Path>,
      std::shared_ptr<const Unstructured>,
      std::shared_ptr<const TextAttributes>,
      std::shared_ptr<const LayerEffects>,
      Dimension,
      DimensionVec2,
      Spacing,
      SpacingVec2,
      std::shared_ptr<const std::string>,
      std::shared_ptr<const PatchIndexPath>,
      std::shared_ptr<const RawData>,
      std::shared_ptr<const GradientColor>>
      repr;

  /// The port where this value was first written.
  PortID sourcePortID_ = IDInvalid;

  /// The last frame number on which this value was forced to be considered
  /// dirty.
  FrameNumber forcedDirtyOnFrameNumber_ = 0;

 public:
  Type type() const;

  Value(); // Value(0.0)
  Value(Integer v);
  Value(Bool v);
  Value(Float v);
  Value(const FloatVec2& v);
  Value(const FloatVec3& v);
  Value(const FloatVec4& v);
  Value(const std::string& s);
  Value(std::string&& s);
  Value(const Unstructured& s);
  Value(Unstructured&& s);
  Value(const Path& p);
  Value(Path&& p);
  Value(const std::shared_ptr<const Path>& p);
  Value(const PatchIndexPath& p);
  Value(PatchIndexPath&& p);
  Value(const std::shared_ptr<const PatchIndexPath>& p);
  explicit Value(const RawData& rd);
  explicit Value(RawData&& rd);
  explicit Value(const std::shared_ptr<const RawData>& rd);
  Value(const TextAttributes& ta);
  Value(const std::shared_ptr<const TextAttributes>& ta);
  Value(TextAttributes&& ta);
  Value(const LayerEffects& le);
  Value(const std::shared_ptr<const LayerEffects>& le);
  Value(LayerEffects&& le);
  Value(ID o, Type t);
  Value(const Dimension& dimension);
  Value(const DimensionVec2& dimensionVec2);
  Value(const Spacing& spacing);
  Value(const SpacingVec2& spacingVec2);
  Value(const GradientColor& gc);
  Value(GradientColor&& gc);
  Value(const std::shared_ptr<const GradientColor>& gc);

  // Can't deduce the type in the constructor on these, so they are static
  // methods
  static Value Image(ID o);
  static Value Video(ID o);
  static Value Sound(ID o);
  static Value DataFile(ID o);
  static Value Script(ID o);
  static Value Keyframes(ID o);
  static Value PhotoLibraryAsset(ID o);
  static Value SparkEffect(ID o);
  static Value LottieAnimation(ID o);
  static Value Model3D(ID o);

  // These return the default value for a given type
  static const Value& defaultValue(Type t);

  // These methods return a sane default value for the end of a transition
  // between values. For values that can't be transitioned this can just return
  // defaultValue(t)
  static const Value& endTransitionValue(Type t);

  // These methods always return something, the default if necessary
  operator Float() const;
  operator FloatVec2() const;
  operator FloatVec3() const;
  operator FloatVec4() const;
  operator Integer() const;
  operator Bool() const;
  operator ID() const;
  operator Path() const;
  operator PatchIndexPath() const;
  operator RawData() const;
  operator TextAttributes() const;
  operator LayerEffects() const;
  operator std::string() const;
  operator Dimension() const;
  operator DimensionVec2() const;
  operator Spacing() const;
  operator SpacingVec2() const;
  operator GradientColor() const;

  /// A structure that allows us to return a const reference to the underlying
  /// Unstructured value, if it is one, or make a copy if needed and refer to
  /// that copy, without the caller needing to know which happened.
  struct UnstructuredRefOrCopy {
    /// Construct from a copy.
    explicit UnstructuredRefOrCopy(Unstructured&& un)
        : copyStorage_(un), unstructured(*copyStorage_) {}

    /// Construct from a const reference.
    explicit UnstructuredRefOrCopy(const Unstructured& un) : unstructured(un) {}

    /// Whether this has a copy. Should only be used in tests.
    bool hasCopy(void) const {
      return copyStorage_.has_value();
    }

   private:
    // Storage for the Unstructured copy, if we need to make one
    // so we can have a reference to this and keep it in memory
    // while using it.
    const std::optional<const Unstructured> copyStorage_ = std::nullopt;

   public:
    // Either a reference to the underlying Unstructured value
    // or to the copy stored in copyStorage_.
    const Unstructured& unstructured;
  };

  /// Returns an UnstructuredRefOrCopy which will make a copy of the
  /// Unstructured if the underlying storage is not an Unstructured and will
  /// have a reference to either that or the actual underyling Unstructured to
  /// avoid a copy if possible. See: Value::asUnstructured() if you need a copy.
  UnstructuredRefOrCopy asUnstructuredRefOrCopy(void) const;

  Value asType(Type type) const;

  /// Returns the port where this value was first written.
  PortID sourcePortID(void) const;

  /// Sets the port where this value was first written if not already set (by
  /// where it was originally written).
  void setSourcePortIDIfNotSet(const PortID sourcePortID);

  /// Sets the port where this value was first written regardless of whether
  /// already set. You probably want to use the setSourcePortIDIfNotSet()
  /// version in most cases.
  void setSourcePortID(const PortID sourcePortID);

  /// The last frame number on which this value was forced to be considered
  /// dirty. For example, this is used to keep a pulse pulsing on consecutive
  /// frames.
  FrameNumber forcedDirtyOnFrameNumber(void) const;

  /// Sets the last frame number on which this value was forced to be considered
  /// dirty. For example, this is used to keep a pulse pulsing on consecutive
  /// frames.
  void setForcedDirtyOnFrameNumber(const FrameNumber frameNumber);

  /// Returns the set of resource identifiers referenced in this value.
  folly::F14FastSet<ID> referencedResourceIDs(void) const;

  /// Adds referenced resource identifiers to the provided set.
  void addReferencedResourceIDs(
      folly::F14FastSet<ID>& referencedResourceIDs) const;

  /// Call to get the hash for this value.
  size_t hash(void) const;

  bool operator==(const Value& v) const;
  bool operator!=(const Value& v) const;

  // More conveniences so you can pass in the type you intend
  Value(uint32_t v) : Value((Integer)v) {};
  Value(int32_t v) : Value((Integer)v) {};
  Value(const char* s) : Value(std::string(s)) {};

  friend std::string to_string(const Value& value);

 private:
  // Both of the methods below are private because you should always call
  // Value::asUnstructuredRefOrCopy() and grab the reference from it, which
  // will be the converted version if needed.

  /// Returns a copy of the value as Unstructured. This will convert between
  /// other types and Unstructured if the underlying type is not Unstructured.
  Unstructured asUnstructuredCopy() const;
  /// Returns a reference to the underlying Unstructured. This will not convert
  /// between other types and will return empty the underlying type is not
  /// Unstructured.
  const Unstructured& asUnstructuredRef() const;
};

std::string to_string(const Value& value);
std::ostream& operator<<(std::ostream& os, const Value& value);

const Value& nullValue();
} // namespace diamond::engine

namespace std {
template <>
struct hash<diamond::engine::Value> {
  size_t operator()(const diamond::engine::Value& value) const;
};
} // namespace std

namespace folly {
template <>
struct IsRelocatable<diamond::engine::Value> : std::true_type {};
} // namespace folly
