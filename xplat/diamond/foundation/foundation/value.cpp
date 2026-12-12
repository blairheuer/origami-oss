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

#include "value.h"

#include <array>
#include <iomanip>
#include <mutex>
#include <sstream>
#include <thread>
#include <vector>

#include <boost/variant/get.hpp>
#include <diamond/foundation/color_utils.h>
#include <diamond/foundation/dconversion.h>
#include <diamond/foundation/dmath.h>
#include <diamond/utils/hash.h>
#include <diamond/utils/math.h>
#include <folly/container/F14Set.h>
#include <math.h>

namespace diamond::engine {
static const Float kFloatDecimalPointThreshold = 1000;

namespace {
struct GetTypeVisitor : public boost::static_visitor<Type> {
  Type operator()(Integer) const {
    return Type::INTEGER;
  }

  Type operator()(Float) const {
    return Type::FLOAT;
  }

  Type operator()(const FloatVec2&) const {
    return Type::VEC2;
  }

  Type operator()(const FloatVec3&) const {
    return Type::VEC3;
  }

  Type operator()(const FloatVec4&) const {
    return Type::VEC4;
  }

  Type operator()(Bool) const {
    return Type::BOOLEAN;
  }

  Type operator()(const Value::Resource& r) const {
    return r.type;
  }

  Type operator()(const std::shared_ptr<const Path>&) const {
    return Type::PATH;
  }

  Type operator()(const std::shared_ptr<const PatchIndexPath>&) const {
    return Type::PATCH_INDEX_PATH;
  }

  Type operator()(const std::shared_ptr<const RawData>&) const {
    return Type::RAW_DATA;
  }

  Type operator()(const std::shared_ptr<const std::string>&) const {
    return Type::STRING;
  }

  Type operator()(const std::shared_ptr<const Unstructured>&) const {
    return Type::UNSTRUCTURED;
  }

  Type operator()(const Dimension&) const {
    return Type::DIMENSION;
  }

  Type operator()(const DimensionVec2&) const {
    return Type::DIMENSION_VEC2;
  }

  Type operator()(const Spacing&) const {
    return Type::SPACING;
  }

  Type operator()(const SpacingVec2&) const {
    return Type::SPACING_VEC2;
  }

  Type operator()(const std::shared_ptr<const TextAttributes>&) const {
    return Type::TEXT_ATTRIBUTES;
  }

  Type operator()(const std::shared_ptr<const LayerEffects>&) const {
    return Type::LAYER_EFFECTS;
  }

