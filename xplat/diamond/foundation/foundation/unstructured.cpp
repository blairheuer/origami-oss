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

#include "unstructured.h"

#include <boost/algorithm/string.hpp>
#include <diamond/foundation/dconversion.h>
#include <diamond/foundation/value.h>
#include <diamond/utils/hash.h>
#include <diamond/utils/string.h>

namespace diamond::engine {
Unstructured::Unstructured() : repr(nullptr) {};

Unstructured::Unstructured(const Value& value) {
  const auto uu = value.asUnstructuredRefOrCopy();
  const auto& other = uu.unstructured;

  switch (other.type()) {
    case Type::UNDEFINED:
      repr = nullptr;
      break;
    case Type::MAP:
      repr = other.asMap();
      break;
    case Type::ARRAY:
      repr = other.asArray();
      break;
    case Type::FLOAT:
      repr = other.asFloat();
      break;
    case Type::BOOLEAN:
      repr = other.asBool();
      break;
    case Type::INTEGER:
      repr = other.asInteger();
      break;
    case Type::ID:
      repr = other.asId();
      break;
    case Type::STRING:
      repr = other.asString();
      break;
    case Type::RESOURCE_REFERENCE:
      repr = other.asResource();
      break;
  }
}

Unstructured::Unstructured(const Map& map) : repr(map) {}

Unstructured::Unstructured(Map&& map) : repr(std::move(map)) {}

Unstructured::Unstructured(const Array& array) : repr(array) {}

Unstructured::Unstructured(Array&& array) : repr(std::move(array)) {}

Unstructured::Unstructured(const std::string& s) : repr(s) {}

Unstructured::Unstructured(std::string&& s) : repr(std::move(s)) {}

Unstructured::Unstructured(const Resource& ur) : repr(ur) {}

Unstructured::Unstructured(const char* s) : Unstructured(std::string(s)) {};

Unstructured::Unstructured(const Bool b) : repr(b) {}

Unstructured::Unstructured(const Integer i) : repr(i) {}

Unstructured::Unstructured(const Float f) : repr(f) {}

Unstructured::Unstructured(const ID i) : repr(i) {}

Unstructured::Unstructured(const FloatVec2& fv)
    : repr(
          Unstructured::Map{
              {"X", fv.x},
              {"Y", fv.y},
          }) {}

Unstructured::Unstructured(const FloatVec3& fv)
    : repr(
          Unstructured::Map{
              {"X", fv.x},
              {"Y", fv.y},
              {"Z", fv.z},
          }) {}

Unstructured::Unstructured(const FloatVec4& fv)
    : repr(
          Unstructured::Map{
              {"X", fv.x},
              {"Y", fv.y},
              {"Z", fv.z},
              {"W", fv.w},
          }) {}

Unstructured::Unstructured(const GradientColor& gc)
    : repr(
          Unstructured::Map{
              {"X", gc.getFirstColor().x},
              {"Y", gc.getFirstColor().y},
              {"Z", gc.getFirstColor().z},
              {"W", gc.getFirstColor().w},
          }) {}

const Unstructured& Unstructured::empty() {
  static const Unstructured u{};
  return u;
}

bool Unstructured::operator==(const Unstructured& other) const {
  return repr == other.repr;
}

bool Unstructured::operator!=(const Unstructured& other) const {
  return !(*this == other);
}

namespace {
struct GetTypeVisitor : public boost::static_visitor<Unstructured::Type> {
  Unstructured::Type operator()(const std::nullptr_t) const {
    return Unstructured::Type::UNDEFINED;
  }

  Unstructured::Type operator()(const Unstructured::Map&) const {
    return Unstructured::Type::MAP;
  }

  Unstructured::Type operator()(const Unstructured::Array&) const {
    return Unstructured::Type::ARRAY;
  }

  Unstructured::Type operator()(const Float) const {
    return Unstructured::Type::FLOAT;
  }

  Unstructured::Type operator()(const Integer) const {
    return Unstructured::Type::INTEGER;
  }

  Unstructured::Type operator()(const Bool) const {
    return Unstructured::Type::BOOLEAN;
  }

  Unstructured::Type operator()(const ID) const {
    return Unstructured::Type::ID;
  }

