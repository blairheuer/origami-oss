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

#import "DEValue.h"

#import <Common/DRColor+MainColorSpace.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <EngineTypeAdapter/unstructuredToObjc.h>
#import <Model/DEPatchIndexPathModel.h>
#import <Model/DEPathModel.h>
#import <Model/DETextAttributesModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValueFormatter.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/DDefines.h>
#import <Utils/DESafeAccess.h>
#import <diamond/foundation/PatchIndexPath.h>
#import <diamond/foundation/dmath.h>
#import <diamond/utils/dflags.h>

using namespace diamond::engine;

@implementation DEValue {
  Value _engineValue;
  id _obj;
  std::optional<NSUInteger> _hash;
}

@synthesize subtype = _hint;

- (const diamond::engine::Value &)engineValue
{
  return _engineValue;
}

- (DEValueType)type
{
  return _engineValue.type();
}

+ (instancetype)valueWithEngineValue:(diamond::engine::Value)engineValue
{
  DEValue *retVal = [self new];
  if (!retVal) {
    return nil;
  }

  // Copy the engine Value onto the new DEValue.
  retVal->_engineValue = std::move(engineValue);

  // Some types have an object representation that we need to grab.
  switch (retVal->_engineValue.type()) {
    case DEValueType::UNSTRUCTURED: {
      const auto uu = retVal->_engineValue.asUnstructuredRefOrCopy();
      retVal->_obj = diamond::engine::objectFromUnstructured(uu.unstructured);
      break;
    }

    case DEValueType::STRING:
      retVal->_obj = diamond::toNSString(retVal->_engineValue);
      break;

    case DEValueType::PATH:
      retVal->_obj = [DEPathModel modelWithEnginePath:retVal->_engineValue];
      break;

    case DEValueType::PATCH_INDEX_PATH:
      retVal->_obj = [DEPatchIndexPathModel modelWithEnginePatchIndexPath:retVal->_engineValue];
      break;

    case DEValueType::TEXT_ATTRIBUTES:
      retVal->_obj = [DETextAttributesModel modelWithEngineTextAttributes:retVal->_engineValue];
      break;

    case DEValueType::FLOAT:
    case DEValueType::INTEGER:
    case DEValueType::BOOLEAN:
    case DEValueType::VEC2:
    case DEValueType::VEC3:
    case DEValueType::VEC4:
    case DEValueType::DIMENSION:
    case DEValueType::DIMENSION_VEC2:
    case DEValueType::SPACING:
    case DEValueType::SPACING_VEC2:
    case DEValueType::IMAGE:
    case DEValueType::VIDEO:
    case DEValueType::SOUND:
    case DEValueType::DATAFILE:
    case DEValueType::SCRIPT:
    case DEValueType::KEYFRAMES:
    case DEValueType::PHOTO_LIBRARY_ASSET:
    case DEValueType::SPARK_EFFECT:
    case DEValueType::LOTTIE_ANIMATION:
    case DEValueType::LAYER_EFFECTS:
    case DEValueType::RAW_DATA:
    case DEValueType::MODEL_3D:
    case DEValueType::COLOR:
    default:
      // No special casing for for _obj for this type.
      break;
  }

  return retVal;
}

+ (instancetype)valueWithFloat:(DEFloat)unsafeValue
{
  const auto value = diamond::engine::killNaNs(unsafeValue);
  return [self valueWithEngineValue:Value(value)];
}

+ (instancetype)valueWithFloatVec2:(DEFloatVec2)unsafeValue
{
  const auto value = diamond::engine::killNaNs(unsafeValue);
  return [self valueWithEngineValue:Value(value)];
}

+ (instancetype)valueWithFloatVec3:(DEFloatVec3)unsafeValue
{
  const auto value = diamond::engine::killNaNs(unsafeValue);
  return [self valueWithEngineValue:Value(value)];
}

+ (instancetype)valueWithFloatVec4:(DEFloatVec4)unsafeValue
{
  const auto value = diamond::engine::killNaNs(unsafeValue);
  return [self valueWithEngineValue:Value(value)];
}