  Type operator()(const std::shared_ptr<const GradientColor>&) const {
    return Type::COLOR;
  }
};
} // namespace

Type Value::type() const {
  return boost::apply_visitor(GetTypeVisitor(), repr);
}

const Value& Value::defaultValue(Type t) {
  switch (t) {
    case Type::FLOAT:
      static const Value defaultFloatValue = (Float)0.0;
      return defaultFloatValue;

    case Type::VEC2:
      static const Value defaultVec2Value = (FloatVec2){0.0, 0.0};
      return defaultVec2Value;

    case Type::VEC3:
      static const Value defaultVec3Value = (FloatVec3){0.0, 0.0, 0.0};
      return defaultVec3Value;

    case Type::VEC4:
      static const Value defaultVec4Value = (FloatVec4){0.0, 0.0, 0.0, 0.0};
      return defaultVec4Value;

    case Type::BOOLEAN:
      static const Value defaultBooleanValue = (Bool) false;
      return defaultBooleanValue;

    case Type::INTEGER:
      static const Value defaultIntegerValue = (Integer)0;
      return defaultIntegerValue;

    case Type::IMAGE:
      static const Value defaultImageValue = Value::Image(IDInvalid);
      return defaultImageValue;

    case Type::VIDEO:
      static const Value defaultVideoValue = Value::Video(IDInvalid);
      return defaultVideoValue;

    case Type::SOUND:
      static const Value defaultSoundValue = Value::Sound(IDInvalid);
      return defaultSoundValue;

    case Type::PATH:
      static const Value defaultPathValue = *Path::empty();
      return defaultPathValue;

    case Type::PATCH_INDEX_PATH:
      static const Value defaultPatchIndexPathValue = emptyPatchIndexPath();
      return defaultPatchIndexPathValue;

    case Type::STRING:
      static const Value defaultStringValue = "";
      return defaultStringValue;

    case Type::DATAFILE:
      static const Value defaultDataFileValue = Value::DataFile(IDInvalid);
      return defaultDataFileValue;

    case Type::SCRIPT:
      static const Value defaultScriptValue = Value::Script(IDInvalid);
      return defaultScriptValue;

    case Type::KEYFRAMES:
      static const Value defaultKeyframesValue = Value::Keyframes(IDInvalid);
      return defaultKeyframesValue;

    case Type::PHOTO_LIBRARY_ASSET:
      static const Value defaultPhotoLibraryAssetValue =
          Value::PhotoLibraryAsset(IDInvalid);
      return defaultPhotoLibraryAssetValue;

    case Type::SPARK_EFFECT:
      static const Value defaultSparkEffectAssetValue =
          Value::SparkEffect(IDInvalid);
      return defaultSparkEffectAssetValue;

    case Type::LOTTIE_ANIMATION:
      static const Value defaultLottieAnimationAssetValue =
          Value::LottieAnimation(IDInvalid);
      return defaultLottieAnimationAssetValue;

    case Type::MODEL_3D:
      static const Value defaultModel3DAssetValue = Value::Model3D(IDInvalid);
      return defaultModel3DAssetValue;

    case Type::UNSTRUCTURED:
      static const Value defaultUnstructuredValue = Unstructured::empty();
      return defaultUnstructuredValue;

    case Type::DIMENSION:
      static const Value defaultDimensionValue = Dimension();
      return defaultDimensionValue;

    case Type::DIMENSION_VEC2:
      static const Value defaultDimensionVec2Value = DimensionVec2();
      return defaultDimensionVec2Value;

    case Type::TEXT_ATTRIBUTES:
      static const Value defaultTextAttributesValue = *TextAttributes::empty();
      return defaultTextAttributesValue;

    case Type::LAYER_EFFECTS:
      static const Value defaultLayerEffects = *LayerEffects::empty();
      return defaultLayerEffects;

    case Type::SPACING:
      static const Value defaultSpacingValue = Spacing();
      return defaultSpacingValue;

    case Type::SPACING_VEC2:
      static const Value defaultSpacingVec2Value = SpacingVec2();
      return defaultSpacingVec2Value;

    case Type::RAW_DATA:
      static const Value defaultRawDataValue = Value(RawData());
      return defaultRawDataValue;

    case Type::COLOR:
      static const Value defaultGradientColorValue =
          Value(GradientColor({0.0, 0.0, 0.0, 1.0}));
      return defaultGradientColorValue;
  }
}

const Value& Value::endTransitionValue(Type t) {
  switch (t) {
    case Type::FLOAT:
      static const Value defaultFloatValue = (Float)1.0;
      return defaultFloatValue;

    case Type::VEC2:
      static const Value defaultVec2Value = (FloatVec2){1.0, 1.0};
      return defaultVec2Value;

    case Type::VEC3:
      static const Value defaultVec3Value = (FloatVec3){1.0, 1.0, 1.0};
      return defaultVec3Value;

    case Type::VEC4:
      static const Value defaultVec4Value = (FloatVec4){1.0, 1.0, 1.0, 1.0};
      return defaultVec4Value;

    case Type::BOOLEAN:
      static const Value defaultBooleanValue = (Bool) true;
      return defaultBooleanValue;

    case Type::INTEGER:
      static const Value defaultIntegerValue = (Integer)1;
      return defaultIntegerValue;

    case Type::COLOR:
      static const Value defaultColorValue =
          Value(GradientColor({1.0, 1.0, 1.0, 1.0}));
      return defaultColorValue;

    // For everything else just return the default value
    case Type::IMAGE:
    case Type::VIDEO:
    case Type::SOUND:
    case Type::MODEL_3D:
    case Type::PATH:
    case Type::STRING:
    case Type::UNSTRUCTURED:
    case Type::DATAFILE:
    case Type::SCRIPT:
    case Type::DIMENSION:
    case Type::DIMENSION_VEC2:
    case Type::TEXT_ATTRIBUTES:
    case Type::LAYER_EFFECTS:
    case Type::SPACING:
    case Type::SPACING_VEC2:
    case Type::KEYFRAMES:
    case Type::PHOTO_LIBRARY_ASSET:
    case Type::PATCH_INDEX_PATH:
    case Type::SPARK_EFFECT:
    default: // In case this is a type we do not know about
      return defaultValue(t);
  }
}

Value::Value() : Value(0.0) {};
Value::Value(Integer v) : repr(v) {}

Value::Value(Float v) : repr(killNaNs(v)) {}

Value::Value(const FloatVec2& v) : repr(killNaNs(v)) {}

Value::Value(const FloatVec3& v) : repr(killNaNs(v)) {}

Value::Value(const FloatVec4& v) : repr(killNaNs(v)) {}

Value::Value(Bool v) : repr(v) {}

Value::Value(std::string&& s)
    : repr(std::make_shared<const std::string>(std::move(s))) {}

Value::Value(const std::string& s)
    : repr(std::make_shared<const std::string>(s)) {}

Value::Value(const Unstructured& s)
    : repr(std::make_shared<const Unstructured>(s)) {}

Value::Value(Unstructured&& s)
    : repr(std::make_shared<const Unstructured>(std::move(s))) {}

Value::Value(const Path& p) : repr(std::make_shared<const Path>(p)) {}

Value::Value(Path&& p) : repr(std::make_shared<const Path>(std::move(p))) {}

Value::Value(const std::shared_ptr<const Path>& p) : repr(p) {}

Value::Value(const PatchIndexPath& p)
    : repr(std::make_shared<const PatchIndexPath>(p)) {}

Value::Value(PatchIndexPath&& p)
    : repr(std::make_shared<const PatchIndexPath>(std::move(p))) {}

Value::Value(const std::shared_ptr<const PatchIndexPath>& p) : repr(p) {}

Value::Value(const RawData& rawData)
    : repr(std::make_shared<const RawData>(rawData)) {}

Value::Value(RawData&& rawData)
    : repr(std::make_shared<const RawData>(std::move(rawData))) {}

Value::Value(const std::shared_ptr<const RawData>& rawData) : repr(rawData) {}

Value::Value(const Dimension& dimension) : repr(dimension) {}

Value::Value(const DimensionVec2& dimensionVec2) : repr(dimensionVec2) {}

Value::Value(const Spacing& spacing) : repr(spacing) {}

Value::Value(const SpacingVec2& spacingVec2) : repr(spacingVec2) {}

Value::Value(const TextAttributes& ta)
    : repr(std::make_shared<const TextAttributes>(ta)) {}

Value::Value(const std::shared_ptr<const TextAttributes>& ta) : repr(ta) {}

Value::Value(TextAttributes&& ta)
    : repr(std::make_shared<const TextAttributes>(std::move(ta))) {}

Value::Value(const LayerEffects& le)
    : repr(std::make_shared<const LayerEffects>(le)) {}

Value::Value(const std::shared_ptr<const LayerEffects>& le) : repr(le) {}

Value::Value(LayerEffects&& le)
    : repr(std::make_shared<const LayerEffects>(std::move(le))) {}

Value::Value(const GradientColor& gc)
    : repr(std::make_shared<const GradientColor>(gc)) {}

Value::Value(GradientColor&& gc)
    : repr(std::make_shared<const GradientColor>(std::move(gc))) {}

Value::Value(const std::shared_ptr<const GradientColor>& gc) : repr(gc) {}

Value::Value(ID o, Type t) : repr(Value::Resource{t, o}) {
  // Note: We only allow representing resources with this type, but
  // we also allow Type::PHOTO_LIBRARY_ASSET as it is sort of a runtime
  // resource, but shouldn't be considered a resource elsewhere.
  assert(typeIsResource(t) || t == Type::PHOTO_LIBRARY_ASSET);
}

Value Value::Image(ID o) {
  return Value(o, Type::IMAGE);
}

Value Value::Video(ID o) {
  return Value(o, Type::VIDEO);
}

Value Value::Sound(ID o) {
  return Value(o, Type::SOUND);
}

Value Value::DataFile(ID o) {
  return Value(o, Type::DATAFILE);
}

Value Value::Keyframes(ID o) {
  return Value(o, Type::KEYFRAMES);
}

Value Value::PhotoLibraryAsset(ID o) {
  return Value(o, Type::PHOTO_LIBRARY_ASSET);
}

Value Value::SparkEffect(ID o) {
  return Value(o, Type::SPARK_EFFECT);
}

Value Value::LottieAnimation(ID o) {
  return Value(o, Type::LOTTIE_ANIMATION);
}

Value Value::Model3D(ID o) {
  return Value(o, Type::MODEL_3D);
}

Value Value::Script(ID o) {
  return Value(o, Type::SCRIPT);
}

static char* negativeZero() {
  static std::array<char, 8> negativeZero;
  static std::once_flag t;
  std::call_once(t, []() { snprintf(negativeZero.data(), 8, "%.f", -0.0); });
  return negativeZero.data();
}

namespace {
struct ToStringVisitor : public boost::static_visitor<std::string> {
  std::string operator()(Float f) const {
    constexpr size_t bufferSize = 128;
    std::array<char, bufferSize> buffer;

    // Floats above 1000 only have at most four decimal places, floats below
    // have at most five.
    if (fabs(f) >= kFloatDecimalPointThreshold) {
      snprintf(buffer.data(), bufferSize, "%.4f", f);
    } else {
      snprintf(buffer.data(), bufferSize, "%.5f", f);
    }

    // Strip off any trailing zeros or periods. This is easier than trying to
    // figure out how to avoid putting them in there in the first place.
    char decimal =
        std::use_facet<std::numpunct<char>>(std::cout.getloc()).decimal_point();
    char* decimalPoint = strchr(buffer.data(), decimal);
    if (decimalPoint) {
      char* lastChar = &buffer.data()[strlen(buffer.data()) - 1];
      while (lastChar > decimalPoint) {
        if (*lastChar != '0') {
          break;
        }

        *lastChar = 0x0;
        lastChar--;
      }
      if (lastChar == decimalPoint) {
        *lastChar = 0x0;
      }
    }

    // Write 0 instead of -0.
    if (strcmp(buffer.data(), negativeZero()) == 0) {
      snprintf(buffer.data(), bufferSize, "%.f", 0.0);
    }

    return std::string(buffer.data());
  }

  std::string operator()(const FloatVec2& fv) const {
    std::ostringstream desc;
    desc << to_string(fv.x) << ", " << to_string(fv.y);
    return desc.str();
  }

  std::string operator()(const FloatVec3& fv) const {
    std::ostringstream desc;
    desc << to_string(fv.x) << ", " << to_string(fv.y) << ", "
         << to_string(fv.z);
    return desc.str();
  }

  std::string operator()(const FloatVec4& fv) const {
    std::ostringstream desc;
    desc << to_string(fv.x) << ", " << to_string(fv.y) << ", "
         << to_string(fv.z) << ", " << to_string(fv.w);
    return desc.str();
  }

  std::string operator()(Integer value) const {
    return std::to_string(value);
  }

