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

#include <cstdint>
#include <iosfwd>

#include <diamond/foundation/types_generated.h>
#include <diamond/utils/math.h>

#include <diamond/utils/hash.h>
#include <folly/io/IOBuf.h>

/*
 [Deprecated Types]
 - The MODEL type is deprecated and should not be used. We assert in various
 code paths if a MODEL value type is used.
*/

namespace diamond::engine {
// For types that support more complex interpolation, they can inherit from
// this. NOTE: We are avoiding virtual methods here to avoid adding vtable to
// all derived clases, since they are used in Value and increase the size of it
// dramatically (especally things like DimensionVec2 which contains two
// Dimensions resulting in 24 extra bytes for every Value.
template <class T>
struct CustomInterpolation {
  [[nodiscard]] T interpolate(const T& to, double progress) const {
    // If your build fails here, then you need to implement the interpolate
    // method in your derived class.
    return static_cast<T*>(this)->interpolate(to, progress);
  }
};

#pragma mark - Type Defines

// Looking for Type enum? Please refer to types.fbs

/// Whether the specified type is directly a resource type.
bool typeIsResource(const Type type);

/// Whether the specified type can reference resources, either because it is a
/// resource type or is Unstructured which can refer to them interally.
bool typeIsAbleToReferenceResources(const Type type);

// Here are their C definitions
using Float = double;
struct FloatVec2;
struct FloatVec3;
struct FloatVec4;
struct FloatMat4;
using Integer = int64_t;
using UInteger = uint64_t;
using SizeType = uint64_t;
using Bool = bool;
using ID = uint64_t;
using String = std::string;
using DeprecatedType = int64_t;

using FrameNumber = int64_t;

using PortID = uint64_t;
using PortTag = uint64_t;
using PatchID = uint64_t;
using WireRequestID = uint64_t;
using VariableID = uint64_t;

#pragma mark RawData

struct RawData {
 public:
  RawData() = default;
  explicit RawData(std::unique_ptr<folly::IOBuf> rawData);
  RawData(RawData&& other) noexcept; // move constructor
  RawData(const RawData& other); // copy constructor
  RawData& operator=(const RawData& other); // copy assignment
  RawData& operator=(RawData&& other) noexcept; // move assignment
  ~RawData() = default;

  bool operator==(const RawData& rhs) const;
  bool operator!=(const RawData& rhs) const;

  /// Appends the moved data from another RawData to this one. Use this
  /// over + or += when possible to avoid an extra copy of the RawData.
  void appendWithMove(RawData&& other);

  RawData& operator+=(const RawData& rhs);
  friend RawData operator+(const RawData& lhs, const RawData& rhs);

  std::string toString() const;

  const uint8_t* getData(void) const;

  size_t getLength(void) const;

  bool isEmpty() const;

  size_t hash(void) const;

 private:
  // NOTE: Mutable so that we can coalesce before returning data/length.
  mutable std::unique_ptr<folly::IOBuf> data_ = nullptr;
};

RawData operator+(const RawData& lhs, const RawData& rhs);

#pragma mark FloatVector Types

/**
 Generates operators so that you can do things like:

 FloatVec2 xy = {1.0f, 1.0f};
 xy += 2.0;   // == {3.0f, 3.0f};
 */
#define VEC2_OPERATOR_MUTATE(OPERATOR)                    \
  FloatVec2& operator OPERATOR## = (const Float& c) {     \
    x OPERATOR## = c;                                     \
    y OPERATOR## = c;                                     \
    return *this;                                         \
  };                                                      \
                                                          \
  FloatVec2& operator OPERATOR## = (const FloatVec2& v) { \
    x OPERATOR## = v.x;                                   \
    y OPERATOR## = v.y;                                   \
    return *this;                                         \
  };

#define VEC3_OPERATOR_MUTATE(OPERATOR)                    \
  FloatVec3& operator OPERATOR## = (const Float& c) {     \
    x OPERATOR## = c;                                     \
    y OPERATOR## = c;                                     \
    z OPERATOR## = c;                                     \
    return *this;                                         \
  };                                                      \
                                                          \
  FloatVec3& operator OPERATOR## = (const FloatVec3& v) { \
    x OPERATOR## = v.x;                                   \
    y OPERATOR## = v.y;                                   \
    z OPERATOR## = v.z;                                   \
    return *this;                                         \
  };