+ (instancetype)valueWithInteger:(DEInteger)value
{
  return [self valueWithEngineValue:Value(value)];
}

+ (instancetype)valueWithBool:(DEBool)value
{
  return [self valueWithEngineValue:Value(value)];
}

+ (instancetype)valueWithPulse:(DEBool)value
{
  DEValue *retVal = [self valueWithBool:value];
  if (!retVal) {
    return nil;
  }
  retVal->_hint.boolSubtype = DEValueSubtypeBool::Pulse;
  return retVal;
}

+ (instancetype)valueWithImage:(DEOpaque)identifier
{
  return [self valueWithEngineValue:Value::Image(identifier)];
}

+ (instancetype)valueWithVideo:(DEOpaque)identifier
{
  return [self valueWithEngineValue:Value::Video(identifier)];
}

+ (instancetype)valueWithSound:(DEOpaque)identifier
{
  return [self valueWithEngineValue:Value::Sound(identifier)];
}

+ (instancetype)valueWithKeyframes:(DEOpaque)identifier
{
  return [self valueWithEngineValue:Value::Keyframes(identifier)];
}

+ (instancetype)valueWithSparkEffect:(DEOpaque)identifier
{
  return [self valueWithEngineValue:Value::SparkEffect(identifier)];
}

+ (instancetype)valueWithLottieAnimation:(DEOpaque)identifier
{
  return [self valueWithEngineValue:Value::LottieAnimation(identifier)];
}

+ (instancetype)valueWith3DModel:(DEOpaque)identifier
{
  return [self valueWithEngineValue:Value::Model3D(identifier)];
}

+ (instancetype)valueWithPhotoLibraryAsset:(DEOpaque)identifier
{
  return [self valueWithEngineValue:Value::PhotoLibraryAsset(identifier)];
}

+ (instancetype)valueWithPath:(DEPathModel *)pathModel
{
  // NOTE: Do not use valueWithEngineValue: as it will create the _obj from the value,
  // but we already have the DEPathModel.
  DEValue *retVal = [self new];
  if (!retVal) {
    return nil;
  }
  if (pathModel) {
    retVal->_engineValue = Value(pathModel.enginePath);
  } else {
    retVal->_engineValue = Value(*(diamond::engine::Path::empty()));
  }
  retVal->_obj = pathModel;
  return retVal;
}

+ (instancetype)valueWithPatchIndexPath:(DEPatchIndexPathModel *)patchIndexPathModel
{
  // NOTE: Do not use valueWithEngineValue: as it will create the _obj from the value,
  // but we already have the DEPatchIndexPathModel.
  DEValue *retVal = [self new];
  if (!retVal) {
    return nil;
  }
  if (patchIndexPathModel) {
    retVal->_engineValue = Value(patchIndexPathModel.enginePatchIndexPath);
  } else {
    retVal->_engineValue = Value(diamond::engine::emptyPatchIndexPath());
  }
  retVal->_obj = patchIndexPathModel;
  return retVal;
}

+ (instancetype)valueWithTextAttributes:(DETextAttributesModel *)textAttributes
{
  // NOTE: Do not use valueWithEngineValue: as it will create the _obj from the value,
  // but we already have the DETextAttributesModel.
  DEValue *retVal = [self new];
  if (!retVal) {
    return nil;
  }
  if (textAttributes) {
    retVal->_engineValue = Value(textAttributes.engineTextAttributes);
  } else {
    retVal->_engineValue = Value(*(diamond::engine::TextAttributes::empty()));
  }
  retVal->_obj = textAttributes;
  return retVal;
}

+ (instancetype)valueWithString:(NSString *)string
{
  // NOTE: Do not use valueWithEngineValue: as it will create the _obj from the value,
  // but we already have the NSString.
  DEValue *retVal = [self new];
  if (!retVal) {
    return nil;
  }
  retVal->_engineValue = Value(diamond::fromNSString(string));
  retVal->_obj = string;
  return retVal;
}