  std::string operator()(Bool value) const {
    return std::to_string(value);
  }

  std::string operator()(const std::shared_ptr<const Path>& path) const {
    return (!path || path->elements.empty()) ? "Empty Path" : "Path";
  }

  std::string operator()(
      const std::shared_ptr<const PatchIndexPath>& patchIndexPath) const {
    return std::to_string(patchIndexPath->legacyPatchID());
  }

  std::string operator()(
      const std::shared_ptr<const std::string>& value) const {
    return *value;
  }

  std::string operator()(const std::shared_ptr<const Unstructured>& u) const {
    if (u->type() == Unstructured::Type::STRING) {
      return u->asString();
    }
    return "unstructured";
  }

  std::string operator()(const Dimension& dimension) const {
    std::ostringstream desc;
    desc << "Type: " << EnumNameDimensionType(dimension.type)
         << " Value: " << to_string(dimension.value);
    return desc.str();
  }

  std::string operator()(const DimensionVec2& dimension) const {
    std::ostringstream desc;
    desc << "X: " << to_string(dimension.x) << " Y: " << to_string(dimension.y);
    return desc.str();
  }

  std::string operator()(const Spacing& spacing) const {
    std::ostringstream desc;
    desc << "Type: " << EnumNameSpacingType(spacing.type)
         << " Value: " << to_string(spacing.value);
    return desc.str();
  }

  std::string operator()(const SpacingVec2& spacing) const {
    std::ostringstream desc;
    desc << "X: " << to_string(spacing.x) << " Y: " << to_string(spacing.y);
    return desc.str();
  }

  std::string operator()(
      const std::shared_ptr<const TextAttributes>& textAttributes) const {
    return (!textAttributes || textAttributes->attributes.empty() ||
            textAttributes->length == 0)
        ? "Empty Text Attributes"
        : "Text Attributes";
  }

  std::string operator()(
      const std::shared_ptr<const LayerEffects>& layerEffects) const {
    return (!layerEffects || layerEffects->effects.empty())
        ? "Empty Layer Effects"
        : "Layer Effects";
  }

  std::string operator()(const Value::Resource& r) const {
    return std::to_string(r.identifier);
  }

  std::string operator()(const std::shared_ptr<const RawData>& rawData) const {
    return (!rawData || rawData->isEmpty()) ? "" : rawData->toString();
  }

  std::string operator()(
      const std::shared_ptr<const GradientColor>& gradientColor) const {
    return (!gradientColor || gradientColor->isEmpty()) ? "Empty color"
                                                        : "Color";
  }
};
} // namespace

std::string to_string(const Value& value) {
  return boost::apply_visitor(ToStringVisitor(), value.repr);
}

namespace {
struct ToFloatVisitor : public boost::static_visitor<Float> {
  Float operator()(Float f) const {
    return f;
  }

  Float operator()(const FloatVec2& fv) const {
    return fv.x;
  }

  Float operator()(const FloatVec3& fv) const {
    return fv.x;
  }

  Float operator()(const FloatVec4& fv) const {
    return fv.x;
  }

  Float operator()(Integer x) const {
    return static_cast<Float>(x);
  }

  Float operator()(Bool b) const {
    return b ? 1 : 0;
  }

  Float operator()(const std::shared_ptr<const Unstructured>& un) const {
    return un->asFloat();
  }

  Float operator()(const Dimension& fv) const {
    return fv.asScalar();
  }

  Float operator()(const DimensionVec2& fv) const {
    return fv.x.asScalar();
  }

  Float operator()(const Spacing& fv) const {
    return fv.asScalar();
  }

  Float operator()(const SpacingVec2& fv) const {
    return fv.x.asScalar();
  }

  Float operator()(const Value::Resource& r) const {
    return r.identifier != IDInvalid;
  }

  Float operator()(const std::shared_ptr<const Path>& p) const {
    return p && !p->isEmpty();
  }

  Float operator()(const std::shared_ptr<const PatchIndexPath>& p) const {
    return p && !p->empty();
  }

  Float operator()(const std::shared_ptr<const TextAttributes>& ta) const {
    return ta && !ta->isEmpty();
  }

  Float operator()(const std::shared_ptr<const LayerEffects>& le) const {
    return le && !le->isEmpty();
  }

  Float operator()(const std::shared_ptr<const std::string>& s) const {
    return conversion::stringToFloat(*s);
  }

  Float operator()(const std::shared_ptr<const RawData>& rawData) const {
    return rawData && !rawData->isEmpty();
  }

  Float operator()(
      const std::shared_ptr<const GradientColor>& gradientColor) const {
    return gradientColor && !gradientColor->isEmpty();
  }
};
} // namespace

Value::operator Float() const {
  return boost::apply_visitor(ToFloatVisitor(), repr);
}

namespace {
struct ToIntegerVisitor : public boost::static_visitor<Integer> {
  Integer operator()(Float f) const {
    return conversion::floatToInteger(f);
  }

  Integer operator()(const FloatVec2& fv) const {
    return conversion::floatToInteger(fv.x);
  }

  Integer operator()(const FloatVec3& fv) const {
    return conversion::floatToInteger(fv.x);
  }

  Integer operator()(const FloatVec4& fv) const {
    return conversion::floatToInteger(fv.x);
  }

  Integer operator()(Integer x) const {
    return x;
  }

  Integer operator()(Bool b) const {
    return b ? 1 : 0;
  }

  Integer operator()(const std::shared_ptr<const Unstructured>& un) const {
    return un->asInteger();
  }

  Integer operator()(const Dimension& fv) const {
    return conversion::floatToInteger(fv.asScalar());
  }

  Integer operator()(const DimensionVec2& fv) const {
    return conversion::floatToInteger(fv.x.asScalar());
  }

  Integer operator()(const Spacing& fv) const {
    return conversion::floatToInteger(fv.asScalar());
  }

  Integer operator()(const SpacingVec2& fv) const {
    return conversion::floatToInteger(fv.x.asScalar());
  }

  Integer operator()(const Value::Resource& r) const {
    return r.identifier != IDInvalid;
  }

  Integer operator()(const std::shared_ptr<const Path>& p) const {
    return p && !p->isEmpty();
  }

  Integer operator()(const std::shared_ptr<const PatchIndexPath>& p) const {
    return p && !p->empty();
  }

  Integer operator()(const std::shared_ptr<const TextAttributes>& ta) const {
    return ta && !ta->isEmpty();
  }

  Integer operator()(const std::shared_ptr<const LayerEffects>& le) const {
    return le && !le->isEmpty();
  }

  Integer operator()(const std::shared_ptr<const std::string>& s) const {
    return conversion::stringToInteger(*s);
  }

  Integer operator()(const std::shared_ptr<const RawData>& rawData) const {
    return rawData && !rawData->isEmpty();
  }

  Integer operator()(
      const std::shared_ptr<const GradientColor>& gradientColor) const {
    return gradientColor && !gradientColor->isEmpty();
  }
};
} // namespace

Value::operator Integer() const {
  return boost::apply_visitor(ToIntegerVisitor(), repr);
}

namespace {
struct ToBoolVisitor : public boost::static_visitor<Bool> {
  Bool operator()(Float f) const {
    return f != 0;
  }

  Bool operator()(const FloatVec2& fv) const {
    return fv.x != 0 || fv.y != 0;
  }

  Bool operator()(const FloatVec3& fv) const {
    return fv.x != 0 || fv.y != 0 || fv.z != 0;
  }

  Bool operator()(const FloatVec4& fv) const {
    return fv.x != 0 || fv.y != 0 || fv.z != 0 || fv.w != 0;
  }

  Bool operator()(Integer x) const {
    return x != 0;
  }