#define VEC4_OPERATOR_MUTATE(OPERATOR)                    \
  FloatVec4& operator OPERATOR## = (const Float& c) {     \
    x OPERATOR## = c;                                     \
    y OPERATOR## = c;                                     \
    z OPERATOR## = c;                                     \
    w OPERATOR## = c;                                     \
    return *this;                                         \
  };                                                      \
                                                          \
  FloatVec4& operator OPERATOR## = (const FloatVec4& v) { \
    x OPERATOR## = v.x;                                   \
    y OPERATOR## = v.y;                                   \
    z OPERATOR## = v.z;                                   \
    w OPERATOR## = v.w;                                   \
    return *this;                                         \
  };

struct FloatVec2 {
  Float x = 0.0;
  Float y = 0.0;

  VEC2_OPERATOR_MUTATE(+);
  VEC2_OPERATOR_MUTATE(-);
  VEC2_OPERATOR_MUTATE(/);
  VEC2_OPERATOR_MUTATE(*);

  inline bool operator==(const FloatVec2& rhs) const {
    return math::FloatsEqual(this->x, rhs.x) &&
        math::FloatsEqual(this->y, rhs.y);
  }

  inline bool operator!=(const FloatVec2& rhs) const {
    return !(*this == rhs);
  }

  static const FloatVec2 Zero() {
    return FloatVec2{};
  }

  // Point accessors
  inline Float xPos() const {
    return x;
  }

  inline Float yPos() const {
    return y;
  }

  // Size accessors
  inline Float width() const {
    return x;
  }

  inline Float height() const {
    return y;
  }

  inline Float valueForComponent(const size_t component) const {
    switch (component) {
      case 0:
        return x;
      case 1:
        return y;
      default:
        return 0;
    }
  }
};

extern const FloatVec2 FloatVec2Zero;
extern const FloatVec2 FloatVec2Ones;

using Point = struct FloatVec2;
using Size = struct FloatVec2;

extern const Point PointZero;
extern const Size SizeZero;

struct FloatVec3 {
  Float x = 0.0;
  Float y = 0.0;
  Float z = 0.0;

  VEC3_OPERATOR_MUTATE(+);
  VEC3_OPERATOR_MUTATE(-);
  VEC3_OPERATOR_MUTATE(/);
  VEC3_OPERATOR_MUTATE(*);

  FloatVec3& operator+=(const FloatVec2& vec2) {
    x += vec2.x;
    y += vec2.y;
    return *this;
  };

  FloatVec3& operator-=(const FloatVec2& vec2) {
    x -= vec2.x;
    y -= vec2.y;
    return *this;
  };

  inline bool operator==(const FloatVec3& rhs) const {
    return math::FloatsEqual(this->x, rhs.x) &&
        math::FloatsEqual(this->y, rhs.y) && math::FloatsEqual(this->z, rhs.z);
  }

  inline bool operator!=(const FloatVec3& rhs) const {
    return !(*this == rhs);
  }

  static const FloatVec3 Zero() {
    return FloatVec3{};
  }

  inline Float valueForComponent(const size_t component) const {
    switch (component) {
      case 0:
        return x;
      case 1:
        return y;
      case 2:
        return z;
      default:
        return 0;
    }
  }
};

extern const FloatVec3 FloatVec3Zero;
extern const FloatVec3 FloatVec3Ones;

struct FloatVec4 {
  Float x = 0.0;
  Float y = 0.0;
  Float z = 0.0;
  Float w = 0.0;

  VEC4_OPERATOR_MUTATE(+);
  VEC4_OPERATOR_MUTATE(-);
  VEC4_OPERATOR_MUTATE(/);
  VEC4_OPERATOR_MUTATE(*);

  inline bool operator==(const FloatVec4& rhs) const {
    return math::FloatsEqual(this->x, rhs.x) &&
        math::FloatsEqual(this->y, rhs.y) &&
        math::FloatsEqual(this->z, rhs.z) && math::FloatsEqual(this->w, rhs.w);
  }

  inline bool operator!=(const FloatVec4& rhs) const {
    return !(*this == rhs);
  }

  static const FloatVec4 Zero() {
    return FloatVec4{};
  }

  // Color accessors
  inline Float red() const {
    return x;
  }

  inline Float green() const {
    return y;
  }

  inline Float blue() const {
    return z;
  }

  inline Float alpha() const {
    return w;
  }

