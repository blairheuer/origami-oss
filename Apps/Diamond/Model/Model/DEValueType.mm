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

#import "DEValueType.h"

#import <unordered_set>

#import <Foundation/Foundation.h>

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/DDefines.h>

#import "DETypeInfo.h"
#import "DETypeInfo+Factories.h"

const DEOpaque DEOpaqueInvalid = 0;

// This file is complied as c++ so we can store ObjC strings in the LUT

static DEValueSubtype s(const DEValueSubtypeFloat v)
{
  return {.floatSubtype = v};
}

static DEValueSubtype s(const DEValueSubtypeBool v)
{
  return {.boolSubtype = v};
}

static DEValueSubtype s(const DEValueSubtypeString v)
{
  return {.stringSubtype = v};
}

static DEValueSubtype s(const DEValueSubtypeInteger v)
{
  return {.integerSubtype = v};
}

static DEValueSubtype s(const DEValueSubtypeUnstructured v)
{
  return {.unstructuredSubtype = v};
}

static DEValueSubtype s(const DEValueSubtypePatchIndexPath v)
{
  return {.patchIndexPathSubtype = v};
}

static DEValueSubtype s(const DEValueSubtypeColor v)
{
  return {.colorSubtype = v};
}

static DEValueSubtype s(const diamond::engine::Subtype v)
{
  return {.raw = v};
}

// NOTE: Always put the Generic subtype after other subtypes, since we will use that value
// when the type matches as a fallback for not having specified a more specific value for
// a given subtype.
struct {
  DEValueType type;
  DEValueSubtype subtype;
  NSString *string;
} DEValueTypeLUT[] = {
  {DEValueType::FLOAT, s(DEValueSubtypeFloat::Rotation), @"Rotation"},
  {DEValueType::FLOAT, s(DEValueSubtypeFloat::Angle), @"Rotation"},
  {DEValueType::FLOAT, s(DEValueSubtypeFloat::Generic), @"Number"},
  {DEValueType::FLOAT, s(DEValueSubtypeFloat::Percent), @"Progress"},
  {DEValueType::FLOAT, s(DEValueSubtypeFloat::Duration), @"Duration"},

  {DEValueType::VEC2, s(DEValueSubtypeFloat::Position), @"Position"},
  {DEValueType::DIMENSION, s(0), @"Size Axis"},
  {DEValueType::DIMENSION_VEC2, s(0), @"Size"},
  {DEValueType::SPACING, s(0), @"Space Axis"},
  {DEValueType::SPACING_VEC2, s(0), @"Spacing"},
  {DEValueType::VEC2, s(DEValueSubtypeFloat::Anchor), @"Anchor"},

  {DEValueType::VEC3, s(DEValueSubtypeFloat::Position), @"Point 3D"},
  {DEValueType::VEC3, s(DEValueSubtypeFloat::Rotation), @"Rotation 3D"},
  {DEValueType::VEC3, s(DEValueSubtypeFloat::Angle), @"Rotation 3D"},
  {DEValueType::VEC3, s(DEValueSubtypeFloat::Generic), @"Point 3D"},

  {DEValueType::VEC4, s(DEValueSubtypeFloat::Position), @"Point 4D"},
  {DEValueType::VEC4, s(DEValueSubtypeFloat::Edges), @"Edges"},
  {DEValueType::VEC4, s(DEValueSubtypeFloat::CornerRadius), @"Corner Radius"},
  {DEValueType::VEC4, s(DEValueSubtypeFloat::Generic), @"Point 4D"},

  {DEValueType::INTEGER, s(DEValueSubtypeInteger::Enum), @"Enum"},
  {DEValueType::INTEGER, s(DEValueSubtypeInteger::LoopIndex), @"Loop Index"},
  {DEValueType::INTEGER, s(DEValueSubtypeInteger::Generic), @"Index"},
  {DEValueType::INTEGER, s(DEValueSubtypeInteger::PositionTypeEnum), @"Position Type"},

  {DEValueType::BOOLEAN, s(DEValueSubtypeBool::Pulse), @"Pulse"},
  {DEValueType::BOOLEAN, s(DEValueSubtypeFloat::Generic), @"Boolean"},

  {DEValueType::IMAGE, s(0), @"Image"},
  {DEValueType::VIDEO, s(0), @"Video"},
  {DEValueType::SOUND, s(0), @"Sound"},
  {DEValueType::MODEL_3D, s(0), @"3D Model"},
  {DEValueType::KEYFRAMES, s(0), @"Keyframes"},
  {DEValueType::PHOTO_LIBRARY_ASSET, s(0), @"Photo Library Asset"},
  {DEValueType::SPARK_EFFECT, s(0), @"Spark Effect"},
  {DEValueType::LOTTIE_ANIMATION, s(0), @"Lottie Animation"},
  {DEValueType::LAYER_EFFECTS, s(0), @"Layer Effects"},

  {DEValueType::STRING, s(DEValueSubtypeString::Font), @"Font"},
  {DEValueType::STRING, s(DEValueSubtypeString::Keystroke), @"Keystroke"},
  {DEValueType::STRING, s(DEValueSubtypeString::Generic), @"Text"},

  {DEValueType::PATH, s(0), @"Bezier"},

  {DEValueType::UNSTRUCTURED, s(DEValueSubtypeUnstructured::Font), @"Font"},
  {DEValueType::UNSTRUCTURED, s(DEValueSubtypeUnstructured::Generic), @"JSON"},
  {DEValueType::UNSTRUCTURED, s(DEValueSubtypeUnstructured::LayerID), @"Layer"},

  {DEValueType::PATCH_INDEX_PATH, s(DEValueSubtypePatchIndexPath::Connection), @"Connection"},

  {DEValueType::RAW_DATA, s(0), @"Raw Data"},

  {DEValueType::COLOR, s(DEValueSubtypeColor::SolidOnly), @"Color (solid only)"},
  {DEValueType::COLOR, s(DEValueSubtypeColor::Generic), @"Color"},
};

