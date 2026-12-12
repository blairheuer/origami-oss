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

#import "DEMCPValueEncoder.h"

#include <algorithm>

#import <EditorLib/DEResourceManager.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEPathModel.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEResourceInfo.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue.h>
#import <Model/DEValueType.h>
#import <Utils/DESafeAccess.h>
#import <diamond/foundation/path.h>
#import <diamond/foundation/vector_component_labels.h>

#import "DEMCPEngineValueJSON.h"

using namespace diamond::engine;

NS_ASSUME_NONNULL_BEGIN

NSString *_Nullable DEMCPTypeName(DETypeInfo *typeInfo)
{
  DETypeInfo *const current = DETypeInfoForLegacyTypeInfo(typeInfo);
  if (NSString *const name = NSStringFromDEValueType(current.type, current.subtype)) {
    return name;
  }
  if (current.type == DEValueType::VEC2) {
    return NSStringFromDEValueType(DEValueType::VEC2, (DEValueSubtype) {.floatSubtype = DEValueSubtypeFloat::Position});
  }
  if (current.type == DEValueType::TEXT_ATTRIBUTES) {
    return NSStringFromDEValueType(DEValueType::UNSTRUCTURED,
                                   (DEValueSubtype) {.unstructuredSubtype = DEValueSubtypeUnstructured::Generic});
  }
  return nil;
}

NSArray<NSString *> *DEMCPComponentLabels(DETypeInfo *typeInfo, NSUInteger componentCount)
{
  if (typeInfo.type == DEValueType::DIMENSION_VEC2) {
    return @[ @"W", @"H" ];
  }
  const auto &labels = vectorComponentLabels(typeInfo.type, typeInfo.subtype.raw);
  if (!labels.empty()) {
    NSMutableArray<NSString *> *const result = [NSMutableArray arrayWithCapacity:labels.size()];
    for (const auto &label : labels) {
      [result addObject:diamond::toNSString(label)];
    }
    return result;
  }
  return [@[ @"X", @"Y", @"Z", @"W" ] subarrayWithRange:NSMakeRange(0, std::min<NSUInteger>(componentCount, 4))];
}

static NSDictionary<NSString *, NSNumber *> *_pointJSON(const FloatVec2 &point)
{
  return @{@"X" : @(point.x), @"Y" : @(point.y)};
}

static NSDictionary<NSString *, NSNumber *> *_colorJSON(const Color &color)
{
  return @{@"R" : @(color.x), @"G" : @(color.y), @"B" : @(color.z), @"A" : @(color.w)};
}

/// A solid color reads as RGBA; a gradient (two or more stops, Linear or Radial) as `{ "gradient": … }`.
NSDictionary<NSString *, id> *DEMCPGradientColorJSON(const GradientColor &gradient)
{
  const auto &stops = gradient.gradientStops;
  if (gradient.type == GradientColorType::NONE || stops.size() < 2) {
    return _colorJSON(stops.empty() ? ColorZero : stops.front().color);
  }
  NSMutableArray<NSDictionary<NSString *, id> *> *const stopsJSON = [NSMutableArray arrayWithCapacity:stops.size()];
  for (const auto &stop : stops) {
    [stopsJSON addObject:@{@"position" : @(stop.position), @"color" : _colorJSON(stop.color)}];
  }
  const BOOL isRadial = gradient.type == GradientColorType::RADIAL;
  NSMutableDictionary<NSString *, id> *const result = [@ {
    @"type" : isRadial ? @"Radial" : @"Linear",
    @"start" : _pointJSON(gradient.startPosition),
    @"end" : _pointJSON(gradient.endPosition),
    @"stops" : stopsJSON,
  } mutableCopy];
  if (isRadial && gradient.ratio != 1) {
    result[@"ratio"] = @(gradient.ratio);
  }
  return @ {@"gradient" : result};
}

static id _dimensionJSON(const Dimension &dimension)
{
  switch (dimension.type) {
    case DimensionType::FIXED:
      return @(dimension.value);
    case DimensionType::AUTO:
      return @"Auto";
    case DimensionType::GROW:
      return @"Grow";
    case DimensionType::PERCENTAGE:
      return [NSString stringWithFormat:@"%g%%", dimension.value * 100];
    default:
      return @(dimension.value);
  }
}