  // Rectangle accessors
  inline Float xPos() const {
    return x;
  }

  inline Float yPos() const {
    return y;
  }

  inline Float width() const {
    return z;
  }

  inline Float height() const {
    return w;
  }

  inline Point origin() const {
    return {x, y};
  }

  inline Size size() const {
    return {z, w};
  }

  inline Float valueForComponent(const size_t component) const {
    switch (component) {
      case 0:
        return x;
      case 1:
        return y;
      case 2:
        return z;
      case 3:
        return w;
      default:
        return 0;
    }
  }
};

extern const FloatVec4 FloatVec4Zero;
extern const FloatVec4 FloatVec4Ones;

#pragma mark - Dimension Types

// These operators are needed for dimension math
#define DIMENSION_OPERATOR_MUTATE(OPERATOR)               \
  Dimension& operator OPERATOR## = (const Float& c) {     \
    value = asScalar() OPERATOR c;                        \
    type = DimensionType::FIXED;                          \
    return *this;                                         \
  };                                                      \
  Dimension& operator OPERATOR## = (const Dimension& c) { \
    value = asScalar() OPERATOR c.asScalar();             \
    type = DimensionType::FIXED;                          \
    return *this;                                         \
  };

#define DIMENSION_VEC2_OPERATOR_MUTATE(OPERATOR)                  \
  DimensionVec2& operator OPERATOR## = (const Float& c) {         \
    x OPERATOR## = c;                                             \
    y OPERATOR## = c;                                             \
    return *this;                                                 \
  };                                                              \
  DimensionVec2& operator OPERATOR## = (const DimensionVec2& c) { \
    x OPERATOR## = c.x;                                           \
    y OPERATOR## = c.y;                                           \
    return *this;                                                 \
  };

// A smarter value type to represent sizing. This struct represents a single
// axis so we can support Size Unpack and there is a DimensionVec2 for the size
// port
struct Dimension : public CustomInterpolation<Dimension> {
  Dimension() : type(DimensionType::FIXED), value(0) {}

  Dimension(DimensionType type, Float value) : type(type), value(value) {}

  ~Dimension() = default;

  DimensionType type = DimensionType::FIXED;
  // Only applies when DimensionType is DimensionType::FIXED or
  // DimensionType::PERCENTAGE.
  Float value = 0;

  inline Float asScalar() const {
    return (isFixed() || type == DimensionType::PERCENTAGE) ? value : 0;
  }

  inline Float asPercentageToOneHundred() const {
    return type == DimensionType::PERCENTAGE ? value * 100 : 0;
  }

  inline bool asBool() const {
    return isFixed() ? !math::FloatIsZero(value) : false;
  }

  inline bool operator==(const Dimension& rhs) const {
    return type == rhs.type && math::FloatsEqual(value, rhs.value);
  }

  inline bool operator!=(const Dimension& rhs) const {
    return !(*this == rhs);
  }

  inline bool isAuto() const {
    return type == DimensionType::AUTO;
  }

  inline bool isFixed() const {
    return type == DimensionType::FIXED;
  }

  Dimension interpolate(const Dimension& to, double progress) const {
    // If we are going from FIXED -> FIXED or PERCENTAGE -> PERCENTAGE then
    // special case animate based on progress.
    if (isFixed() && to.isFixed()) {
      return {DimensionType::FIXED, value + (to.value - value) * progress};
    } else if (
        type == DimensionType::PERCENTAGE &&
        to.type == DimensionType::PERCENTAGE) {
      return {DimensionType::PERCENTAGE, value + (to.value - value) * progress};
    }

    // If we are over 0.5 then return the to type, or else our type
    DimensionType newType = type;
    Float newValue = value;
    if (progress >= 0.5) {
      newType = to.type;
      newValue = to.value;
    }
    return {newType, newValue};
  };

  DIMENSION_OPERATOR_MUTATE(+);
  DIMENSION_OPERATOR_MUTATE(-);
  DIMENSION_OPERATOR_MUTATE(/);
  DIMENSION_OPERATOR_MUTATE(*);
};

// Represents a dimension in multiple axis
struct DimensionVec2 : public CustomInterpolation<DimensionVec2> {
  DimensionVec2()
      : x(Dimension(DimensionType::FIXED, 0)),
        y(Dimension(DimensionType::FIXED, 0)) {}