  Unstructured::Type operator()(const std::string&) const {
    return Unstructured::Type::STRING;
  }

  Unstructured::Type operator()(const Unstructured::Resource&) const {
    return Unstructured::Type::RESOURCE_REFERENCE;
  }
};
} // namespace

bool Unstructured::operator>(const Unstructured& other) const {
  return (*this != other) && !(*this < other);
}

bool Unstructured::operator<(const Unstructured& other) const {
  Unstructured::Type reprType = type();
  switch (reprType) {
    case Unstructured::Type::FLOAT:
      return (asFloat() < other.asFloat());
    case Unstructured::Type::INTEGER:
      return (asInteger() < other.asInteger());
    case Unstructured::Type::BOOLEAN:
      return (asBool() < other.asBool());
    case Unstructured::Type::STRING:
      return (asString() < other.asString());
    case Unstructured::Type::ID:
      return (asId() < other.asId());
    case Unstructured::Type::RESOURCE_REFERENCE:
      return (asResource() < other.asResource());
    default:
      return false;
  }
}

bool Unstructured::operator<=(const Unstructured& other) const {
  return (*this == other) || (*this < other);
}

bool Unstructured::operator>=(const Unstructured& other) const {
  return (*this == other) || (*this > other);
}

Unstructured::Type Unstructured::type() const {
  return boost::apply_visitor(GetTypeVisitor(), repr);
}

#pragma mark - Map

const Unstructured::Map& Unstructured::emptyMap() {
  static const Unstructured::Map m{};
  return m;
}

namespace {
struct AsMapVisitor : public boost::static_visitor<const Unstructured::Map&> {
  // If it really is a map, return it.
  const Unstructured::Map& operator()(const Unstructured::Map& op) const {
    return op;
  }

  // Default behavior: return empty map.
  template <typename T>
  const Unstructured::Map& operator()(const T&) const {
    return Unstructured::emptyMap();
  }
};
} // namespace

const Unstructured::Map& Unstructured::asMap() const {
  return boost::apply_visitor(AsMapVisitor(), repr);
}

#pragma mark - Array

const Unstructured::Array& Unstructured::emptyArray() {
  static const Unstructured::Array a{};
  return a;
}

namespace {
struct AsArrayVisitor
    : public boost::static_visitor<const Unstructured::Array&> {
  const Unstructured::Array& operator()(const Unstructured::Array& arr) const {
    return arr;
  }

  // Default behavior: return empty array.
  template <typename T>
  const Unstructured::Array& operator()(const T&) const {
    return Unstructured::emptyArray();
  }
};
} // namespace

const Unstructured::Array& Unstructured::asArray() const {
  return boost::apply_visitor(AsArrayVisitor(), repr);
}

namespace {
struct AsIntegerVisitor : public boost::static_visitor<Integer> {
  Integer operator()(const Float f) const {
    return f;
  }

  Integer operator()(const Integer i) const {
    return i;
  }

  Integer operator()(const Bool b) const {
    return b ? 1 : 0;
  }

  // An ID isn't necessarily a valid integer, so make sure it's not allowed.
  Integer operator()(const ID) const {
    return 0;
  }

  Integer operator()(const std::string& s) const {
    return conversion::stringToInteger(s);
  }

  template <typename T>
  Integer operator()(const T&) const {
    return 0;
  }
};
} // namespace

Integer Unstructured::asInteger() const {
  return boost::apply_visitor(AsIntegerVisitor(), repr);
};

namespace {
struct AsFloatVisitor : public boost::static_visitor<Float> {
  Float operator()(const Float f) const {
    return f;
  }

  Float operator()(const Integer i) const {
    return i;
  }

  Float operator()(const Bool b) const {
    return b ? 1. : 0.;
  }

  // An ID isn't necessarily a valid float, so make sure it's not allowed.
  Float operator()(const ID) const {
    return 0.;
  }

  Float operator()(const std::string& s) const {
    return conversion::stringToFloat(s);
  }

  template <typename T>
  Float operator()(const T&) const {
    return 0.;
  }
};
} // namespace

Float Unstructured::asFloat() const {
  return boost::apply_visitor(AsFloatVisitor(), repr);
};

namespace {
struct AsBoolVisitor : public boost::static_visitor<Bool> {
  Bool operator()(const Bool b) const {
    return b;
  }