#if TARGET_OS_OSX
+ (instancetype)valueWithColor:(NSColor *)color
{
  NSColor *genericRGBColor = [DRColor convertToRGBGeneric:color];
  CGFloat r, g, b, a;
  [genericRGBColor getRed:&r green:&g blue:&b alpha:&a];

  return [self valueWithColorSRGBComponents:(DEFloatVec4) {r, g, b, a}];
}

+ (instancetype)valueWithColorSRGBComponents:(DEFloatVec4)value
{
  const auto safeValue = diamond::engine::killNaNs(value);
  DEValue *retVal = [self valueWithEngineValue:Value(GradientColor(safeValue))];

  if (!retVal) {
    return nil;
  }

  return retVal;
}

+ (instancetype)valueWithGradientColor:(const diamond::engine::GradientColor &)gradientColor
{
  return [self valueWithEngineValue:Value(gradientColor)];
}

#endif

+ (instancetype)unstructured
{
  return [self valueWithEngineValue:Value(diamond::engine::Unstructured())];
}

+ (instancetype)valueWithUnstructured:(id)unstructured
{
  // NOTE: Do not use valueWithEngineValue: as it will create the _obj from the value,
  // but we already have the unstructured object.
  DEValue *retVal = [self new];
  if (!retVal) {
    return nil;
  }
  retVal->_engineValue = Value(diamond::engine::unstructuredFromObject(unstructured));
  retVal->_obj = unstructured;
  return retVal;
}

+ (instancetype)valueWithDataFileForOpaque:(DEOpaque)opaque
{
  return [self valueWithEngineValue:Value::DataFile(opaque)];
}

+ (instancetype)valueWithScriptForOpaque:(DEOpaque)opaque
{
  return [self valueWithEngineValue:Value::Script(opaque)];
}

+ (instancetype)valueWithDimension:(const diamond::engine::Dimension &)dimension
{
  return [self valueWithEngineValue:Value(dimension)];
}

+ (instancetype)valueWithDimensionVec2:(const diamond::engine::DimensionVec2 &)dimensionVec2
{
  return [self valueWithEngineValue:Value(dimensionVec2)];
}

+ (instancetype)valueWithSpacing:(const diamond::engine::Spacing &)spacing
{
  return [self valueWithEngineValue:Value(spacing)];
}

+ (instancetype)valueWithSpacingVec2:(const diamond::engine::SpacingVec2 &)spacingVec2
{
  return [self valueWithEngineValue:Value(spacingVec2)];
}

- (instancetype)valueWithTypeInfo:(DETypeInfo *)typeInfo
{
  // Convert engine value to new type using engine conversion.
  DEValue *retVal = [self.class valueWithEngineValue:_engineValue.asType(typeInfo.type)];
  if (!retVal) {
    return nil;
  }
  // Persist the subtype hint on the new value object.
  retVal->_hint = typeInfo.subtype;
  return retVal;
}

- (instancetype)valueWithSourcePortID:(DEIdentifier)sourcePortID
{
  // Return self if not tracking source ports or already has the source port identifier.
  if (!diamond::flags::trackValueSourcePorts() || self.sourcePortID == sourcePortID) {
    return self;
  }

  DEValue *retVal = [self.class new];
  if (!retVal) {
    return nil;
  }

  // Copy engine value and adjust source port
  Value engineValue = _engineValue;
  engineValue.setSourcePortID(sourcePortID);

  // Copy all properties
  retVal->_engineValue = std::move(engineValue);
  retVal->_hint = _hint;
  retVal->_hash = _hash;
  retVal->_obj = _obj;

  return retVal;
}

- (DEIdentifier)sourcePortID
{
  return _engineValue.sourcePortID();
}

+ (instancetype)valueWithRawData:(const diamond::engine::RawData &)rawData
{
  return [self valueWithEngineValue:Value(rawData)];
}

#pragma mark - Multiple Selection/Auto value helpers