  DimensionVec2(Dimension dimensionX, Dimension dimensionY)
      : x(std::move(dimensionX)), y(std::move(dimensionY)) {}

  ~DimensionVec2() = default;

  // These methods are to help compatability from FloatVec2 being convertable to
  // numbers/floats
  inline FloatVec2 asFloatVec2() const {
    return {x.asScalar(), y.asScalar()};
  }

  // These only apply to the first axis
  inline Float asScalar() const {
    return x.asScalar();
  }

  inline bool asBool() const {
    return x.asBool();
  }

  /// Only considered fixed if both x and y are fixed.
  inline bool isFixed() const {
    return x.isFixed() && y.isFixed();
  }

  inline bool operator==(const DimensionVec2& rhs) const {
    // x and y are Dimension type, so == equality is okay.
    return x == rhs.x && y == rhs.y;
  }

  inline bool operator!=(const DimensionVec2& rhs) const {
    return !(*this == rhs);
  }

  DimensionVec2 interpolate(const DimensionVec2& to, double progress) const {
    return DimensionVec2(
        x.interpolate(to.x, progress), y.interpolate(to.y, progress));
  };

  Dimension x = Dimension(DimensionType::FIXED, 0);
  Dimension y = Dimension(DimensionType::FIXED, 0);

  DIMENSION_VEC2_OPERATOR_MUTATE(+);
  DIMENSION_VEC2_OPERATOR_MUTATE(-);
  DIMENSION_VEC2_OPERATOR_MUTATE(/);
  DIMENSION_VEC2_OPERATOR_MUTATE(*);
};

static inline Float
stringToFloat(const std::string& s, bool acceptPercentage, bool* isPercentage) {
  char* pEnd = nullptr;
  Float floatValue = std::strtod(s.c_str(), &pEnd);

  if (pEnd != s) {
    if (*pEnd == '\0') {
      return floatValue;
    }

    if (acceptPercentage) {
      const auto lastChar = s.back();
      bool foundPercentage = (*pEnd == lastChar && lastChar == '%');

      if (isPercentage) {
        *isPercentage = foundPercentage;
      }

      if (foundPercentage) {
        return floatValue / 100.0;
      }
    }
  }
  return s.length() ? 1 : 0;
}

static inline Dimension DimensionMakePercentage(Float value) {
  return Dimension(DimensionType::PERCENTAGE, value);
};

// We define helper methods to create these structs because the compiler gets
// confused when unboxing Value. Even with static_cast there are still cases
// where the compiler thinks Value should be cast to a Float or a FloatVec2 and
// call the constructors of Dimension/DimensionVec2. For now this is the easiest
// way around it.
static inline Dimension DimensionMake(Float value) {
  return Dimension(DimensionType::FIXED, value);
};

static inline Dimension DimensionMakePercent(Float value) {
  return Dimension(DimensionType::PERCENTAGE, value);
};

static inline Dimension DimensionMake(String value) {
  bool isPercentage = false;
  Float floatValue = stringToFloat(value, true, &isPercentage);

  if (isPercentage) {
    return DimensionMakePercentage(floatValue);
  }

  return DimensionMake(floatValue);
};

static inline Dimension DimensionMakeAuto() {
  return Dimension(DimensionType::AUTO, 0);
};

static inline Dimension DimensionMakeGrow() {
  return Dimension(DimensionType::GROW, 0);
};

static inline DimensionVec2 DimensionVec2Make(FloatVec2 fixedSize) {
  return DimensionVec2(DimensionMake(fixedSize.x), DimensionMake(fixedSize.y));
};

static inline DimensionVec2 DimensionVec2MakeAuto() {
  return DimensionVec2(DimensionMakeAuto(), DimensionMakeAuto());
};

#pragma mark - Spacing Types

// These operators are needed for dimension math
#define SPACING_OPERATOR_MUTATE(OPERATOR)             \
  Spacing& operator OPERATOR## = (const Float& c) {   \
    value = asScalar() OPERATOR c;                    \
    type = SpacingType::FIXED;                        \
    return *this;                                     \
  };                                                  \
  Spacing& operator OPERATOR## = (const Spacing& c) { \
    value = asScalar() OPERATOR c.asScalar();         \
    type = SpacingType::FIXED;                        \
    return *this;                                     \
  };