  Bool operator()(const Unstructured::Map&) const {
    return true;
  }

  Bool operator()(const Unstructured::Array&) const {
    return true;
  }

  Bool operator()(const std::string& o) const {
    return o.length() > 0;
  }

  Bool operator()(const Integer i) const {
    return i != 0;
  }

  Bool operator()(const Float f) const {
    return f != 0;
  }

  Bool operator()(const ID i) const {
    return i != IDInvalid;
  }

  template <typename T>
  Bool operator()(const T&) const {
    return false;
  }
};
} // namespace

Bool Unstructured::asBool() const {
  return boost::apply_visitor(AsBoolVisitor(), repr);
};

#pragma mark - AsIdentifier

namespace {
struct AsIdentifierVisitor : public boost::static_visitor<ID> {
  ID operator()(const Float f) const {
    return f;
  }

  ID operator()(const Integer i) const {
    return i;
  }

  ID operator()(const Bool) const {
    // NOTE: Bool use to map to integer 0/1, so technically this could return
    // (b ? 1 : 0) to be aligned, but mapping a bool to an ID is silly, so this
    // is not persisted to let things break that depend on it.
    return IDInvalid;
  }

  ID operator()(const ID i) const {
    return i;
  }

  ID operator()(const Unstructured::Resource& ur) const {
    return ur.identifier;
  }

  template <typename T>
  ID operator()(const T&) const {
    return IDInvalid;
  }
};
} // namespace

ID Unstructured::asId() const {
  return boost::apply_visitor(AsIdentifierVisitor(), repr);
};

#pragma mark - AsString

namespace {
struct AsStringVisitor : public boost::static_visitor<std::string> {
  AsStringVisitor(const bool nested, const bool doubleEscape)
      : nested(nested), doubleEscape(doubleEscape) {}

  bool nested = false;
  bool doubleEscape = false;

  static inline std::string _quote(const std::string& s) {
    return "\"" + diamond::string::escape_double_quotes(s) + "\"";
  }

  std::string operator()(const std::string& op) const {
    if (doubleEscape && nested) {
      return _quote(diamond::string::double_escape(op));
    } else if (nested) {
      return _quote(op);
    } else if (doubleEscape) {
      return diamond::string::double_escape(op);
    } else {
      return op;
    }
  }

  template <typename T>
  std::string operator()(const T&) const {
    if (nested) {
      return "\"\"";
    } else {
      return "";
    }
  }

  std::string operator()(const Unstructured::Map& map) const {
    std::ostringstream outstream;
    outstream << "{";
    bool first = true;
    for (const auto& pair : map) {
      if (first) {
        first = false;
      } else {
        outstream << ",";
      }
      outstream << "\"" << pair.first
                << "\":" << pair.second.asStringRecursive(doubleEscape);
    }
    outstream << "}";
    return outstream.str();
  }

  std::string operator()(const Unstructured::Array& array) const {
    std::ostringstream outstream;

    outstream << "[";
    bool first = true;
    for (const auto& un : array) {
      if (first) {
        first = false;
      } else {
        outstream << ",";
      }
      outstream << un.asStringRecursive(doubleEscape);
    }
    outstream << "]";

    return outstream.str();
  }

  std::string operator()(const std::nullptr_t) const {
    return "null";
  }

  std::string operator()(const Float f) const {
    return to_string(f);
  }

  std::string operator()(const Integer i) const {
    return to_string(i);
  }

  std::string operator()(const Bool b) const {
    return b ? "true" : "false";
  }