+ (instancetype)mixedSelectionValueWithComponentCount:(NSUInteger)componentCount
{
  static DEValue *staticMultiple;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    staticMultiple = [DEValue
      valueWithString:NSLocalizedString(@"\u2026",
                                        @"The text to show in the inspector when multiple values are selected")];
  });
  return staticMultiple;
}

+ (instancetype)origamiControlledValue
{
  static DEValue *staticValue;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    staticValue = [DEValue
      valueWithString:
        NSLocalizedString(
          @"Auto", @"The text to show in the inspector when the value is controlled by Origami and can't be edited")];
  });
  return staticValue;
}

+ (instancetype)nullValue
{
  static DEValue *staticValue;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    staticValue = [DEValue valueWithString:NSLocalizedString(@"null", @"a null value")];
  });
  return staticValue;
}

- (BOOL)isNull
{
  return self == [self.class nullValue];
}

- (DEInteger)integerValue
{
  return _engineValue;
}

- (DEFloat)floatValue
{
  return _engineValue;
}

- (DEBool)boolValue
{
  return _engineValue;
}

- (DEFloatVec2)floatVec2Value
{
  return _engineValue;
}

- (DEFloatVec3)floatVec3Value
{
  return _engineValue;
}

- (DEFloatVec4)floatVec4Value
{
  return _engineValue;
}

#if TARGET_OS_OSX
- (NSColor *)colorValue
{
  const DEFloatVec4 v = self.gradientColorValue.getFirstColor();
  return [NSColor colorWithDeviceRed:v.x green:v.y blue:v.z alpha:v.w];
}

#endif

- (DEOpaque)opaqueValue
{
  return _engineValue;
}

- (DEIdentifier)identifierValue
{
  // NOTE: This has special casing to turn an unstructured identifier and a patch index path into an identifier.
  switch (self.type) {
    case DEValueType::UNSTRUCTURED: {
      if ([_obj isKindOfClass:[NSNumber class]]) {
        return [_obj deIdentifierValue];
      } else {
        return DEIdentifierInvalid;
      }
    }
    case DEValueType::PATCH_INDEX_PATH: {
      if (self.patchIndexPathValue) {
        return self.patchIndexPathValue.enginePatchIndexPath.lastPatchID();
      }
      return DEIdentifierInvalid;
    }
    case DEValueType::FLOAT:
    case DEValueType::VEC2:
    case DEValueType::VEC3:
    case DEValueType::VEC4:
    case DEValueType::INTEGER:
    case DEValueType::BOOLEAN:
    case DEValueType::STRING:
    case DEValueType::IMAGE:
    case DEValueType::VIDEO:
    case DEValueType::SOUND:
    case DEValueType::PATH:
    case DEValueType::TEXT_ATTRIBUTES:
    case DEValueType::DATAFILE:
    case DEValueType::SCRIPT:
    case DEValueType::KEYFRAMES:
    case DEValueType::PHOTO_LIBRARY_ASSET:
    case DEValueType::SPARK_EFFECT:
    case DEValueType::DIMENSION:
    case DEValueType::DIMENSION_VEC2:
    case DEValueType::SPACING:
    case DEValueType::SPACING_VEC2:
    case DEValueType::LAYER_EFFECTS:
    case DEValueType::LOTTIE_ANIMATION:
    case DEValueType::RAW_DATA:
    case DEValueType::MODEL_3D:
    case DEValueType::COLOR:
    default:
      return DEIdentifierInvalid;
  }
}