#define SPACING_VEC2_OPERATOR_MUTATE(OPERATOR)                \
  SpacingVec2& operator OPERATOR## = (const Float& c) {       \
    x OPERATOR## = c;                                         \
    y OPERATOR## = c;                                         \
    return *this;                                             \
  };                                                          \
  SpacingVec2& operator OPERATOR## = (const SpacingVec2& c) { \
    x OPERATOR## = c.x;                                       \
    y OPERATOR## = c.y;                                       \
    return *this;                                             \
  };

struct Spacing : public CustomInterpolation<Spacing> {
  Spacing() : type(SpacingType::FIXED), value(0) {}

  Spacing(SpacingType type, Float value) : type(type), value(value) {}

  ~Spacing() = default;

  SpacingType type = SpacingType::FIXED;
  // Only applies when SpacingType is SpacingType::FIXED.
  Float value = 0;

  inline Float asScalar() const {
    return type == SpacingType::FIXED ? value : 0;
  }

  inline bool asBool() const {
    return type == SpacingType::FIXED ? !math::FloatIsZero(value) : false;
  }

  inline bool operator==(const Spacing& rhs) const {
    return type == rhs.type && math::FloatsEqual(value, rhs.value);
  }

  inline bool operator!=(const Spacing& rhs) const {
    return !(*this == rhs);
  }

  Spacing interpolate(const Spacing& to, double progress) const {
    // If we are going from FIXED -> FIXED then special case animate based on
    // progress
    if (type == SpacingType::FIXED && to.type == SpacingType::FIXED) {
      return Spacing(SpacingType::FIXED, value + (to.value - value) * progress);
    }

    // If we are over 0.5 then return the to type, or else our type
    SpacingType newType = type;
    Float newValue = value;
    if (progress >= 0.5) {
      newType = to.type;
      newValue = to.value;
    }
    return Spacing(newType, newValue);
  };

  SPACING_OPERATOR_MUTATE(+);
  SPACING_OPERATOR_MUTATE(-);
  SPACING_OPERATOR_MUTATE(/);
  SPACING_OPERATOR_MUTATE(*);
};

// Represents a dimension in multiple axis
struct SpacingVec2 : public CustomInterpolation<SpacingVec2> {
  SpacingVec2() : x(Spacing()), y(Spacing()) {}

  SpacingVec2(Spacing spacingX, Spacing spacingY)
      : x(std::move(spacingX)), y(std::move(spacingY)) {}

  ~SpacingVec2() = default;

  // These methods are to help compatability from FloatVec2 being convertable to
  // numbers/floats
  inline FloatVec2 asFloatVec2() const {
    return {x.asScalar(), y.asScalar()};
  }

  // These only apply to the first axis
  inline Float asScalar() const {
    return x.asScalar();
  }

  inline bool asBool() const {
    return x.asBool();
  }

  inline bool operator==(const SpacingVec2& rhs) const {
    // x and y are Spacing type, so == equality is okay.
    return x == rhs.x && y == rhs.y;
  }

  inline bool operator!=(const SpacingVec2& rhs) const {
    return !(*this == rhs);
  }

  SpacingVec2 interpolate(const SpacingVec2& to, double progress) const {
    return SpacingVec2(
        x.interpolate(to.x, progress), y.interpolate(to.y, progress));
  };

  SPACING_VEC2_OPERATOR_MUTATE(+);
  SPACING_VEC2_OPERATOR_MUTATE(-);
  SPACING_VEC2_OPERATOR_MUTATE(/);
  SPACING_VEC2_OPERATOR_MUTATE(*);

  Spacing x = Spacing(SpacingType::FIXED, 0);
  Spacing y = Spacing(SpacingType::FIXED, 0);
};

// We define helper methods to create these structs because the compiler gets
// confused when unboxing Value. Even with static_cast there are still cases
// where the compiler thinks Value should be cast to a Float or a FloatVec2 and
// call the constructors of Spacing/SpacingVec2. For now this is the easiest way
// around it.
static inline Spacing SpacingMake(Float value) {
  return Spacing(SpacingType::FIXED, value);
};

static inline SpacingVec2 SpacingVec2Make(FloatVec2 fixedSize) {
  return SpacingVec2(SpacingMake(fixedSize.x), SpacingMake(fixedSize.y));
};

static inline SpacingVec2 SpacingVec2Make(Float x, Float y) {
  return SpacingVec2(SpacingMake(x), SpacingMake(y));
};