  std::string operator()(const ID i) const {
    return std::to_string(i);
  }
};
} // namespace

std::string Unstructured::asString() const {
  return boost::apply_visitor(AsStringVisitor(false, false), repr);
}

std::string Unstructured::asStringRecursive(const bool doubleEscape) const {
  return boost::apply_visitor(AsStringVisitor(true, doubleEscape), repr);
}

std::string Unstructured::asStringWithDoubleEscape(void) const {
  return boost::apply_visitor(AsStringVisitor(false, true), repr);
}

#pragma mark - Resource

const Unstructured::Resource& Unstructured::nullResource() {
  static const Unstructured::Resource ur{};
  return ur;
}

namespace {
struct asResourceVisitor
    : public boost::static_visitor<const Unstructured::Resource&> {
  const Unstructured::Resource& operator()(
      const Unstructured::Resource& ur) const {
    return ur;
  }

  // Default behavior: return empty null resource reference.
  template <typename T>
  const Unstructured::Resource& operator()(const T&) const {
    return Unstructured::nullResource();
  }
};
} // namespace

const Unstructured::Resource& Unstructured::asResource() const {
  return boost::apply_visitor(asResourceVisitor(), repr);
}

#pragma mark - Pretty String

static void buildPrettyPrint(
    const Unstructured& u,
    std::string indent,
    std::ostringstream& outstream,
    const bool userFacing) {
  const std::string prettyPrintIndentIncrement = "  ";

  switch (u.type()) {
    case Unstructured::Type::ARRAY: {
      // NOTE: Do not indent the opening bracket, as we start rendering at the
      // right indentation.
      outstream << "[" << std::endl;
      const auto& a = u.asArray();
      const auto last = a.size() - 1;
      int idx = 0;
      for (const auto& sub : a) {
        outstream << indent << prettyPrintIndentIncrement;
        buildPrettyPrint(
            sub, indent + prettyPrintIndentIncrement, outstream, userFacing);
        if (idx < last) {
          outstream << ",";
        }
        outstream << std::endl;
        idx++;
      }
      outstream << indent << "]";
    } break;

    case Unstructured::Type::ID:
      outstream << u.asId();
      break;

    case Unstructured::Type::INTEGER:
      outstream << u.asInteger();
      break;

    case Unstructured::Type::FLOAT:
      outstream << u.asFloat();
      break;

    case Unstructured::Type::BOOLEAN:
      outstream << u.asBool();
      break;

    case Unstructured::Type::STRING:
      outstream << "\"" << string::double_escape(u.asString()) << "\"";
      break;

    case Unstructured::Type::MAP: {
      // NOTE: Do not indent the opening brace, as we start rendering at the
      // right indentation.
      outstream << "{" << std::endl;
      const auto& m = u.asMap();
      const auto last = m.size() - 1;
      int idx = 0;
      for (const auto& pair : m) {
        outstream << indent << prettyPrintIndentIncrement << "\"" << pair.first
                  << "\": ";
        buildPrettyPrint(
            pair.second,
            indent + prettyPrintIndentIncrement,
            outstream,
            userFacing);
        if (idx < last) {
          outstream << ",";
        }
        outstream << std::endl;
        idx++;
      }
      outstream << indent << "}";
    } break;

    case Unstructured::Type::RESOURCE_REFERENCE:
      if (userFacing) {
        // Note: Do not leak details about the resource when user facing. Wrap
        // in quotes so this is valid JSON.
        outstream << "\"resource\"";
      } else {
        const Unstructured::Resource& ur = u.asResource();
        outstream << "Unstructured::Resource<" << EnumNameType(ur.type) << ", "
                  << ur.identifier << ">";
      }
      break;

    case Unstructured::Type::UNDEFINED:
      outstream << "null";
      break;
  }
};

std::string Unstructured::asPrettyString(void) const {
  const bool userFacing = true;
  std::ostringstream str;
  buildPrettyPrint(*this, "", str, userFacing);
  return str.str();
}

std::string Unstructured::asDebugString(void) const {
  const bool userFacing = false;
  std::ostringstream str;
  buildPrettyPrint(*this, "", str, userFacing);
  return str.str();
}

#pragma mark - Vector Case Insensitive Comparator

namespace {
struct caseInsensitiveVecKeyEq {
  explicit caseInsensitiveVecKeyEq(const std::string& key) : key_(key) {}

  bool operator()(std::map<std::string, Unstructured>::value_type item) const {
    return boost::iequals(item.first, key_);
  }

  std::string key_;
};

#pragma mark - FloatVec2

inline static FloatVec2 toVec2(const Float f) {
  return FloatVec2{f, f};
};

struct AsFloatVec2Visitor : public boost::static_visitor<FloatVec2> {
  FloatVec2 operator()(const Unstructured::Map& map) const {
    auto mx =
        std::find_if(map.begin(), map.end(), caseInsensitiveVecKeyEq("X"));

    auto my =
        std::find_if(map.begin(), map.end(), caseInsensitiveVecKeyEq("Y"));

    return FloatVec2{
        mx != map.end() ? mx->second.asFloat() : 0.0,
        my != map.end() ? my->second.asFloat() : 0.0,
    };
  }