- (DEIdentifier)identifierLegacyValue
{
  // NOTE: This has special casing to turn an unstructured identifier and a patch index path into an identifier.
  switch (self.type) {
    case DEValueType::UNSTRUCTURED: {
      if ([_obj isKindOfClass:[NSNumber class]]) {
        return [_obj deIdentifierValue];
      } else {
        return DEIdentifierInvalid;
      }
    }
    case DEValueType::PATCH_INDEX_PATH: {
      if (self.patchIndexPathValue) {
        return self.patchIndexPathValue.enginePatchIndexPath.legacyPatchID();
      }
      return DEIdentifierInvalid;
    }
    case DEValueType::FLOAT:
    case DEValueType::VEC2:
    case DEValueType::VEC3:
    case DEValueType::VEC4:
    case DEValueType::INTEGER:
    case DEValueType::BOOLEAN:
    case DEValueType::STRING:
    case DEValueType::IMAGE:
    case DEValueType::VIDEO:
    case DEValueType::SOUND:
    case DEValueType::PATH:
    case DEValueType::TEXT_ATTRIBUTES:
    case DEValueType::DATAFILE:
    case DEValueType::SCRIPT:
    case DEValueType::KEYFRAMES:
    case DEValueType::PHOTO_LIBRARY_ASSET:
    case DEValueType::SPARK_EFFECT:
    case DEValueType::DIMENSION:
    case DEValueType::DIMENSION_VEC2:
    case DEValueType::SPACING:
    case DEValueType::SPACING_VEC2:
    case DEValueType::LAYER_EFFECTS:
    case DEValueType::LOTTIE_ANIMATION:
    case DEValueType::RAW_DATA:
    case DEValueType::MODEL_3D:
    case DEValueType::COLOR:
    default:
      return DEIdentifierInvalid;
  }
}

- (diamond::engine::Dimension)dimensionValue
{
  return _engineValue;
}

- (diamond::engine::DimensionVec2)dimensionVec2Value
{
  return _engineValue;
}

- (diamond::engine::Spacing)spacingValue
{
  return _engineValue;
}

- (diamond::engine::SpacingVec2)spacingVec2Value
{
  return _engineValue;
}

- (diamond::engine::RawData)rawDataValue
{
  return _engineValue;
}

// The following functions allow us to convert to the correct vector value type from a component type
// For example, if you were requesting a component of type DEValueType::DIMENSION then we need to ensure
// the vector value is of type DEValueType::DIMENSION_VEC2.

// Helper Fn to convert to the correct type before grabbing a component or before setting a component
- (instancetype)_ensureValueIsCorrectTypeForComponentValueType:(DEValueType)type
{
  if (type == DEValueType::DIMENSION && self.type != DEValueType::DIMENSION_VEC2) {
    return [DEValue valueWithDimensionVec2:self.dimensionVec2Value];
  } else if (type == DEValueType::SPACING && self.type != DEValueType::SPACING_VEC2) {
    return [DEValue valueWithSpacingVec2:self.spacingVec2Value];
  }

  // Assume we are the correct type
  return self;
}

// When requesting a component value our port is probably a vector type so this function helps map vector types
// to the single component value type
- (DEValueType)_singleAxisTypeForVectorType:(DEValueType)type
{
  if (type == DEValueType::DIMENSION_VEC2) {
    return DEValueType::DIMENSION;
  } else if (type == DEValueType::SPACING_VEC2) {
    return DEValueType::SPACING;
  } else if (type == DEValueType::VEC2 || type == DEValueType::VEC3 || type == DEValueType::VEC4) {
    return DEValueType::FLOAT;
  }
  return type;
}

- (NSUInteger)numberOfComponents
{
  return DEValueTypeNumberOfComponents(self.type);
}

- (instancetype)valueForComponentIndex:(NSUInteger)component
{
  return [self valueForComponentIndex:component asType:self.type];
}