#pragma mark - Position Types

// Simple struct to hold info from 2 ports. Position and PositionType. In the
// engine we calculate this struct before making decisions about layout and
// positioning
struct Position {
  Position() : type(PositionType::ABSOLUTE) {}

  explicit Position(const FloatVec3& position)
      : type(PositionType::ABSOLUTE), absolutePosition(position) {}

  Position(PositionType type, const FloatVec3& position)
      : type(type), absolutePosition(position) {}

  ~Position() = default;

  inline bool operator==(const Position& rhs) const {
    // absolutePosition is a FloatVec3 type, so == equality is okay.
    return this->type == rhs.type &&
        this->absolutePosition == rhs.absolutePosition;
  }

  inline bool operator!=(const Position& rhs) const {
    return !(*this == rhs);
  }

  FloatVec3 calculatedPosition() const {
    bool absolute = this->type == PositionType::ABSOLUTE;
    Float x = absolute ? this->absolutePosition.x : 0;
    Float y = absolute ? this->absolutePosition.y : 0;
    return {x, y, this->absolutePosition.z};
  }

  PositionType type;

 private:
  // X and Y should only apply when PositionType is PositionType::ABSOLUTE
  // The z value is always applicable
  FloatVec3 absolutePosition;
};

#pragma mark - Complementary types

using Rectangle = struct FloatVec4;
using Color = struct FloatVec4;

extern const Rectangle RectangleZero;
extern const Color ColorZero;

static inline Point dePointMake(const Float x, const Float y) {
  return {
      .x = x,
      .y = y,
  };
}

static inline Size deSizeMake(const Float width, const Float height) {
  return {
      .x = width,
      .y = height,
  };
}

static inline Rectangle deRectangleMake(const Point& origin, const Size& size) {
  return {
      .x = origin.xPos(),
      .y = origin.yPos(),
      .z = size.width(),
      .w = size.height()};
}

static inline Rectangle deRectangleMake(
    const Float x,
    const Float y,
    const Float width,
    const Float height) {
  return {.x = x, .y = y, .z = width, .w = height};
}

static inline Color
deColorMake(const Float r, const Float g, const Float b, const Float a) {
  return {.x = r, .y = g, .z = b, .w = a};
}

struct FloatMat4 {
  Float m[16];

  static FloatMat4 MakeFromComponents(
      const FloatVec3& rotationDegrees,
      const FloatVec3& translation,
      const FloatVec3& scale,
      const Float perspective);

  FloatMat4 invert() const;

  FloatMat4 multiplyBy(const FloatMat4& b) const;

  FloatVec3 applyTo(const FloatVec3& p) const;

  Rectangle applyTo(const Rectangle& r) const;

  /*
   This is equivalent to `this = Mat4FromTranslate(t).multiply(this)`
   */
  inline void translateBy(FloatVec3 t) {
    m[12] = m[0] * t.x + m[4] * t.y + m[8] * t.z + m[12];
    m[13] = m[1] * t.x + m[5] * t.y + m[9] * t.z + m[13];
    m[14] = m[2] * t.x + m[6] * t.y + m[10] * t.z + m[14];
    m[15] = m[3] * t.x + m[7] * t.y + m[11] * t.z + m[15];
  }

  /*
   This is equivalent to `this = this.multiply(Mat4FromTranslate(t))`
   */
  inline void addTranslation(FloatVec3 t) {
    m[12] += t.x;
    m[13] += t.y;
    m[14] += t.z;
  }

  inline bool operator==(const FloatMat4& rhs) const {
    return math::FloatsEqual(this->m[0], rhs.m[0]) &&
        math::FloatsEqual(this->m[1], rhs.m[1]) &&
        math::FloatsEqual(this->m[2], rhs.m[2]) &&
        math::FloatsEqual(this->m[3], rhs.m[3]) &&
        math::FloatsEqual(this->m[4], rhs.m[4]) &&
        math::FloatsEqual(this->m[5], rhs.m[5]) &&
        math::FloatsEqual(this->m[6], rhs.m[6]) &&
        math::FloatsEqual(this->m[7], rhs.m[7]) &&
        math::FloatsEqual(this->m[8], rhs.m[8]) &&
        math::FloatsEqual(this->m[9], rhs.m[9]) &&
        math::FloatsEqual(this->m[10], rhs.m[10]) &&
        math::FloatsEqual(this->m[11], rhs.m[11]) &&
        math::FloatsEqual(this->m[12], rhs.m[12]) &&
        math::FloatsEqual(this->m[13], rhs.m[13]) &&
        math::FloatsEqual(this->m[14], rhs.m[14]) &&
        math::FloatsEqual(this->m[15], rhs.m[15]);
  }