  Bool operator()(Bool b) const {
    return b;
  }

  Bool operator()(const Dimension& d) const {
    return d.asBool();
  }

  Bool operator()(const DimensionVec2& d) const {
    return d.asBool();
  }

  Bool operator()(const Spacing& s) const {
    return s.asBool();
  }

  Bool operator()(const SpacingVec2& s) const {
    return s.asBool();
  }

  Bool operator()(const Value::Resource& r) const {
    return r.identifier != IDInvalid;
  }

  Bool operator()(const std::shared_ptr<const Path>& p) const {
    return p && !p->isEmpty();
  }

  Bool operator()(const std::shared_ptr<const PatchIndexPath>& p) const {
    return p && !p->empty();
  }

  Bool operator()(const std::shared_ptr<const TextAttributes>& ta) const {
    return ta && !ta->isEmpty();
  }

  Bool operator()(const std::shared_ptr<const LayerEffects>& le) const {
    return le && !le->isEmpty();
  }

  Bool operator()(const std::shared_ptr<const std::string>& s) const {
    return !s->empty();
  }

  Bool operator()(const std::shared_ptr<const Unstructured>& un) const {
    return un->asBool();
  }

  Bool operator()(const std::shared_ptr<const RawData>& rawData) const {
    return rawData && !rawData->isEmpty();
  }

  Bool operator()(
      const std::shared_ptr<const GradientColor>& gradientColor) const {
    return gradientColor && !gradientColor->isEmpty();
  }
};
} // namespace

Value::operator Bool() const {
  return boost::apply_visitor(ToBoolVisitor(), repr);
}

namespace {
struct ToFloatVec2Visitor : public boost::static_visitor<FloatVec2> {
  FloatVec2 operator()(Float f) const {
    return FloatVec2{f, f};
  }

  FloatVec2 operator()(const FloatVec2& fv) const {
    return fv;
  }

  FloatVec2 operator()(const FloatVec3& fv) const {
    return FloatVec2{fv.x, fv.y};
  }

  FloatVec2 operator()(const FloatVec4& fv) const {
    return FloatVec2{fv.x, fv.y};
  }

  FloatVec2 operator()(Integer x) const {
    Float f = static_cast<Float>(x);
    return FloatVec2{f, f};
  }

  FloatVec2 operator()(Bool b) const {
    Float f = b ? 1 : 0;
    return FloatVec2{f, f};
  }

  FloatVec2 operator()(const std::shared_ptr<const Unstructured>& un) const {
    return *un;
  }

  FloatVec2 operator()(const Dimension& dimension) const {
    const Float f = dimension.asScalar();
    return {f, f};
  }

  FloatVec2 operator()(const DimensionVec2& dimension) const {
    return dimension.asFloatVec2();
  }

  FloatVec2 operator()(const Spacing& spacing) const {
    const Float f = spacing.asScalar();
    return {f, f};
  }

  FloatVec2 operator()(const SpacingVec2& spacing) const {
    return spacing.asFloatVec2();
  }

  FloatVec2 operator()(const std::shared_ptr<const std::string>& s) const {
    const Float f = conversion::stringToFloat(*s);
    return {f, f};
  }

  template <typename Default>
  FloatVec2 operator()(const Default&) const {
    return FloatVec2{0};
  }
};
} // namespace

Value::operator FloatVec2() const {
  return boost::apply_visitor(ToFloatVec2Visitor(), repr);
}

namespace {
struct ToFloatVec3Visitor : public boost::static_visitor<FloatVec3> {
  FloatVec3 operator()(Float f) const {
    return FloatVec3{f, f, f};
  }

  FloatVec3 operator()(const FloatVec2& fv) const {
    return FloatVec3{fv.x, fv.y, 0};
  }

  FloatVec3 operator()(const FloatVec3& fv) const {
    return fv;
  }

  FloatVec3 operator()(const FloatVec4& fv) const {
    return FloatVec3{fv.x, fv.y, fv.z};
  }

  FloatVec3 operator()(Integer x) const {
    Float f = static_cast<Float>(x);
    return FloatVec3{f, f, f};
  }

  FloatVec3 operator()(Bool b) const {
    Float f = b ? 1 : 0;
    return FloatVec3{f, f, f};
  }

  FloatVec3 operator()(const std::shared_ptr<const Unstructured>& un) const {
    return *un;
  }

  FloatVec3 operator()(const Dimension& dimension) const {
    const Float f = dimension.asScalar();
    return {f, f, f};
  }

  FloatVec3 operator()(const DimensionVec2& dimension) const {
    const auto& vec = dimension.asFloatVec2();
    return {vec.x, vec.y, 0};
  }

  FloatVec3 operator()(const Spacing& spacing) const {
    const Float f = spacing.asScalar();
    return {f, f, f};
  }

  FloatVec3 operator()(const SpacingVec2& spacing) const {
    const auto& vec = spacing.asFloatVec2();
    return {vec.x, vec.y, 0};
  }

  FloatVec3 operator()(const std::shared_ptr<const std::string>& s) const {
    const Float f = conversion::stringToFloat(*s);
    return {f, f, f};
  }

  template <typename Default>
  FloatVec3 operator()(const Default&) const {
    return FloatVec3{0};
  }
};
} // namespace

Value::operator FloatVec3() const {
  return boost::apply_visitor(ToFloatVec3Visitor(), repr);
}

namespace {
struct ToFloatVec4Visitor : public boost::static_visitor<FloatVec4> {
  FloatVec4 operator()(Float f) const {
    return FloatVec4{f, f, f, f};
  }

  FloatVec4 operator()(const FloatVec2& fv) const {
    return FloatVec4{fv.x, fv.y, 0, 0};
  }

  FloatVec4 operator()(const FloatVec3& fv) const {
    return FloatVec4{fv.x, fv.y, fv.z, 0};
  }

  FloatVec4 operator()(const FloatVec4& fv) const {
    return fv;
  }

  FloatVec4 operator()(Integer x) const {
    Float f = static_cast<Float>(x);
    return FloatVec4{f, f, f, f};
  }

  FloatVec4 operator()(Bool b) const {
    Float f = b ? 1 : 0;
    return FloatVec4{f, f, f, f};
  }

  FloatVec4 operator()(const std::shared_ptr<const Unstructured>& un) const {
    return *un;
  }

  FloatVec4 operator()(const Dimension& dimension) const {
    const Float f = dimension.asScalar();
    return {f, f, f, f};
  }

  FloatVec4 operator()(const DimensionVec2& dimension) const {
    const auto& vec = dimension.asFloatVec2();
    return {vec.x, vec.y, 0, 0};
  }

  FloatVec4 operator()(const Spacing& spacing) const {
    const Float f = spacing.asScalar();
    return {f, f, f, f};
  }

  FloatVec4 operator()(const SpacingVec2& spacing) const {
    const auto& vec = spacing.asFloatVec2();
    return {vec.x, vec.y, 0, 0};
  }

  FloatVec4 operator()(const std::shared_ptr<const std::string>& s) const {
    const Float f = conversion::stringToFloat(*s);
    return {f, f, f, f};
  }

  FloatVec4 operator()(
      const std::shared_ptr<const GradientColor>& gradientColor) const {
    if (gradientColor) {
      return gradientColor->getFirstColor();
    }
    return FloatVec4{0};
  }

  template <typename Default>
  FloatVec4 operator()(const Default&) const {
    return FloatVec4{0};
  }
};
} // namespace

Value::operator FloatVec4() const {
  return boost::apply_visitor(ToFloatVec4Visitor(), repr);
}

namespace {
struct ToIDVisitor : public boost::static_visitor<ID> {
  ID operator()(const Value::Resource& r) const {
    return r.identifier;
  }