- (instancetype)valueForComponentIndex:(NSUInteger)component asType:(DEValueType)type
{
  // Make sure we cast the whole value to the correct type if needed (we use _singleAxisTypeForVectorType as this is the opposite
  // of the setValueForComponentIndex so need to find out the single axis type first)
  DEValue *newValue = [self _ensureValueIsCorrectTypeForComponentValueType:[self _singleAxisTypeForVectorType:type]];

  D_NON_EXHAUSTIVE_SWITCH_BEGIN
  switch (newValue.type) {
    D_NON_EXHAUSTIVE_SWITCH_END
    case DEValueType::DIMENSION_VEC2: {
      DimensionVec2 vector = newValue.dimensionVec2Value;
      if (component == 0) {
        return [DEValue valueWithDimension:vector.x];
      } else if (component == 1) {
        return [DEValue valueWithDimension:vector.y];
      }
      return nil;
    }
    case DEValueType::SPACING_VEC2: {
      SpacingVec2 vector = newValue.spacingVec2Value;
      if (component == 0) {
        return [DEValue valueWithSpacing:vector.x];
      } else if (component == 1) {
        return [DEValue valueWithSpacing:vector.y];
      }
      return nil;
    }
    case DEValueType::FLOAT:
    case DEValueType::VEC2:
    case DEValueType::VEC3:
    case DEValueType::VEC4: {
      DEFloatVec4 all = newValue.floatVec4Value;
      DEFloat value = 0;
      switch (component) {
        case 0:
          value = all.x;
          break;
        case 1:
          value = all.y;
          break;
        case 2:
          value = all.z;
          break;
        case 3:
          value = all.w;
          break;
        default:
          break;
      }
      return [DEValue valueWithFloat:value];
    }
    default:
      return nil;
  }
}

- (instancetype)valueBySettingComponent:(NSUInteger)component toValue:(DEValue *)subValue
{
  // Make sure we cast the whole value to the correct type if needed
  DEValue *newValue = [self _ensureValueIsCorrectTypeForComponentValueType:subValue.type];
  DEValue *updatedValue;

  if (newValue.type == DEValueType::DIMENSION_VEC2) {
    DimensionVec2 vector = newValue.dimensionVec2Value;
    if (component == 0) {
      vector.x = subValue.dimensionValue;
    } else if (component == 1) {
      vector.y = subValue.dimensionValue;
    }
    updatedValue = [DEValue valueWithDimensionVec2:vector];
  } else if (newValue.type == DEValueType::SPACING_VEC2) {
    SpacingVec2 vector = newValue.spacingVec2Value;
    if (component == 0) {
      vector.x = subValue.spacingValue;
    } else if (component == 1) {
      vector.y = subValue.spacingValue;
    }
    updatedValue = [DEValue valueWithSpacingVec2:vector];
  } else if (DEValueTypeIsVector(newValue.type)) {
    DEFloatVec4 asVec4 = newValue.floatVec4Value;
    DEFloat vs[4] = {asVec4.x, asVec4.y, asVec4.z, asVec4.w};
    vs[component] = subValue.floatValue;

    // Make sure that the resulting value has the desired component, even if we currently
    // have a smaller vector type.
    DEValueType desiredType = newValue.type;
    if (component == 2 && desiredType < DEValueType::VEC3) {
      desiredType = DEValueType::VEC3;
    } else if (component == 3 && desiredType < DEValueType::VEC4) {
      desiredType = DEValueType::VEC4;
    }

    if (desiredType == DEValueType::VEC2) {
      updatedValue = [DEValue valueWithFloatVec2:{vs[0], vs[1]}];
    } else if (desiredType == DEValueType::VEC3) {
      updatedValue = [DEValue valueWithFloatVec3:{vs[0], vs[1], vs[2]}];
    } else if (desiredType == DEValueType::VEC4) {
      updatedValue = [DEValue valueWithFloatVec4:{vs[0], vs[1], vs[2], vs[3]}];
    } else {
      return nil;
    }
  }

  if (updatedValue != nil) {
    return [updatedValue valueWithSourcePortID:self.sourcePortID];
  }

  // no-op if this type doesn't support sub components or if our index was out of bounds
  return self;
}

- (DEValue *)valueByAddingTextAttribute:(DEValue *)value
               currentTextAttributesMap:(NSDictionary<NSNumber *, DEValue *> *)currentTextAttributesMap
                                 forTag:(DEIdentifier)tag
                                onRange:(NSRange)range
{
  DETextAttributesModel *attributes = self.textAttributesValue;
  // If the current attributes are empty, we need to start a new one, with all the current values.
  if (nil == attributes) {
    attributes = [DETextAttributesModel modelWithTextAttributesValuesByPort:currentTextAttributesMap];
  }
  DETextAttributesModel *newAttributes = [attributes attributesByAddingTextAttribute:value forTag:tag onRange:range];
  return [DEValue valueWithTextAttributes:newAttributes];
}