  FloatVec2 operator()(const Unstructured::Array& arr) const {
    return FloatVec2{
        arr.size() > 0 ? arr[0].asFloat() : 0.0,
        arr.size() > 1 ? arr[1].asFloat() : 0.0,
    };
  }

  FloatVec2 operator()(const Integer i) const {
    return toVec2(i);
  }

  FloatVec2 operator()(const Float f) const {
    return toVec2(f);
  }

  FloatVec2 operator()(const Bool b) const {
    return toVec2(b ? 1. : 0.);
  }

  FloatVec2 operator()(const std::string& s) const {
    return toVec2(conversion::stringToFloat(s));
  }

  template <typename T>
  FloatVec2 operator()(const T&) const {
    return FloatVec2{};
  }
};
} // namespace

Unstructured::operator FloatVec2() const {
  return boost::apply_visitor(AsFloatVec2Visitor(), repr);
}

#pragma mark - FloatVec3

namespace {
inline static FloatVec3 toVec3(const Float f) {
  return FloatVec3{f, f, f};
};

struct AsFloatVec3Visitor : public boost::static_visitor<FloatVec3> {
  FloatVec3 operator()(const Unstructured::Map& map) const {
    auto mx =
        std::find_if(map.begin(), map.end(), caseInsensitiveVecKeyEq("X"));

    auto my =
        std::find_if(map.begin(), map.end(), caseInsensitiveVecKeyEq("Y"));

    auto mz =
        std::find_if(map.begin(), map.end(), caseInsensitiveVecKeyEq("Z"));
    return FloatVec3{
        mx != map.end() ? mx->second.asFloat() : 0.0,
        my != map.end() ? my->second.asFloat() : 0.0,
        mz != map.end() ? mz->second.asFloat() : 0.0,
    };
  }

  FloatVec3 operator()(const Unstructured::Array& arr) const {
    return FloatVec3{
        arr.size() > 0 ? arr[0].asFloat() : 0.0,
        arr.size() > 1 ? arr[1].asFloat() : 0.0,
        arr.size() > 2 ? arr[2].asFloat() : 0.0,
    };
  }

  FloatVec3 operator()(const Integer i) const {
    return toVec3(i);
  }

  FloatVec3 operator()(const Float f) const {
    return toVec3(f);
  }

  FloatVec3 operator()(const Bool b) const {
    return toVec3(b ? 1. : 0.);
  }

  FloatVec3 operator()(const std::string& s) const {
    return toVec3(conversion::stringToFloat(s));
  }

  template <typename T>
  FloatVec3 operator()(const T&) const {
    return FloatVec3{};
  }
};
} // namespace

Unstructured::operator FloatVec3() const {
  return boost::apply_visitor(AsFloatVec3Visitor(), repr);
}

#pragma mark - FloatVec4

namespace {
inline static FloatVec4 toVec4(const Float f) {
  return FloatVec4{f, f, f, f};
};

struct AsFloatVec4Visitor : public boost::static_visitor<FloatVec4> {
  FloatVec4 operator()(const Unstructured::Map& map) const {
    auto mx =
        std::find_if(map.begin(), map.end(), caseInsensitiveVecKeyEq("X"));

    auto my =
        std::find_if(map.begin(), map.end(), caseInsensitiveVecKeyEq("Y"));

    auto mz =
        std::find_if(map.begin(), map.end(), caseInsensitiveVecKeyEq("Z"));

    auto mw =
        std::find_if(map.begin(), map.end(), caseInsensitiveVecKeyEq("W"));
    return FloatVec4{
        mx != map.end() ? mx->second.asFloat() : 0.0,
        my != map.end() ? my->second.asFloat() : 0.0,
        mz != map.end() ? mz->second.asFloat() : 0.0,
        mw != map.end() ? mw->second.asFloat() : 0.0,
    };
  }