  ID operator()(const std::shared_ptr<const Unstructured>& un) const {
    return un->asId();
  }

  ID operator()(Integer x) const {
    return x;
  }

  template <typename Default>
  ID operator()(const Default&) const {
    return IDInvalid;
  }
};
} // namespace

Value::operator ID() const {
  return boost::apply_visitor(ToIDVisitor(), repr);
}

namespace {
struct ToPathVisitor : public boost::static_visitor<Path> {
  Path operator()(const std::shared_ptr<const Path>& p) const {
    return p ? *p : *Path::empty();
  }

  template <typename Default>
  Path operator()(const Default&) const {
    return *Path::empty();
  }
};
} // namespace

Value::operator Path() const {
  return boost::apply_visitor(ToPathVisitor(), repr);
}

namespace {
struct ToPatchIndexPathVisitor : public boost::static_visitor<PatchIndexPath> {
  PatchIndexPath operator()(
      const std::shared_ptr<const PatchIndexPath>& p) const {
    return p ? *p : emptyPatchIndexPath();
  }

  template <typename Default>
  PatchIndexPath operator()(const Default&) const {
    return emptyPatchIndexPath();
  }
};
} // namespace

Value::operator PatchIndexPath() const {
  return boost::apply_visitor(ToPatchIndexPathVisitor(), repr);
}

namespace {
struct ToRawDataVisitor : public boost::static_visitor<RawData> {
  RawData operator()(const std::shared_ptr<const RawData>& p) const {
    return p ? *p : RawData();
  }

  RawData operator()(const std::shared_ptr<const std::string>& s) const {
    std::unique_ptr<folly::IOBuf> buf = folly::IOBuf::fromString(*s);
    return RawData(std::move(buf));
  }

  template <typename Default>
  RawData operator()(const Default&) const {
    return RawData();
  }
};
} // namespace

Value::operator RawData() const {
  return boost::apply_visitor(ToRawDataVisitor(), repr);
}

namespace {
struct ToTextAttributesVisitor : public boost::static_visitor<TextAttributes> {
  TextAttributes operator()(
      const std::shared_ptr<const TextAttributes>& ta) const {
    return ta ? *ta : *TextAttributes::empty();
  }

  TextAttributes operator()(
      const std::shared_ptr<const Unstructured>& un) const {
    return textAttributesFromUnstructured(*un);
  }

  template <typename Default>
  TextAttributes operator()(const Default&) const {
    return *TextAttributes::empty();
  }
};
} // namespace

Value::operator TextAttributes() const {
  return boost::apply_visitor(ToTextAttributesVisitor(), repr);
}

namespace {
struct ToLayerEffectsVisitor : public boost::static_visitor<LayerEffects> {
  LayerEffects operator()(const std::shared_ptr<const LayerEffects>& le) const {
    return le ? *le : *LayerEffects::empty();
  }

  LayerEffects operator()(const std::shared_ptr<const Unstructured>& un) const {
    return layerEffectsFromUnstructured(*un);
  }

  template <typename Default>
  LayerEffects operator()(const Default&) const {
    return *LayerEffects::empty();
  }
};
} // namespace

Value::operator LayerEffects() const {
  return boost::apply_visitor(ToLayerEffectsVisitor(), repr);
}

namespace {
struct ToGradientColorVisitor : public boost::static_visitor<GradientColor> {
  GradientColor operator()(
      const std::shared_ptr<const GradientColor>& gradientColor) const {
    return gradientColor ? *gradientColor : GradientColor();
  }

  template <typename Default>
  GradientColor operator()(const Default&) const {
    return GradientColor();
  }

  // Handle legacy FloatVec4 color values for backward compatibility
  GradientColor operator()(const FloatVec4& color) const {
    return GradientColor(Color{color.x, color.y, color.z, color.w});
  }

  GradientColor operator()(Float f) const {
    return GradientColor(Color{f, f, f, f});
  }

  GradientColor operator()(const FloatVec2& fv) const {
    return GradientColor(Color{fv.x, fv.y, 0, 0});
  }

  GradientColor operator()(const FloatVec3& fv) const {
    return GradientColor(Color{fv.x, fv.y, fv.z, 0});
  }

  GradientColor operator()(Integer x) const {
    Float f = static_cast<Float>(x);
    return GradientColor(Color{f, f, f, f});
  }

  GradientColor operator()(Bool b) const {
    Float f = b ? 1 : 0;
    return GradientColor(Color{f, f, f, f});
  }

  GradientColor operator()(
      const std::shared_ptr<const Unstructured>& un) const {
    if (!un) {
      return GradientColor();
    }

    // Parse as complex gradient format: {type, startPoint, endPoint,
    // stops}
    auto result = GradientColor::fromUnstructured(*un);
    if (!result.isEmpty()) {
      return result;
    }

    // Fallback: legacy {X, Y, Z, W} format
    FloatVec4 fv = *un;
    return GradientColor(Color{fv.x, fv.y, fv.z, fv.w});
  }

  GradientColor operator()(const Dimension& dimension) const {
    const Float f = dimension.asScalar();
    return GradientColor(Color{f, f, f, f});
  }

  GradientColor operator()(const DimensionVec2& dimension) const {
    const auto& vec = dimension.asFloatVec2();
    return GradientColor(Color{vec.x, vec.y, 0, 0});
  }

  GradientColor operator()(const Spacing& spacing) const {
    const Float f = spacing.asScalar();
    return GradientColor(Color{f, f, f, f});
  }

  GradientColor operator()(const SpacingVec2& spacing) const {
    const auto& vec = spacing.asFloatVec2();
    return GradientColor(Color{vec.x, vec.y, 0, 0});
  }

  GradientColor operator()(const std::shared_ptr<const std::string>& s) const {
    const Float f = conversion::stringToFloat(*s);
    return GradientColor(Color{f, f, f, f});
  }
};
} // namespace

Value::operator GradientColor() const {
  return boost::apply_visitor(ToGradientColorVisitor(), repr);
}

namespace {
struct AreEqualVisitor : public boost::static_visitor<bool> {
  template <typename T, typename U>
  bool operator()(const T&, const U&) const {
    return false;
  }

  template <typename T>
  bool operator()(const T& lhs, const T& rhs) const {
    return lhs == rhs;
  }

  template <typename T>
  bool operator()(const std::shared_ptr<T>& lhs, const std::shared_ptr<T>& rhs)
      const {
    return lhs == rhs || (lhs && rhs && *lhs == *rhs);
  }
};
} // namespace

template <>
bool AreEqualVisitor::operator()(const Float& lhs, const Float& rhs) const {
  return diamond::math::FloatsEqual(lhs, rhs);
}

template <>
bool AreEqualVisitor::operator()(
    const Value::Resource& lhs,
    const Value::Resource& rhs) const {
  return ((lhs.identifier == rhs.identifier) && (lhs.type == rhs.type));
}

template <>
bool AreEqualVisitor::operator()(
    const std::shared_ptr<const Path>& lhs,
    const std::shared_ptr<const Path>& rhs) const {
  return lhs == rhs || (lhs && rhs && lhs->elements == rhs->elements);
}

template <>
bool AreEqualVisitor::operator()(
    const std::shared_ptr<const PatchIndexPath>& lhs,
    const std::shared_ptr<const PatchIndexPath>& rhs) const {
  return lhs == rhs || (lhs && rhs && *lhs == *rhs);
}

template <>
bool AreEqualVisitor::operator()(
    const std::shared_ptr<const RawData>& lhs,
    const std::shared_ptr<const RawData>& rhs) const {
  return lhs == rhs || (lhs && rhs && *lhs == *rhs);
}

template <>
bool AreEqualVisitor::operator()(
    const std::shared_ptr<const TextAttributes>& lhs,
    const std::shared_ptr<const TextAttributes>& rhs) const {
  return lhs == rhs || (lhs && rhs && lhs->attributes == rhs->attributes);
}

template <>
bool AreEqualVisitor::operator()(
    const std::shared_ptr<const LayerEffects>& lhs,
    const std::shared_ptr<const LayerEffects>& rhs) const {
  return lhs == rhs || (lhs && rhs && lhs->effects == rhs->effects);
}

template <>
bool AreEqualVisitor::operator()(
    const std::shared_ptr<const GradientColor>& lhs,
    const std::shared_ptr<const GradientColor>& rhs) const {
  return lhs == rhs ||
      (lhs && rhs && lhs->type == rhs->type &&
       lhs->gradientStops == rhs->gradientStops &&
       lhs->startPosition == rhs->startPosition &&
       lhs->endPosition == rhs->endPosition && lhs->ratio == rhs->ratio);
}

bool Value::operator==(const Value& v) const {
  return boost::apply_visitor(AreEqualVisitor(), repr, v.repr);
}

bool Value::operator!=(const Value& v) const {
  return !(*this == v);
}

namespace {
struct OperatorStringVisitor : public boost::static_visitor<std::string> {
  std::string operator()(const std::shared_ptr<const std::string>& str) const {
    return *str;
  }