static id _spacingJSON(const Spacing &spacing)
{
  switch (spacing.type) {
    case SpacingType::FIXED:
      return @(spacing.value);
    case SpacingType::AROUND:
      return @"Evenly";
    case SpacingType::BETWEEN:
      return @"Between";
    default:
      return @(spacing.value);
  }
}

/// The keys of `Path::asUnstructured()`, with points as `{ "X", "Y" }`.
NSArray<NSDictionary<NSString *, id> *> *DEMCPPathJSON(const Path &path)
{
  NSMutableArray<NSDictionary<NSString *, id> *> *const elements =
    [NSMutableArray arrayWithCapacity:path.elements.size()];
  for (const auto &element : path.elements) {
    NSMutableDictionary<NSString *, id> *const json = [NSMutableDictionary dictionary];
    json[@"type"] = diamond::toNSString(pathInstructionToString(element.instruction));
    const auto &points = element.points;
    switch (element.instruction) {
      case PathInstruction::MoveTo:
      case PathInstruction::LineTo:
        json[@"point"] = _pointJSON(points.empty() ? FloatVec2 {} : points[0]);
        break;
      case PathInstruction::CurveTo:
        json[@"curveFrom"] = _pointJSON(!points.empty() ? points[0] : FloatVec2 {});
        json[@"curveTo"] = _pointJSON(points.size() > 1 ? points[1] : FloatVec2 {});
        json[@"point"] = _pointJSON(points.size() > 2 ? points[2] : FloatVec2 {});
        break;
      case PathInstruction::QuadCurveTo:
      case PathInstruction::Arc:
      case PathInstruction::Close:
      default:
        break;
    }
    [elements addObject:json];
  }
  return elements;
}

static NSDictionary<NSString *, id> *_unsupportedJSON(DETypeInfo *typeInfo)
{
  return @ {@"unsupported" : NSStringFromDEValueType(typeInfo.type, typeInfo.subtype) ?: @"Unknown"};
}

@implementation DEMCPValueEncoder {
  id<DEMCPIdentifierNames> _identifierRegistry;
  DECompactIdentifierRegistry *_resourceRegistry;
  DEResourceManager *_resourceManager;
}

- (instancetype)initWithIdentifierRegistry:(id<DEMCPIdentifierNames>)identifierRegistry
                          resourceRegistry:(DECompactIdentifierRegistry *)resourceRegistry
                           resourceManager:(nullable DEResourceManager *)resourceManager
{
  self = [super init];
  if (self) {
    _identifierRegistry = identifierRegistry;
    _resourceRegistry = resourceRegistry;
    _resourceManager = resourceManager;
  }
  return self;
}

- (nullable id)JSONForValue:(DEValue *)value port:(DEPortModel *)port
{
  DETypeInfo *const typeInfo = port.typeInfo;
  switch (value.type) {
    case DEValueType::FLOAT:
      return @(value.floatValue);
    case DEValueType::INTEGER:
      return [self _isEnum:typeInfo] ? [self _enumJSONForValue:value port:port] : @(value.integerValue);
    case DEValueType::BOOLEAN:
      return DEValueTypeIsPulse(typeInfo.type, typeInfo.subtype) ? nil : @(value.boolValue);
    case DEValueType::VEC2:
    case DEValueType::VEC3:
    case DEValueType::VEC4:
      return [self _vectorJSONForValue:value typeInfo:typeInfo];
    case DEValueType::STRING:
      return value.stringValue ?: @"";
    case DEValueType::COLOR:
      return DEMCPGradientColorJSON(value.gradientColorValue);
    case DEValueType::DIMENSION:
      return _dimensionJSON(value.dimensionValue);
    case DEValueType::DIMENSION_VEC2: {
      const DimensionVec2 size = value.dimensionVec2Value;
      return @{@"W" : _dimensionJSON(size.x), @"H" : _dimensionJSON(size.y)};
    }
    case DEValueType::SPACING:
      return _spacingJSON(value.spacingValue);
    case DEValueType::SPACING_VEC2: {
      const SpacingVec2 spacing = value.spacingVec2Value;
      return @{@"X" : _spacingJSON(spacing.x), @"Y" : _spacingJSON(spacing.y)};
    }
    case DEValueType::PATH:
      return DEMCPPathJSON(value.pathValue.enginePath);
    case DEValueType::UNSTRUCTURED:
      return [self _unstructuredJSONForValue:value typeInfo:typeInfo];
    case DEValueType::TEXT_ATTRIBUTES:
      return [self _taggedJSONForObject:value.unstructured typeInfo:typeInfo];
    case DEValueType::IMAGE:
    case DEValueType::VIDEO:
    case DEValueType::SOUND:
    case DEValueType::MODEL_3D:
    case DEValueType::KEYFRAMES:
    case DEValueType::SPARK_EFFECT:
    case DEValueType::LOTTIE_ANIMATION:
      return [self _resourceJSONForOpaque:value.opaqueValue];
    case DEValueType::LAYER_EFFECTS:
    case DEValueType::PHOTO_LIBRARY_ASSET:
    case DEValueType::PATCH_INDEX_PATH:
    case DEValueType::RAW_DATA:
    case DEValueType::DATAFILE:
    case DEValueType::SCRIPT:
      // Runtime-only values (Layer Effects and Raw Data are never kept on a port, see DEValue+CopyUtils), or patch source
      // rather than a value.
      return nil;
    default:
      return _unsupportedJSON(typeInfo);
  }
}