  FloatVec4 operator()(const Unstructured::Array& arr) const {
    return FloatVec4{
        arr.size() > 0 ? arr[0].asFloat() : 0.0,
        arr.size() > 1 ? arr[1].asFloat() : 0.0,
        arr.size() > 2 ? arr[2].asFloat() : 0.0,
        arr.size() > 3 ? arr[3].asFloat() : 0.0,
    };
  }

  FloatVec4 operator()(const Integer i) const {
    return toVec4(i);
  }

  FloatVec4 operator()(const Float f) const {
    return toVec4(f);
  }

  FloatVec4 operator()(const Bool b) const {
    return toVec4(b ? 1. : 0.);
  }

  FloatVec4 operator()(const std::string& s) const {
    return toVec4(conversion::stringToFloat(s));
  }

  template <typename T>
  FloatVec4 operator()(const T&) const {
    return FloatVec4{};
  }
};
} // namespace

Unstructured::operator FloatVec4() const {
  return boost::apply_visitor(AsFloatVec4Visitor(), repr);
}

#pragma mark - Dimension/DimensionVec2

namespace {
struct AsDimensionVisitor : public boost::static_visitor<Dimension> {
  Dimension operator()(const Unstructured::Map& map) const {
    auto mx =
        std::find_if(map.begin(), map.end(), caseInsensitiveVecKeyEq("X"));

    return DimensionMake(mx != map.end() ? mx->second.asFloat() : 0.0);
  }

  Dimension operator()(const Unstructured::Array& arr) const {
    return DimensionMake(arr.empty() ? 0.0 : arr[0].asFloat());
  }

  Dimension operator()(const Integer i) const {
    return DimensionMake(i);
  }

  Dimension operator()(const Float f) const {
    return DimensionMake(f);
  }

  Dimension operator()(const Bool b) const {
    return DimensionMake(b ? 1. : 0.);
  }

  Dimension operator()(const std::string& s) const {
    return DimensionMake(conversion::stringToFloat(s));
  }

  template <typename T>
  Dimension operator()(const T&) const {
    return Dimension{};
  }
};
} // namespace

Unstructured::operator Dimension() const {
  return boost::apply_visitor(AsDimensionVisitor(), repr);
}

namespace {
inline static DimensionVec2 toDimensionVec2(const Float f) {
  return DimensionVec2Make({f, f});
};

struct AsDimensionVec2Visitor : public boost::static_visitor<DimensionVec2> {
  DimensionVec2 operator()(const Unstructured::Map& map) const {
    auto mx =
        std::find_if(map.begin(), map.end(), caseInsensitiveVecKeyEq("X"));

    auto my =
        std::find_if(map.begin(), map.end(), caseInsensitiveVecKeyEq("Y"));

    return DimensionVec2Make(
        FloatVec2{
            mx != map.end() ? mx->second.asFloat() : 0.0,
            my != map.end() ? my->second.asFloat() : 0.0,
        });
  }

  DimensionVec2 operator()(const Unstructured::Array& arr) const {
    return DimensionVec2Make(
        FloatVec2{
            arr.size() > 0 ? arr[0].asFloat() : 0.0,
            arr.size() > 1 ? arr[1].asFloat() : 0.0,
        });
  }

  DimensionVec2 operator()(const Integer i) const {
    return toDimensionVec2(i);
  }

  DimensionVec2 operator()(const Float f) const {
    return toDimensionVec2(f);
  }

  DimensionVec2 operator()(const Bool b) const {
    return toDimensionVec2(b ? 1. : 0.);
  }

  DimensionVec2 operator()(const std::string& s) const {
    return toDimensionVec2(conversion::stringToFloat(s));
  }

  template <typename T>
  DimensionVec2 operator()(const T&) const {
    return DimensionVec2{};
  }
};
} // namespace

Unstructured::operator DimensionVec2() const {
  return boost::apply_visitor(AsDimensionVec2Visitor(), repr);
}

#pragma mark - Spacing/SpacingVec2

namespace {
struct AsSpacingVisitor : public boost::static_visitor<Spacing> {
  Spacing operator()(const Unstructured::Map& map) const {
    auto mx =
        std::find_if(map.begin(), map.end(), caseInsensitiveVecKeyEq("X"));

    return SpacingMake(mx != map.end() ? mx->second.asFloat() : 0.0);
  }