  std::string operator()(const std::shared_ptr<const Unstructured>& un) const {
    return un->asString();
  }

  template <typename T>
  std::string operator()(const T& value) const {
    return ToStringVisitor()(value);
  }
};
} // namespace

Value::operator std::string() const {
  return boost::apply_visitor(OperatorStringVisitor(), repr);
}

namespace {
struct AsUnstructuredVisitor : public boost::static_visitor<Unstructured> {
  Unstructured operator()(Float f) const {
    return Unstructured(f);
  }

  Unstructured operator()(const FloatVec2& fv) const {
    return Unstructured(fv);
  }

  Unstructured operator()(const FloatVec3& fv) const {
    return Unstructured(fv);
  }

  Unstructured operator()(const FloatVec4& fv) const {
    return Unstructured(fv);
  }

  Unstructured operator()(const Dimension& d) const {
    return Unstructured(d.asScalar());
  }

  Unstructured operator()(const Spacing& s) const {
    return Unstructured(s.asScalar());
  }

  // Spacing & Dimension types lose some information when going to JSON
  // but this is needed for things like setting patches (e.g. Scroll Settings)
  Unstructured operator()(const DimensionVec2& dv) const {
    const auto vector = dv.asFloatVec2();
    return Unstructured(
        Unstructured::Map{
            {"X", vector.x},
            {"Y", vector.y},
        });
  }

  Unstructured operator()(const SpacingVec2& sv) const {
    const auto vector = sv.asFloatVec2();
    return Unstructured(
        Unstructured::Map{
            {"X", vector.x},
            {"Y", vector.y},
        });
  }

  Unstructured operator()(Integer x) const {
    return Unstructured(x);
  }

  Unstructured operator()(Bool b) const {
    return Unstructured(b);
  }

  Unstructured operator()(const std::shared_ptr<const std::string>& s) const {
    return Unstructured(*s);
  }

  Unstructured operator()(const std::shared_ptr<const Unstructured>& un) const {
    return *un;
  }

  Unstructured operator()(
      const std::shared_ptr<const TextAttributes>& textAttributes) const {
    return textAttributes->asUnstructured();
  }

  Unstructured operator()(
      const std::shared_ptr<const LayerEffects>& layerEffects) const {
    return layerEffects->asUnstructured();
  }

  Unstructured operator()(const std::shared_ptr<const Path>& path) const {
    return path->asUnstructured();
  }

  Unstructured operator()(
      const std::shared_ptr<const PatchIndexPath>& p) const {
    return Unstructured(ID(p->legacyPatchID()));
  }

  Unstructured operator()(const Unstructured::Resource resource) const {
    return Unstructured(resource);
  }

  Unstructured operator()(
      const std::shared_ptr<const GradientColor>& gradientColor) const {
    if (!gradientColor || gradientColor->isEmpty()) {
      return Unstructured::empty();
    }

    Unstructured::Array stopsArray;
    for (const auto& gradientStop : gradientColor->gradientStops) {
      rgba colorRgba = {
          gradientStop.color.red(),
          gradientStop.color.green(),
          gradientStop.color.blue(),
          gradientStop.color.alpha()};
      stopsArray.emplace_back(
          Unstructured::Map{
              {"color", Unstructured(RGBATOHEX(colorRgba, true))},
              {"progress", Unstructured(gradientStop.position)},
          });
    }

    std::string typeStr = "none";
    if (gradientColor->type == GradientColorType::LINEAR) {
      typeStr = "linear";
    } else if (gradientColor->type == GradientColorType::RADIAL) {
      typeStr = "radial";
    }

    Unstructured::Map gradientMap;
    gradientMap["type"] = Unstructured(typeStr);
    gradientMap["startPoint"] = Unstructured(
        Unstructured::Map{
            {"x", Unstructured(gradientColor->startPosition.x)},
            {"y", Unstructured(gradientColor->startPosition.y)},
        });
    gradientMap["endPoint"] = Unstructured(
        Unstructured::Map{
            {"x", Unstructured(gradientColor->endPosition.x)},
            {"y", Unstructured(gradientColor->endPosition.y)},
        });
    gradientMap["stops"] = Unstructured(std::move(stopsArray));
    gradientMap["ratio"] = Unstructured(gradientColor->ratio);

    // Add X-Y-Z-W values for backward compatibility
    if (gradientColor->type == GradientColorType::NONE &&
        gradientColor->gradientStops.size() == 1) {
      // Solid color: use color values
      const auto& color = gradientColor->gradientStops[0].color;
      gradientMap["X"] = Unstructured(color.x);
      gradientMap["Y"] = Unstructured(color.y);
      gradientMap["Z"] = Unstructured(color.z);
      gradientMap["W"] = Unstructured(color.w);
    } else {
      // Gradient: use default zero values
      gradientMap["X"] = Unstructured(0.0);
      gradientMap["Y"] = Unstructured(0.0);
      gradientMap["Z"] = Unstructured(0.0);
      gradientMap["W"] = Unstructured(0.0);
    }

    return Unstructured(std::move(gradientMap));
  }

  template <typename Default>
  Unstructured operator()(const Default&) const {
    return Unstructured::empty();
  }
};
} // namespace

Unstructured Value::asUnstructuredCopy() const {
  return boost::apply_visitor(AsUnstructuredVisitor(), repr);
}

namespace {
struct AsUnstructuredRefVisitor
    : public boost::static_visitor<const Unstructured&> {
  const Unstructured& operator()(
      const std::shared_ptr<const Unstructured>& un) const {
    return *un;
  }

  template <typename Default>
  Unstructured operator()(const Default&) const {
    return Unstructured::empty();
  }
};
} // namespace

const Unstructured& Value::asUnstructuredRef() const {
  return boost::apply_visitor(AsUnstructuredRefVisitor(), repr);
}

Value::UnstructuredRefOrCopy Value::asUnstructuredRefOrCopy(void) const {
  if (type() == Type::UNSTRUCTURED) {
    return Value::UnstructuredRefOrCopy(asUnstructuredRef());
  } else {
    return Value::UnstructuredRefOrCopy(asUnstructuredCopy());
  }
}

namespace {
struct AsDimensionVisitor : public boost::static_visitor<Dimension> {
  Dimension operator()(const Dimension& dimension) const {
    return dimension;
  }

  Dimension operator()(const Bool b) const {
    return DimensionMake(b);
  }

  Dimension operator()(const Float f) const {
    return DimensionMake(f);
  }