#pragma mark - Private

- (BOOL)_isEnum:(DETypeInfo *)typeInfo
{
  return DEValueTypeIsEnum(typeInfo.type, typeInfo.subtype) ||
    DEValueTypeIsPositionType(typeInfo.type, typeInfo.subtype);
}

- (id)_enumJSONForValue:(DEValue *)value port:(DEPortModel *)port
{
  NSArray<NSString *> *const options = port.editorData.enumOptions;
  const DEInteger index = value.integerValue;
  if (index >= 0 && static_cast<NSUInteger>(index) < options.count) {
    return options[static_cast<NSUInteger>(index)];
  }
  return @(index);
}

- (NSDictionary<NSString *, NSNumber *> *)_vectorJSONForValue:(DEValue *)value typeInfo:(DETypeInfo *)typeInfo
{
  NSArray<NSString *> *const labels = DEMCPComponentLabels(typeInfo, value.numberOfComponents);
  NSMutableDictionary<NSString *, NSNumber *> *const result = [NSMutableDictionary dictionaryWithCapacity:labels.count];
  [labels enumerateObjectsUsingBlock:^(NSString *label, NSUInteger index, BOOL *stop) {
    result[label] = @([value valueForComponentIndex:index].floatValue);
  }];
  return result;
}

/// Layer references read `{ "layer": "<id>" }`; fonts as stored (a name or `{ "name", <axis>: … }`); other JSON is tagged
/// as `{ "json": … }` so user keys such as `from` cannot be misread.
- (nullable id)_unstructuredJSONForValue:(DEValue *)value typeInfo:(DETypeInfo *)typeInfo
{
  if (DEValueTypeIsLayerID(typeInfo.type, typeInfo.subtype)) {
    const DEIdentifier layer = value.identifierValue;
    if (layer == DEIdentifierInvalid) {
      return @{@"layer" : [NSNull null]};
    }
    return @{
      @"layer" : [_identifierRegistry compactStringForIdentifier:layer] ?: [NSString stringWithFormat:@"%llx", layer]
    };
  }
  id const object = value.unstructured;
  if (typeInfo.subtype.unstructuredSubtype == DEValueSubtypeUnstructured::Font &&
      (DESafeCastToClass(object, NSString) || [NSJSONSerialization isValidJSONObject:object])) {
    return object;
  }
  return [self _taggedJSONForObject:object typeInfo:typeInfo];
}

- (NSDictionary<NSString *, id> *)_taggedJSONForObject:(nullable id)object typeInfo:(DETypeInfo *)typeInfo
{
  id const checkedObject = object ?: [NSNull null];
  // isValidJSONObject: only accepts arrays and dictionaries at the top level.
  return [NSJSONSerialization isValidJSONObject:@[ checkedObject ]] ? @{@"json" : checkedObject}
                                                                    : _unsupportedJSON(typeInfo);
}

- (nullable NSDictionary<NSString *, id> *)_resourceJSONForOpaque:(DEOpaque)opaque
{
  NSString *const handle = opaque != DEOpaqueInvalid ? [_resourceRegistry compactStringForIdentifier:opaque] : nil;
  if (!handle) {
    return nil;
  }
  NSString *const name = [_resourceManager resourceInfoForOpaque:opaque].name;
  return name ? @{@"resource" : handle, @"name" : name} : @{@"resource" : handle};
}

@end

NS_ASSUME_NONNULL_END