bool DEValueTypeIsFloat(const DEValueType t)
{
  switch (t) {
    case DEValueType::FLOAT:
    case DEValueType::VEC2:
    case DEValueType::VEC3:
    case DEValueType::VEC4:
    case DEValueType::DIMENSION:
    case DEValueType::DIMENSION_VEC2:
    case DEValueType::SPACING:
    case DEValueType::SPACING_VEC2:
    case DEValueType::COLOR:
      return true;
    case DEValueType::BOOLEAN:
    case DEValueType::INTEGER:
    case DEValueType::IMAGE:
    case DEValueType::VIDEO:
    case DEValueType::SOUND:
    case DEValueType::MODEL_3D:
    case DEValueType::PATH:
    case DEValueType::STRING:
    case DEValueType::UNSTRUCTURED:
    case DEValueType::DATAFILE:
    case DEValueType::SCRIPT:
    case DEValueType::TEXT_ATTRIBUTES:
    case DEValueType::KEYFRAMES:
    case DEValueType::PHOTO_LIBRARY_ASSET:
    case DEValueType::PATCH_INDEX_PATH:
    case DEValueType::SPARK_EFFECT:
    case DEValueType::LAYER_EFFECTS:
    case DEValueType::LOTTIE_ANIMATION:
    case DEValueType::RAW_DATA:
      return false;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEValueType, t);
  }
}

NSString *_Nullable NSStringFromDEValueType(DEValueType t, DEValueSubtype s)
{
  NSString *firstGenericTypeName;
  for (const auto &valueTypeEntry : DEValueTypeLUT) {
    if (valueTypeEntry.type == t) {
      if (DEValueSubtypesAreEqual(valueTypeEntry.subtype, s)) {
        return valueTypeEntry.string;
      } else if (valueTypeEntry.subtype.raw == diamond::engine::SubtypeGeneric) {
        firstGenericTypeName = valueTypeEntry.string;
      }
    }
  }
  return firstGenericTypeName; // Will be nil if no type match found
}

DEValueType DEValueTypeFromString(NSString *string)
{
  for (const auto &valueTypeEntry : DEValueTypeLUT) {
    if ([valueTypeEntry.string isEqualToString:string]) {
      return valueTypeEntry.type;
    }
  }
  return DEValueType::IMAGE;
}

#pragma mark - Checks

BOOL DEValueTypeIsEnum(DEValueType t, DEValueSubtype subtype)
{
  return t == DEValueType::INTEGER && subtype.integerSubtype == DEValueSubtypeInteger::Enum;
}

BOOL DEValueTypeIsPositionType(DEValueType t, DEValueSubtype subtype)
{
  return t == DEValueType::INTEGER && subtype.integerSubtype == DEValueSubtypeInteger::PositionTypeEnum;
}

BOOL DEValueTypeIsLayerID(DEValueType type, DEValueSubtype subtype)
{
  return type == DEValueType::UNSTRUCTURED && subtype.unstructuredSubtype == DEValueSubtypeUnstructured::LayerID;
}

BOOL DEValueTypeIsPulse(DEValueType type, DEValueSubtype subtype)
{
  return type == DEValueType::BOOLEAN && subtype.boolSubtype == DEValueSubtypeBool::Pulse;
}

BOOL DEValueTypeIsConnection(DEValueType type, DEValueSubtype subtype)
{
  return type == DEValueType::PATCH_INDEX_PATH &&
    subtype.patchIndexPathSubtype == DEValueSubtypePatchIndexPath::Connection;
}