  Dimension operator()(const Integer x) const {
    return DimensionMake(static_cast<Float>(x));
  }

  Dimension operator()(const FloatVec2& fv) const {
    return DimensionMake(fv.x);
  }

  Dimension operator()(const FloatVec3& fv) const {
    return DimensionMake(fv.x);
  }

  Dimension operator()(const FloatVec4& fv) const {
    return DimensionMake(fv.x);
  }

  Dimension operator()(const DimensionVec2& v2) const {
    return v2.x;
  }

  Dimension operator()(const Spacing& spacing) const {
    return DimensionMake(spacing.asScalar());
  }

  Dimension operator()(const SpacingVec2& spacingVec2) const {
    return DimensionMake(spacingVec2.asScalar());
  }

  Dimension operator()(const std::shared_ptr<const Unstructured>& un) const {
    return *un;
  }

  Dimension operator()(const std::shared_ptr<const std::string>& value) const {
    return DimensionMake(*value);
  }

  template <typename Default>
  Dimension operator()(const Default&) const {
    return Dimension();
  }
};
} // namespace

Value::operator Dimension() const {
  return boost::apply_visitor(AsDimensionVisitor(), repr);
}

namespace {
struct AsDimensionVec2Visitor : public boost::static_visitor<DimensionVec2> {
  DimensionVec2 operator()(const DimensionVec2& dimensionVec2) const {
    return dimensionVec2;
  }

  DimensionVec2 operator()(const Float f) const {
    return DimensionVec2(DimensionMake(f), DimensionMake(f));
  }

  DimensionVec2 operator()(const Integer x) const {
    const auto d = DimensionMake(static_cast<Float>(x));
    return DimensionVec2(d, d);
  }

  DimensionVec2 operator()(const Bool b) const {
    return DimensionVec2(DimensionMake(b), DimensionMake(b));
  }

  DimensionVec2 operator()(const FloatVec2& fv) const {
    return DimensionVec2(DimensionMake(fv.x), DimensionMake(fv.y));
  }

  // Casting from FloatVec3 will drop the value for Z
  DimensionVec2 operator()(const FloatVec3& fv) const {
    return DimensionVec2(DimensionMake(fv.x), DimensionMake(fv.y));
  }

  // Casting from FloatVec4 will drop the values for Z and W
  DimensionVec2 operator()(const FloatVec4& fv) const {
    return DimensionVec2(DimensionMake(fv.x), DimensionMake(fv.y));
  }

  DimensionVec2 operator()(const Dimension& d) const {
    return DimensionVec2(d, d);
  }

  DimensionVec2 operator()(const Spacing& spacing) const {
    const Dimension d = DimensionMake(spacing.asScalar());
    return DimensionVec2(d, d);
  }

  DimensionVec2 operator()(const SpacingVec2& spacingVec2) const {
    return DimensionVec2(
        DimensionMake(spacingVec2.x.asScalar()),
        DimensionMake(spacingVec2.y.asScalar()));
  }

  DimensionVec2 operator()(
      const std::shared_ptr<const Unstructured>& un) const {
    return *un;
  }

  DimensionVec2 operator()(
      const std::shared_ptr<const std::string>& value) const {
    Dimension dimension = DimensionMake(*value);
    return DimensionVec2(dimension, dimension);
  }

  template <typename Default>
  DimensionVec2 operator()(const Default&) const {
    return DimensionVec2();
  }
};
} // namespace

Value::operator DimensionVec2() const {
  return boost::apply_visitor(AsDimensionVec2Visitor(), repr);
}

namespace {
struct AsSpacingVisitor : public boost::static_visitor<Spacing> {
  Spacing operator()(const Spacing& spacing) const {
    return spacing;
  }

  Spacing operator()(const Float f) const {
    return SpacingMake(f);
  }

  Spacing operator()(const Integer x) const {
    return SpacingMake(static_cast<Float>(x));
  }

  Spacing operator()(const Bool b) const {
    return SpacingMake(b);
  }

  Spacing operator()(const FloatVec2& fv) const {
    return SpacingMake(fv.x);
  }

  Spacing operator()(const FloatVec3& fv) const {
    return SpacingMake(fv.x);
  }

  Spacing operator()(const FloatVec4& fv) const {
    return SpacingMake(fv.x);
  }

  Spacing operator()(const SpacingVec2& v2) const {
    return v2.x;
  }

  Spacing operator()(const Dimension& dimension) const {
    return SpacingMake(dimension.asScalar());
  }

  Spacing operator()(const DimensionVec2& dimensionVec2) const {
    return SpacingMake(dimensionVec2.asScalar());
  }

  Spacing operator()(const std::shared_ptr<const Unstructured>& un) const {
    return *un;
  }

  template <typename Default>
  Spacing operator()(const Default&) const {
    return Spacing();
  }
};
} // namespace

Value::operator Spacing() const {
  return boost::apply_visitor(AsSpacingVisitor(), repr);
}

namespace {
struct AsSpacingVec2Visitor : public boost::static_visitor<SpacingVec2> {
  SpacingVec2 operator()(const SpacingVec2& spacingVec2) const {
    return spacingVec2;
  }

  SpacingVec2 operator()(const Bool b) const {
    return SpacingVec2(SpacingMake(b), SpacingMake(b));
  }

  SpacingVec2 operator()(const Float f) const {
    return SpacingVec2(SpacingMake(f), SpacingMake(f));
  }

  SpacingVec2 operator()(const Integer x) const {
    const auto s = SpacingMake(static_cast<Float>(x));
    return SpacingVec2(s, s);
  }

  SpacingVec2 operator()(const FloatVec2& fv) const {
    return SpacingVec2(SpacingMake(fv.x), SpacingMake(fv.y));
  }

  // Casting from FloatVec3 will drop the value for Z
  SpacingVec2 operator()(const FloatVec3& fv) const {
    return SpacingVec2(SpacingMake(fv.x), SpacingMake(fv.y));
  }

  // Casting from FloatVec4 will drop the values for Z and W
  SpacingVec2 operator()(const FloatVec4& fv) const {
    return SpacingVec2(SpacingMake(fv.x), SpacingMake(fv.y));
  }

  SpacingVec2 operator()(const Spacing& s) const {
    return SpacingVec2(s, s);
  }

  SpacingVec2 operator()(const Dimension& dimension) const {
    const Spacing s = SpacingMake(dimension.asScalar());
    return SpacingVec2(s, s);
  }

  SpacingVec2 operator()(const DimensionVec2& dimensionVec2) const {
    return SpacingVec2(
        SpacingMake(dimensionVec2.x.asScalar()),
        SpacingMake(dimensionVec2.y.asScalar()));
  }

  SpacingVec2 operator()(const std::shared_ptr<const Unstructured>& un) const {
    return *un;
  }