  inline bool operator!=(const FloatMat4& rhs) const {
    return !(*this == rhs);
  }
};

#pragma mark GradientColor

struct Unstructured;

struct GradientStop {
  Float position = 0.0;
  Color color = ColorZero;

  inline bool operator==(const GradientStop& rhs) const {
    return this->position == rhs.position && this->color == rhs.color;
  }

  inline bool operator!=(const GradientStop& rhs) const {
    return !(*this == rhs);
  }

  static const GradientStop Zero() {
    return GradientStop{0.0, ColorZero};
  }
};

// These operators are needed for color math
#define GRADIENT_COLOR_OPERATOR_MUTATE(OPERATOR)                              \
  GradientColor& operator OPERATOR## = (const Float& c) {                     \
    for (auto& stop : gradientStops) {                                        \
      stop.color.x OPERATOR## = c;                                            \
      stop.color.y OPERATOR## = c;                                            \
      stop.color.z OPERATOR## = c;                                            \
      stop.color.w OPERATOR## = c;                                            \
    }                                                                         \
    return *this;                                                             \
  };                                                                          \
  GradientColor& operator OPERATOR## = (const GradientColor& other) {         \
    if (gradientStops.size() == other.gradientStops.size()) {                 \
      for (size_t i = 0; i < gradientStops.size(); ++i) {                     \
        gradientStops[i].color.x OPERATOR## = other.gradientStops[i].color.x; \
        gradientStops[i].color.y OPERATOR## = other.gradientStops[i].color.y; \
        gradientStops[i].color.z OPERATOR## = other.gradientStops[i].color.z; \
        gradientStops[i].color.w OPERATOR## = other.gradientStops[i].color.w; \
      }                                                                       \
    }                                                                         \
    return *this;                                                             \
  };

struct GradientColor : public CustomInterpolation<GradientColor> {
  std::vector<GradientStop> gradientStops{};
  GradientColorType type{GradientColorType::NONE};
  Point startPosition = PointZero;
  Point endPosition = {1.0, 1.0};
  Float ratio = 1.0f; // Radial gradient axis ratio (1.0 = circle)

  // Default constructor
  GradientColor() = default;

  // Single color
  explicit GradientColor(const Color& color);

  // Multi-color gradient with default start and end positions
  GradientColor(
      const std::vector<GradientStop>& colors,
      GradientColorType type);

  // Multi-color gradient with specified start and end positions
  GradientColor(
      const std::vector<GradientStop>& colors,
      GradientColorType type,
      const Point& startPosition,
      const Point& endPosition);

  // Multi-color gradient with specified start/end positions and ratio
  GradientColor(
      const std::vector<GradientStop>& colors,
      GradientColorType type,
      const Point& startPosition,
      const Point& endPosition,
      Float ratio);

  Color getFirstColor() const;

  // Provides access to anchor points for multi-color gradient
  Point getStartPosition() const;

  Point getEndPosition() const;

  bool isEmpty() const;

  static GradientColor fromUnstructured(const Unstructured& u);

  GradientColor interpolate(const GradientColor& to, double progress) const;

  inline bool operator==(const GradientColor& rhs) const {
    return this->gradientStops == rhs.gradientStops && this->type == rhs.type &&
        this->startPosition == rhs.startPosition &&
        this->endPosition == rhs.endPosition && this->ratio == rhs.ratio;
  }

  inline bool operator!=(const GradientColor& rhs) const {
    return !(*this == rhs);
  }

  GRADIENT_COLOR_OPERATOR_MUTATE(+);
  GRADIENT_COLOR_OPERATOR_MUTATE(-);
  GRADIENT_COLOR_OPERATOR_MUTATE(/);
  GRADIENT_COLOR_OPERATOR_MUTATE(*);
};

#pragma mark - Converting Diamond Type To C++ type

// If you have a type you can get the Type:: with this macro DiamondType<Type>()
// -> Type::TYPE
template <typename T>
Type DiamondType();

// If you have a Type::, get the value primitive to use with it
// CppType<Type::FLOAT>::type -> Float, etc.
template <Type T>
struct CppType {};