- (DEValue *)valueByUpdatingRange:(NSRange)range
         currentTextAttributesMap:(NSDictionary<NSNumber *, DEValue *> *)currentTextAttributesMap
                           action:(DETextAttributeAction)action
{
  DETextAttributesModel *attributes = self.textAttributesValue;
  // If the current attributes are empty, we need to start a new one, with all the current values.
  if (nil == attributes) {
    attributes = [DETextAttributesModel modelWithTextAttributesValuesByPort:currentTextAttributesMap];
  }
  DETextAttributesModel *newAttributes = [attributes attributesByUpdatingRange:range withAction:action];
  return [DEValue valueWithTextAttributes:newAttributes];
}

- (BOOL)isEqualToDEValue:(DEValue *)other
{
  if (other == nil) {
    return NO;
  }

  if (other == self) {
    return YES;
  }

  // Reject if a different type (for editor anyway)
  if (other.type != self.type) {
    return NO;
  }

  return other->_engineValue == _engineValue;
}

- (BOOL)isEqual:(id)object
{
  if (object == self) {
    return YES;
  }

  return [object isKindOfClass:[DEValue class]] && [self isEqualToDEValue:object];
}

- (NSUInteger)hash
{
  static std::hash<Value> engineValueHasher;
  // Compute the hash lazily from the engineValue only when needed.
  if (!_hash.has_value()) {
    _hash = engineValueHasher(_engineValue);
  }
  return *_hash;
}

- (DETypeInfo *)typeInfo
{
  return [DETypeInfo typeInfoWithType:self.type subtype:_hint];
}

- (NSString *)stringValue
{
  if (NSString *stringValue = DESafeCastToClass(_obj, NSString)) {
    return stringValue;
  }

  // DEValueFormatter will call back to this method if the type is string, which should
  // never happen, but guard against this to avoid potential stack overflow.
  if (self.type == DEValueType::STRING) {
    DEReportMustFix(@"Attempted to get stringValue of value with type string but no NSString _obj.");
    return @"";
  }

  return [DEValueFormatter stringFromValue:self typeInfo:self.typeInfo];
}

- (id)unstructured
{
  if (self.type == DEValueType::COLOR) {
    // Check the engine value first to see if it is a gradient color
    const auto uu = _engineValue.asUnstructuredRefOrCopy();
    return diamond::engine::objectFromUnstructured(uu.unstructured);
  }

  if (_obj == nil) {
    return nil; // Make sure we do not try to dereference this in special cases below.
  } else if (self.type == DEValueType::PATH) {
    DEPathModel *path = _obj;
    return diamond::unstructuredFromCppType(path.enginePath.asUnstructured());
  } else if (self.type == DEValueType::TEXT_ATTRIBUTES) {
    DETextAttributesModel *textAttrModel = _obj;
    return diamond::unstructuredFromCppType(textAttrModel.engineTextAttributes.asUnstructured());
  } else if (self.type == DEValueType::PATCH_INDEX_PATH) {
    // Do not expose PatchIndexPath via this method
    return nil;
  }
  return _obj;
}

- (diamond::engine::GradientColor)gradientColorValue
{
  return _engineValue;
}

- (DEPathModel *)pathValue
{
  return DESafeCastToClass(_obj, DEPathModel);
}

- (DEPatchIndexPathModel *)patchIndexPathValue
{
  return DESafeCastToClass(_obj, DEPatchIndexPathModel);
}

- (DETextAttributesModel *)textAttributesValue
{
  return DESafeCastToClass(_obj, DETextAttributesModel);
}

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:@"<%@ %p %@ %@>", self.class, self, NSStringFromDEValueType(self.type, _hint), self.stringValue];
}

@end