  template <typename Default>
  SpacingVec2 operator()(const Default&) const {
    return SpacingVec2();
  }
};
} // namespace

Value::operator SpacingVec2() const {
  return boost::apply_visitor(AsSpacingVec2Visitor(), repr);
}

Value Value::asType(Type t) const {
  switch (t) {
    case Type::FLOAT:
      return Float(*this);
    case Type::VEC2:
      return FloatVec2(*this);
    case Type::VEC3:
      return FloatVec3(*this);
    case Type::VEC4:
      return FloatVec4(*this);
    case Type::INTEGER:
      return Integer(*this);
    case Type::BOOLEAN:
      return Bool(*this);
    case Type::IMAGE:
      return Image(*this);
    case Type::VIDEO:
      return Video(*this);
    case Type::SOUND:
      return Sound(*this);
    case Type::PATH:
      return Path(*this);
    case Type::PATCH_INDEX_PATH:
      return PatchIndexPath(*this);
    case Type::STRING:
      return std::string(*this);
    case Type::UNSTRUCTURED:
      return Unstructured(*this);
    case Type::DATAFILE:
      return DataFile(*this);
    case Type::SCRIPT:
      return Script(*this);
    case Type::KEYFRAMES:
      return Keyframes(*this);
    case Type::DIMENSION:
      return Dimension(*this);
    case Type::DIMENSION_VEC2:
      return DimensionVec2(*this);
    case Type::SPACING:
      return Spacing(*this);
    case Type::SPACING_VEC2:
      return SpacingVec2(*this);
    case Type::TEXT_ATTRIBUTES:
      return TextAttributes(*this);
    case Type::LAYER_EFFECTS:
      return LayerEffects(*this);
    case Type::PHOTO_LIBRARY_ASSET:
      return PhotoLibraryAsset(*this);
    case Type::SPARK_EFFECT:
      return SparkEffect(*this);
    case Type::LOTTIE_ANIMATION:
      return LottieAnimation(*this);
    case Type::MODEL_3D:
      return Model3D(*this);
    case Type::RAW_DATA:
      return Value(RawData(*this));
    case Type::COLOR:
      return Value(GradientColor(*this));
  }
}

std::ostream& operator<<(std::ostream& os, const Value& value) {
  os << to_string(value);
  return os;
}

const Value& nullValue() {
  static Value v;
  static std::once_flag t;
  std::call_once(t, []() { v = false; });
  return v;
}

PortID Value::sourcePortID(void) const {
  return sourcePortID_;
}

void Value::setSourcePortIDIfNotSet(const PortID sourcePortID) {
  if (sourcePortID_ == IDInvalid) {
    sourcePortID_ = sourcePortID;
  }
}

void Value::setSourcePortID(const PortID sourcePortID) {
  sourcePortID_ = sourcePortID;
}

FrameNumber Value::forcedDirtyOnFrameNumber(void) const {
  return forcedDirtyOnFrameNumber_;
}

void Value::setForcedDirtyOnFrameNumber(const FrameNumber frameNumber) {
  forcedDirtyOnFrameNumber_ = frameNumber;
}

/// Recursively looks inside Unstructured to find resources references via ID or
/// ResourceReference.
static void _addUnstructuredIfPossiblyAResource(
    const Unstructured& unstructured,
    folly::F14FastSet<ID>& result) {
  switch (unstructured.type()) {
    case Unstructured::Type::MAP: {
      // Recurse to look for potential resource identifiers.
      const auto& map = unstructured.asMap();
      for (const auto& pair : map) {
        _addUnstructuredIfPossiblyAResource(pair.second, result);
      }
    } break;

    case Unstructured::Type::ARRAY: {
      // Recurse to look for potential resource identifiers.
      const auto& arr = unstructured.asArray();
      for (const auto& sub : arr) {
        _addUnstructuredIfPossiblyAResource(sub, result);
      }
    } break;

    case Unstructured::Type::RESOURCE_REFERENCE:
      // These are specifically references to resources.
      result.insert(unstructured.asResource().identifier);
      break;

    case Unstructured::Type::ID:
      // Data files and script files are resources which are stored as
      // Unstructured. We can't tell if they are resources, so we add them all.
      // This might mean that result has extra entries. Resource IDs are random
      // 64 bits, so we shouldn't need to worry about a resource being
      // mistakenly counted as used because of a conflicting ID.
      result.insert(unstructured.asId());
      break;

    case Unstructured::Type::INTEGER:
    case Unstructured::Type::FLOAT:
    case Unstructured::Type::BOOLEAN:
    case Unstructured::Type::STRING:
    case Unstructured::Type::UNDEFINED:
      // These cannot contain resource identifiers.
      break;
  }
}

folly::F14FastSet<ID> Value::referencedResourceIDs(void) const {
  folly::F14FastSet<ID> referencedResourceIDs;
  addReferencedResourceIDs(referencedResourceIDs);
  return referencedResourceIDs;
}

void Value::addReferencedResourceIDs(
    folly::F14FastSet<ID>& referencedResourceIDs) const {
  const Type t = type();
  if (typeIsResource(t)) {
    referencedResourceIDs.insert((ID) * this);
  } else if (t == Type::UNSTRUCTURED) {
    _addUnstructuredIfPossiblyAResource(
        asUnstructuredRef(), referencedResourceIDs);
  }
}

namespace {
struct HashVisitor : public boost::static_visitor<size_t> {
  size_t operator()(Integer x) const {
    size_t seed = 0;
    diamond::hash_combine(seed, x);
    return seed;
  }

  size_t operator()(const Float f) const {
    size_t seed = 0;
    diamond::hash_combine(seed, f);
    return seed;
  }

  size_t operator()(const FloatVec2& fv) const {
    size_t seed = 0;
    diamond::hash_combine(seed, fv);
    return seed;
  }

  size_t operator()(const FloatVec3& fv) const {
    size_t seed = 0;
    diamond::hash_combine(seed, fv);
    return seed;
  }

  size_t operator()(const FloatVec4& fv) const {
    size_t seed = 0;
    diamond::hash_combine(seed, fv);
    return seed;
  }

  size_t operator()(Bool b) const {
    size_t seed = 0;
    diamond::hash_combine(seed, b);
    return seed;
  }

  size_t operator()(const Value::Resource& r) const {
    size_t seed = 0;
    diamond::hash_combine(seed, r);
    return seed;
  }

  size_t operator()(const std::shared_ptr<const Path>& path) const {
    size_t seed = 0;
    diamond::hash_combine(seed, *path);
    return seed;
  }

  size_t operator()(const std::shared_ptr<const Unstructured>& un) const {
    size_t seed = 0;
    diamond::hash_combine(seed, *un);
    return seed;
  }

  size_t operator()(const std::shared_ptr<const TextAttributes>& ta) const {
    size_t seed = 0;
    diamond::hash_combine(seed, *ta);
    return seed;
  }

  size_t operator()(const std::shared_ptr<const LayerEffects>& le) const {
    size_t seed = 0;
    diamond::hash_combine(seed, *le);
    return seed;
  }

  size_t operator()(const Dimension& dimension) const {
    size_t seed = 0;
    diamond::hash_combine(seed, dimension);
    return seed;
  }

  size_t operator()(const DimensionVec2& dimension) const {
    size_t seed = 0;
    diamond::hash_combine(seed, dimension);
    return seed;
  }

  size_t operator()(const Spacing& spacing) const {
    size_t seed = 0;
    diamond::hash_combine(seed, spacing);
    return seed;
  }

  size_t operator()(const SpacingVec2& spacing) const {
    size_t seed = 0;
    diamond::hash_combine(seed, spacing);
    return seed;
  }

  size_t operator()(const std::shared_ptr<const std::string>& s) const {
    size_t seed = 0;
    diamond::hash_combine(seed, *s);
    return seed;
  }

  size_t operator()(const std::shared_ptr<const PatchIndexPath>& path) const {
    size_t seed = 0;
    diamond::hash_combine(seed, *path);
    return seed;
  }

  size_t operator()(const std::shared_ptr<const RawData>& rawData) const {
    size_t seed = 0;
    diamond::hash_combine(seed, *rawData);
    return seed;
  }

  size_t operator()(
      const std::shared_ptr<const GradientColor>& gradientColor) const {
    size_t seed = 0;
    diamond::hash_combine(seed, *gradientColor);
    return seed;
  }
};
} // namespace

size_t Value::hash(void) const {
  return boost::apply_visitor(HashVisitor(), repr);
}
} // namespace diamond::engine

size_t std::hash<diamond::engine::Value>::operator()(
    const diamond::engine::Value& value) const {
  return value.hash();
}