template <>
struct CppType<Type::FLOAT> {
  using type = Float;
};
template <>
struct CppType<Type::VEC2> {
  using type = FloatVec2;
};
template <>
struct CppType<Type::VEC3> {
  using type = FloatVec3;
};
template <>
struct CppType<Type::VEC4> {
  using type = FloatVec4;
};
template <>
struct CppType<Type::BOOLEAN> {
  using type = Bool;
};
template <>
struct CppType<Type::INTEGER> {
  using type = Integer;
};
template <>
struct CppType<Type::IMAGE> {
  using type = ID;
};
template <>
struct CppType<Type::VIDEO> {
  using type = ID;
};
template <>
struct CppType<Type::SOUND> {
  using type = ID;
};
template <>
struct CppType<Type::DATAFILE> {
  using type = ID;
};
template <>
struct CppType<Type::SCRIPT> {
  using type = ID;
};
template <>
struct CppType<Type::KEYFRAMES> {
  using type = ID;
};
template <>
struct CppType<Type::PHOTO_LIBRARY_ASSET> {
  using type = ID;
};
template <>
struct CppType<Type::SPARK_EFFECT> {
  using type = ID;
};
template <>
struct CppType<Type::LOTTIE_ANIMATION> {
  using type = ID;
};
template <>
struct CppType<Type::MODEL_3D> {
  using type = ID;
};
struct Path;
template <>
struct CppType<Type::PATH> {
  using type = Path;
};
template <>
struct CppType<Type::STRING> {
  using type = String;
};
struct Unstructured;
template <>
struct CppType<Type::UNSTRUCTURED> {
  using type = Unstructured;
};
template <>
struct CppType<Type::DIMENSION> {
  using type = Dimension;
};
template <>
struct CppType<Type::DIMENSION_VEC2> {
  using type = DimensionVec2;
};
struct TextAttributes;
template <>
struct CppType<Type::TEXT_ATTRIBUTES> {
  using type = TextAttributes;
};
template <>
struct CppType<Type::SPACING> {
  using type = Spacing;
};
template <>
struct CppType<Type::SPACING_VEC2> {
  using type = SpacingVec2;
};
struct LayerEffects;
template <>
struct CppType<Type::LAYER_EFFECTS> {
  using type = LayerEffects;
};
struct PatchIndexPath;
template <>
struct CppType<Type::PATCH_INDEX_PATH> {
  using type = PatchIndexPath;
};
struct RawData;
template <>
struct CppType<Type::RAW_DATA> {
  using type = RawData;
};
struct GradientColor;
template <>
struct CppType<Type::COLOR> {
  using type = GradientColor;
};
} // namespace diamond::engine

namespace std {
template <>
struct hash<diamond::engine::FloatVec2> {
  size_t operator()(const diamond::engine::FloatVec2& floatVec2) const;
};
template <>
struct hash<diamond::engine::FloatVec3> {
  size_t operator()(const diamond::engine::FloatVec3& floatVec3) const;
};
template <>
struct hash<diamond::engine::FloatVec4> {
  size_t operator()(const diamond::engine::FloatVec4& floatVec4) const;
};
template <>
struct hash<diamond::engine::FloatMat4> {
  size_t operator()(const diamond::engine::FloatMat4& floatMat4) const;
};
template <>
struct hash<diamond::engine::Dimension> {
  size_t operator()(const diamond::engine::Dimension& dimension) const;
};
template <>
struct hash<diamond::engine::DimensionVec2> {
  size_t operator()(const diamond::engine::DimensionVec2& dimensionVec2) const;
};
template <>
struct hash<diamond::engine::Spacing> {
  size_t operator()(const diamond::engine::Spacing& spacing) const;
};
template <>
struct hash<diamond::engine::SpacingVec2> {
  size_t operator()(const diamond::engine::SpacingVec2& spacingVec2) const;
};
template <>
struct hash<diamond::engine::RawData> {
  size_t operator()(const diamond::engine::RawData& rawData) const;
};
template <>
struct hash<diamond::engine::GradientStop> {
  size_t operator()(const diamond::engine::GradientStop& gradientStop) const;
};
template <>
struct hash<diamond::engine::GradientColor> {
  size_t operator()(const diamond::engine::GradientColor& gradientColor) const;
};
} // namespace std