BOOL DEValueTypeIsSolidOnlyColor(DEValueType type, DEValueSubtype subtype)
{
  return type == DEValueType::COLOR && subtype.colorSubtype == DEValueSubtypeColor::SolidOnly;
}

#pragma mark - Helpers

BOOL DEValueTypeSupportsMinAndMax(const DEValueType t, const DEValueSubtype subtype)
{
  return t == DEValueType::FLOAT || t == DEValueType::INTEGER;
}

DEValueSubtype DEValueSubtypeFromString(NSString *string)
{
  for (const auto &valueTypeEntry : DEValueTypeLUT) {
    if ([valueTypeEntry.string isEqualToString:string]) {
      return valueTypeEntry.subtype;
    }
  }
  return {};
}

D_EXTERN NSDictionary<NSString *, DETypeInfo *> *DEAllValueTypesByName()
{
  NSMutableDictionary *map = [NSMutableDictionary dictionary];
  for (const auto &valueTypeEntry : DEValueTypeLUT) {
    if (!DEVariantSupported(valueTypeEntry.type, valueTypeEntry.subtype)) {
      continue;
    }

    const auto name = valueTypeEntry.string;

    // For now exclude duplicates
    DETypeInfo *info = map[name];
    if (info) {
      continue;
    }

    map[name] = [DETypeInfo typeInfoWithType:valueTypeEntry.type subtype:valueTypeEntry.subtype];
  }
  return map;
}

/// Whether a specific type/subtype combination should be supported for changing patches.
/// Return NO for things that may exist for old compositions, but should not be used.
D_EXTERN bool DEVariantSupported(DEValueType type, DEValueSubtype subtype)
{
  switch (type) {
    case DEValueType::FLOAT:
    case DEValueType::VEC2:
    case DEValueType::VEC3:
    case DEValueType::VEC4:
    case DEValueType::INTEGER:
    case DEValueType::BOOLEAN:
    case DEValueType::IMAGE:
    case DEValueType::VIDEO:
    case DEValueType::SOUND:
    case DEValueType::MODEL_3D:
    case DEValueType::PATH:
    case DEValueType::PATCH_INDEX_PATH:
    case DEValueType::STRING:
    case DEValueType::DATAFILE:
    case DEValueType::SCRIPT:
    case DEValueType::DIMENSION:
    case DEValueType::DIMENSION_VEC2:
    case DEValueType::SPACING:
    case DEValueType::SPACING_VEC2:
    case DEValueType::TEXT_ATTRIBUTES:
    case DEValueType::PHOTO_LIBRARY_ASSET:
    case DEValueType::UNSTRUCTURED:
    case DEValueType::LOTTIE_ANIMATION:
    case DEValueType::RAW_DATA:
    case DEValueType::COLOR:
      return YES;
    case DEValueType::KEYFRAMES:
    case DEValueType::SPARK_EFFECT:
    case DEValueType::LAYER_EFFECTS:
      return NO;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEValueType, type);
  }
}

BOOL DEValueSubtypeIsGeneric(DEValueSubtype subtype)
{
  return subtype.raw == diamond::engine::SubtypeGeneric;
}

BOOL DEValueSubtypesAreEqual(DEValueSubtype a, DEValueSubtype b)
{
  return a.raw == b.raw;
}

DETypeInfo *DETypeInfoForLegacyTypeInfo(DETypeInfo *typeInfo)
{
  if (typeInfo.type == DEValueType::VEC2 && typeInfo.subtype.floatSubtype == DEValueSubtypeFloat::Size) {
    return [DETypeInfo typeInfoWithType:DEValueType::DIMENSION_VEC2];
  }

  return typeInfo;
}

NSUInteger DEValueTypeNumberOfComponents(DEValueType type)
{
  if (type == DEValueType::VEC2 || type == DEValueType::DIMENSION_VEC2 || type == DEValueType::SPACING_VEC2) {
    return 2;
  } else if (type == DEValueType::VEC3) {
    return 3;
  } else if (type == DEValueType::VEC4) {
    return 4;
  }
  return 1;
}

bool DEValueTypeIsVector(DEValueType t)
{
  return (t >= DEValueType::VEC2 && t <= DEValueType::VEC4) || t == DEValueType::DIMENSION_VEC2 ||
    t == DEValueType::SPACING_VEC2;
};

bool DEValueTypeCanBindComponents(DEValueType t, DEValueSubtype s)
{
  return (t == DEValueType::VEC2 && s.floatSubtype != DEValueSubtypeFloat::Anchor) || t == DEValueType::VEC3 ||
    t == DEValueType::VEC4 || t == DEValueType::DIMENSION_VEC2 || t == DEValueType::SPACING_VEC2;
  // Don't allow binding individual color components
};