  Spacing operator()(const Unstructured::Array& arr) const {
    return SpacingMake(arr.empty() ? 0.0 : arr[0].asFloat());
  }

  Spacing operator()(const Integer i) const {
    return SpacingMake(i);
  }

  Spacing operator()(const Float f) const {
    return SpacingMake(f);
  }

  Spacing operator()(const Bool b) const {
    return SpacingMake(b ? 1. : 0.);
  }

  Spacing operator()(const std::string& s) const {
    return SpacingMake(conversion::stringToFloat(s));
  }

  template <typename T>
  Spacing operator()(const T&) const {
    return Spacing{};
  }
};
} // namespace

Unstructured::operator Spacing() const {
  return boost::apply_visitor(AsSpacingVisitor(), repr);
}

namespace {
inline static SpacingVec2 toSpacingVec2(const Float f) {
  return SpacingVec2Make({f, f});
};

struct AsSpacingVec2Visitor : public boost::static_visitor<SpacingVec2> {
  SpacingVec2 operator()(const Unstructured::Map& map) const {
    auto mx =
        std::find_if(map.begin(), map.end(), caseInsensitiveVecKeyEq("X"));

    auto my =
        std::find_if(map.begin(), map.end(), caseInsensitiveVecKeyEq("Y"));

    return SpacingVec2Make(
        FloatVec2{
            mx != map.end() ? mx->second.asFloat() : 0.0,
            my != map.end() ? my->second.asFloat() : 0.0,
        });
  }

  SpacingVec2 operator()(const Unstructured::Array& arr) const {
    return SpacingVec2Make(
        FloatVec2{
            arr.size() > 0 ? arr[0].asFloat() : 0.0,
            arr.size() > 1 ? arr[1].asFloat() : 0.0,
        });
  }

  SpacingVec2 operator()(const Integer i) const {
    return toSpacingVec2(i);
  }

  SpacingVec2 operator()(const Float f) const {
    return toSpacingVec2(f);
  }

  SpacingVec2 operator()(const Bool b) const {
    return toSpacingVec2(b ? 1. : 0.);
  }

  SpacingVec2 operator()(const std::string& s) const {
    return toSpacingVec2(conversion::stringToFloat(s));
  }

  template <typename T>
  SpacingVec2 operator()(const T&) const {
    return SpacingVec2{};
  }
};
} // namespace

Unstructured::operator SpacingVec2() const {
  return boost::apply_visitor(AsSpacingVec2Visitor(), repr);
}

namespace {
struct GetHashVisitor : public boost::static_visitor<size_t> {
  size_t operator()(const Unstructured::Map& mapValue) const {
    size_t seed = 0;
    for (const auto& pair : mapValue) {
      diamond::hash_combine(seed, pair.first);
      diamond::hash_combine(seed, pair.second);
    }
    return seed;
  }

  size_t operator()(const Unstructured::Array& arrayValue) const {
    size_t seed = 0;
    for (const auto& item : arrayValue) {
      diamond::hash_combine(seed, item);
    }
    return seed;
  }

  size_t operator()(const Float f) const {
    size_t seed = 0;
    diamond::hash_combine(seed, f);
    return seed;
  }

  size_t operator()(const Integer i) const {
    size_t seed = 0;
    diamond::hash_combine(seed, i);
    return seed;
  }

  size_t operator()(const Bool b) const {
    size_t seed = 0;
    diamond::hash_combine(seed, b);
    return seed;
  }

  size_t operator()(const ID i) const {
    size_t seed = 0;
    diamond::hash_combine(seed, i);
    return seed;
  }

  size_t operator()(const std::string& s) const {
    size_t seed = 0;
    diamond::hash_combine(seed, s);
    return seed;
  }

  size_t operator()(const Unstructured::Resource& ur) const {
    size_t seed = 0;
    diamond::hash_combine(seed, ur);
    return seed;
  }

  template <typename T>
  size_t operator()(const T&) const {
    return 0;
  }
};
} // namespace

size_t Unstructured::hash() const {
  return boost::apply_visitor(GetHashVisitor(), repr);
}
} // namespace diamond::engine

size_t std::hash<diamond::engine::Unstructured>::operator()(
    const diamond::engine::Unstructured& unstructured) const {
  return unstructured.hash();
}
