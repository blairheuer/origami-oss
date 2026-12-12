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

#import "DEMCPValueDecoder.h"

#import <EditorLib/DEModelController.h>
#import <EditorMCP/DEMCPInstanceTarget.h>
#import <EditorMCP/DEMCPValueEncoder.h>
#import <Model/DECompactIdentifierEntry.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DECompactIdentifierResolution.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPathModel.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue.h>
#import <Model/DEValueType.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/path.h>
#import <diamond/foundation/types.h>

NS_ASSUME_NONNULL_BEGIN

using diamond::engine::Color;
using diamond::engine::Dimension;
using diamond::engine::DimensionType;
using diamond::engine::FloatVec2;
using diamond::engine::GradientColor;
using diamond::engine::GradientColorType;
using diamond::engine::GradientStop;
using diamond::engine::Path;
using diamond::engine::PathElement;
using diamond::engine::PathInstruction;
using diamond::engine::Spacing;
using diamond::engine::SpacingType;

static DEMCPEditResult<DEValue *> *_error(NSString *format, ...) NS_FORMAT_FUNCTION(1, 2);
static DEMCPEditResult<DEValue *> *_error(NSString *format, ...)
{
  va_list arguments;
  va_start(arguments, format);
  NSString *const message = [[NSString alloc] initWithFormat:format arguments:arguments];
  va_end(arguments);
  return [DEMCPEditResult resultWithErrorMessage:message];
}

/// A JSON number that is not true or false.
static NSNumber *_Nullable _number(id _Nullable json)
{
  NSNumber *const number = DESafeNumber(json);
  return number && CFGetTypeID((__bridge CFTypeRef)number) != CFBooleanGetTypeID() ? number : nil;
}

static NSNumber *_Nullable _boolean(id _Nullable json)
{
  NSNumber *const number = DESafeNumber(json);
  return number && CFGetTypeID((__bridge CFTypeRef)number) == CFBooleanGetTypeID() ? number : nil;
}

static NSString *_describe(id json)
{
  NSData *const data = [NSJSONSerialization dataWithJSONObject:@[ json ] options:0 error:nil];
  NSString *const text = data ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : nil;
  return text.length > 2 ? [text substringWithRange:NSMakeRange(1, text.length - 2)] : @"that value";
}

/// `"#RRGGBB"` or `"#RRGGBBAA"`, nil for anything else.
static NSValue *_Nullable _hexColor(NSString *string)
{
  NSString *const hex = [string hasPrefix:@"#"] ? [string substringFromIndex:1] : string;
  NSCharacterSet *const notHex =
    [[NSCharacterSet characterSetWithCharactersInString:@"0123456789abcdefABCDEF"] invertedSet];
  if ((hex.length != 6 && hex.length != 8) || [hex rangeOfCharacterFromSet:notHex].location != NSNotFound) {
    return nil;
  }
  unsigned long long bits = 0;
  [[NSScanner scannerWithString:hex] scanHexLongLong:&bits];
  const unsigned long long rgba = hex.length == 6 ? (bits << 8) | 0xFF : bits;
  const Color color {
    static_cast<float>((rgba >> 24) & 0xFF) / 255.0f,
    static_cast<float>((rgba >> 16) & 0xFF) / 255.0f,
    static_cast<float>((rgba >> 8) & 0xFF) / 255.0f,
    static_cast<float>(rgba & 0xFF) / 255.0f,
  };
  return [NSValue valueWithBytes:&color objCType:@encode(Color)];
}

/// "an Image", "a Video", … for a resource value's type.
static NSString *_articleTypeName(DEValueType type)
{
  NSString *const name = NSStringFromDEValueType(type, {}) ?: @"another kind of";
  const unichar first = name.length > 0 ? [name.lowercaseString characterAtIndex:0] : 'x';
  return [NSString
    stringWithFormat:@"%@ %@",
                     (first == 'a' || first == 'e' || first == 'i' || first == 'o' || first == 'u') ? @"an" : @"a",
                     name];
}

@implementation DEMCPValueDecoder {
  DEPatchContainer *_container;
  DEModelController *_modelController;
  NSDictionary<NSString *, DEValue *> *_resourceNames;
}

- (instancetype)initWithContainer:(DEPatchContainer *)container
                  modelController:(DEModelController *)modelController
                    resourceNames:(NSDictionary<NSString *, DEValue *> *)resourceNames
{
  self = [super init];
  if (self) {
    _container = container;
    _modelController = modelController;
    _resourceNames = [resourceNames copy];
  }
  return self;
}

- (NSArray<NSString *> *)componentLabelsOfPort:(DEPortModel *)port
{
  const NSUInteger count = DEValueTypeNumberOfComponents(port.typeInfo.type);
  return count > 1 ? DEMCPComponentLabels(port.typeInfo, count) : @[];
}

- (DEMCPEditResult<DEValue *> *)valueForJSON:(id)json port:(DEPortModel *)port currentValue:(DEValue *)currentValue
{
  DETypeInfo *const typeInfo = port.typeInfo;
  NSString *const typeName = DEMCPTypeName(typeInfo) ?: @"this type";
  if (DESafeDictionary(json)[@"from"]) {
    return _error(@R"(a connection ({ "from": … }) only goes on a whole input, or on a component of a layer's input.)");
  }
  switch (typeInfo.type) {
    case DEValueType::FLOAT: {
      NSNumber *const number = _number(json);
      return number ? [DEMCPEditResult resultWithValue:[DEValue valueWithFloat:number.floatValue]]
                    : _error(@"%@ takes a number, not %@.", typeName, _describe(json));
    }
    case DEValueType::INTEGER:
      return [self _integerForJSON:json port:port typeName:typeName];
    case DEValueType::BOOLEAN: {
      if (DEValueTypeIsPulse(typeInfo.type, typeInfo.subtype)) {
        return _error(@"a Pulse has no value to set: connect it to an output instead.");
      }
      NSNumber *const boolean = _boolean(json);
      return boolean ? [DEMCPEditResult resultWithValue:[DEValue valueWithBool:boolean.boolValue]]
                     : _error(@"Boolean takes true or false, not %@.", _describe(json));
    }
    case DEValueType::VEC2:
    case DEValueType::VEC3:
    case DEValueType::VEC4:
    case DEValueType::DIMENSION_VEC2:
    case DEValueType::SPACING_VEC2:
      return [self _vectorForJSON:json port:port currentValue:currentValue typeName:typeName];
    case DEValueType::DIMENSION:
      return [self _dimensionForJSON:json currentValue:currentValue];
    case DEValueType::SPACING:
      return [self _spacingForJSON:json];
    case DEValueType::STRING: {
      NSString *const string = DESafeString(json);
      return string ? [DEMCPEditResult resultWithValue:[DEValue valueWithString:string]]
                    : _error(@"%@ takes a string, not %@.", typeName, _describe(json));
    }
    case DEValueType::COLOR:
      return [self _colorForJSON:json
                    currentValue:currentValue
                       solidOnly:typeInfo.subtype.colorSubtype == DEValueSubtypeColor::SolidOnly];
    case DEValueType::PATH:
      return [self _pathForJSON:json];
    case DEValueType::UNSTRUCTURED:
      return [self _unstructuredForJSON:json typeInfo:typeInfo];
    case DEValueType::IMAGE:
    case DEValueType::VIDEO:
    case DEValueType::SOUND:
    case DEValueType::MODEL_3D:
    case DEValueType::KEYFRAMES:
    case DEValueType::SPARK_EFFECT:
    case DEValueType::LOTTIE_ANIMATION:
      return [self _resourceForJSON:json type:typeInfo.type typeName:typeName];
    case DEValueType::TEXT_ATTRIBUTES:
      return _error(@"Text Attributes cannot be written yet.");
    case DEValueType::LAYER_EFFECTS:
    case DEValueType::PHOTO_LIBRARY_ASSET:
    case DEValueType::PATCH_INDEX_PATH:
    case DEValueType::RAW_DATA:
      return _error(@"%@ values exist only while the prototype runs: connect the input instead.", typeName);
    case DEValueType::DATAFILE:
      return [self _resourceForJSON:json type:typeInfo.type typeName:typeName];
    case DEValueType::SCRIPT:
      return _error(@"a script is not a value: use setSource.");
    default:
      return _error(@"%@ cannot be written.", typeName);
  }
}

#pragma mark - Private

- (DEMCPEditResult<DEValue *> *)_integerForJSON:(id)json port:(DEPortModel *)port typeName:(NSString *)typeName
{
  DETypeInfo *const typeInfo = port.typeInfo;
  const BOOL isEnum =
    DEValueTypeIsEnum(typeInfo.type, typeInfo.subtype) || DEValueTypeIsPositionType(typeInfo.type, typeInfo.subtype);
  NSArray<NSString *> *const options = port.editorData.enumOptions ?: @[];
  if (isEnum) {
    if (NSString *const label = DESafeString(json)) {
      const NSUInteger index = [options indexOfObject:label];
      return index != NSNotFound
        ? [DEMCPEditResult resultWithValue:[DEValue valueWithInteger:static_cast<DEInteger>(index)]]
        : _error(@"%@ is not one of the options: %@.", _describe(json), [options componentsJoinedByString:@", "]);
    }
    return _error(@"%@ takes one of its options (%@), not %@.",
                  typeName,
                  [options componentsJoinedByString:@", "],
                  _describe(json));
  }
  NSNumber *const number = _number(json);
  if (!number || number.doubleValue != floor(number.doubleValue)) {
    return _error(@"%@ takes a whole number, not %@.", typeName, _describe(json));
  }
  return [DEMCPEditResult resultWithValue:[DEValue valueWithInteger:number.longLongValue]];
}

/// The type of one component of a multi-component port.
static DEValueType _componentType(DEValueType type)
{
  if (type == DEValueType::DIMENSION_VEC2) {
    return DEValueType::DIMENSION;
  }
  if (type == DEValueType::SPACING_VEC2) {
    return DEValueType::SPACING;
  }
  return DEValueType::FLOAT;
}

- (DEMCPEditResult<DEValue *> *)_vectorForJSON:(id)json
                                          port:(DEPortModel *)port
                                  currentValue:(DEValue *)currentValue
                                      typeName:(NSString *)typeName
{
  NSDictionary<NSString *, id> *const components = DESafeDictionary(json);
  NSArray<NSString *> *const labels = [self componentLabelsOfPort:port];
  if (!components) {
    return _error(@"%@ takes an object with %@ (any of them; the others keep their value), not %@.",
                  typeName,
                  [labels componentsJoinedByString:@", "],
                  _describe(json));
  }
  DEValue *value = currentValue;
  for (NSString *label in components) {
    const NSUInteger index = [labels indexOfObject:label];
    if (index == NSNotFound) {
      return _error(@"%@ has no %@: its components are %@.", typeName, label, [labels componentsJoinedByString:@", "]);
    }
    DEMCPEditResult<DEValue *> *const component =
      [self _componentForJSON:components[label] ?: [NSNull null]
                         type:_componentType(port.typeInfo.type)
                 currentValue:[currentValue valueForComponentIndex:index] ?: [DEValue valueWithFloat:0]];
    if (!component.value) {
      return _error(@"%@: %@", label, component.errorMessage ?: @"not a value.");
    }
    value = [value valueBySettingComponent:index toValue:component.value];
  }
  return value ? [DEMCPEditResult resultWithValue:value] : _error(@"%@ could not take that value.", typeName);
}

- (DEMCPEditResult<DEValue *> *)_componentForJSON:(id)json type:(DEValueType)type currentValue:(DEValue *)currentValue
{
  if (type == DEValueType::DIMENSION) {
    return [self _dimensionForJSON:json currentValue:currentValue];
  }
  if (type == DEValueType::SPACING) {
    return [self _spacingForJSON:json];
  }
  NSNumber *const number = _number(json);
  return number ? [DEMCPEditResult resultWithValue:[DEValue valueWithFloat:number.floatValue]]
                : _error(@"takes a number, not %@.", _describe(json));
}

/// A number of points, `"80%"`, `"Auto"` or `"Grow"`. Auto and Grow keep the stored number, which they ignore.
- (DEMCPEditResult<DEValue *> *)_dimensionForJSON:(id)json currentValue:(DEValue *)currentValue
{
  const float currentNumber = currentValue.type == DEValueType::DIMENSION ? currentValue.dimensionValue.value : 0;
  if (NSNumber *const number = _number(json)) {
    return
      [DEMCPEditResult resultWithValue:[DEValue valueWithDimension:Dimension(DimensionType::FIXED, number.floatValue)]];
  }
  NSString *const string = DESafeString(json);
  if ([string isEqualToString:@"Auto"]) {
    return [DEMCPEditResult resultWithValue:[DEValue valueWithDimension:Dimension(DimensionType::AUTO, currentNumber)]];
  }
  if ([string isEqualToString:@"Grow"]) {
    return [DEMCPEditResult resultWithValue:[DEValue valueWithDimension:Dimension(DimensionType::GROW, currentNumber)]];
  }
  if ([string hasSuffix:@"%"]) {
    NSScanner *const scanner = [NSScanner scannerWithString:[string substringToIndex:string.length - 1]];
    double percent = 0;
    if ([scanner scanDouble:&percent] && scanner.isAtEnd) {
      return [DEMCPEditResult
        resultWithValue:[DEValue
                          valueWithDimension:Dimension(DimensionType::PERCENTAGE, static_cast<float>(percent / 100))]];
    }
  }
  return _error(@R"(a Size Axis is a number of points, "80%%", "Auto" or "Grow", not %@.)", _describe(json));
}

/// A number of points, `"Evenly"` or `"Between"`.
- (DEMCPEditResult<DEValue *> *)_spacingForJSON:(id)json
{
  if (NSNumber *const number = _number(json)) {
    return [DEMCPEditResult resultWithValue:[DEValue valueWithSpacing:Spacing(SpacingType::FIXED, number.floatValue)]];
  }
  NSString *const string = DESafeString(json);
  if ([string isEqualToString:@"Evenly"]) {
    return [DEMCPEditResult resultWithValue:[DEValue valueWithSpacing:Spacing(SpacingType::AROUND, 0)]];
  }
  if ([string isEqualToString:@"Between"]) {
    return [DEMCPEditResult resultWithValue:[DEValue valueWithSpacing:Spacing(SpacingType::BETWEEN, 0)]];
  }
  return _error(@R"(a Space Axis is a number of points, "Evenly" or "Between", not %@.)", _describe(json));
}

/// `{ R, G, B, A }` (partial: the rest keep their value), `"#RRGGBB"` / `"#RRGGBBAA"`, or `{ "gradient": … }`.
- (DEMCPEditResult<DEValue *> *)_colorForJSON:(id)json currentValue:(DEValue *)currentValue solidOnly:(BOOL)solidOnly
{
  const GradientColor current =
    currentValue.type == DEValueType::COLOR ? currentValue.gradientColorValue : GradientColor();
  if (NSString *const string = DESafeString(json)) {
    NSValue *const hex = _hexColor(string);
    if (!hex) {
      return _error(@R"(%@ is not a color: use "#RRGGBB" or "#RRGGBBAA".)", _describe(json));
    }
    Color color {};
    [hex getValue:&color size:sizeof(color)];
    return [DEMCPEditResult resultWithValue:[DEValue valueWithGradientColor:GradientColor(color)]];
  }
  NSDictionary<NSString *, id> *const object = DESafeDictionary(json);
  if (NSDictionary<NSString *, id> *const gradient = DESafeDictionary(object[@"gradient"])) {
    return solidOnly ? _error(@"Color (solid only) takes no gradient.") : [self _gradientForJSON:gradient];
  }
  if (!object) {
    return _error(@R"(Color takes { "R", "G", "B", "A" } from 0 to 1, "#RRGGBB", or a gradient, not %@.)",
                  _describe(json));
  }
  Color color = current.gradientStops.empty() ? Color {0, 0, 0, 1} : current.getFirstColor();
  for (NSString *channel in object) {
    NSNumber *const number = _number(object[channel]);
    if (!number || ![@[ @"R", @"G", @"B", @"A" ] containsObject:channel]) {
      return _error(@"Color channels are R, G, B and A, each a number from 0 to 1: %@ is not.", channel);
    }
    if ([channel isEqualToString:@"R"]) {
      color.x = number.floatValue;
    } else if ([channel isEqualToString:@"G"]) {
      color.y = number.floatValue;
    } else if ([channel isEqualToString:@"B"]) {
      color.z = number.floatValue;
    } else {
      color.w = number.floatValue;
    }
  }
  return [DEMCPEditResult resultWithValue:[DEValue valueWithGradientColor:GradientColor(color)]];
}

- (DEMCPEditResult<DEValue *> *)_gradientForJSON:(NSDictionary<NSString *, id> *)gradient
{
  NSString *const type = DESafeString(gradient[@"type"]);
  if (![type isEqualToString:@"Linear"] && ![type isEqualToString:@"Radial"]) {
    return _error(@R"(a gradient's type is "Linear" or "Radial".)");
  }
  NSArray *const stopsJSON = DESafeArray(gradient[@"stops"]);
  if (stopsJSON.count < 2) {
    return _error(@R"(a gradient has at least two stops, each { "position", "color" }.)");
  }
  std::vector<GradientStop> stops;
  for (id stopJSON in stopsJSON) {
    NSDictionary<NSString *, id> *const stop = DESafeDictionary(stopJSON);
    NSNumber *const position = _number(stop[@"position"]);
    DEMCPEditResult<DEValue *> *const color = stop[@"color"]
      ? [self _colorForJSON:stop[@"color"] ?: [NSNull null]
               currentValue:[DEValue valueWithColorSRGBComponents:{0, 0, 0, 1}]
                  solidOnly:YES]
      : nil;
    if (!position || !color.value) {
      return _error(@R"(each gradient stop is { "position": 0…1, "color": … }%@)",
                    color.errorMessage ? [@": " stringByAppendingString:color.errorMessage ?: @""] : @".");
    }
    stops.push_back(GradientStop {position.floatValue, color.value.gradientColorValue.getFirstColor()});
  }
  const auto point = ^FloatVec2(id json, FloatVec2 fallback) {
    NSDictionary<NSString *, id> *const object = DESafeDictionary(json);
    return object ? FloatVec2 {_number(object[@"X"]).floatValue, _number(object[@"Y"]).floatValue} : fallback;
  };
  NSNumber *const ratio = _number(gradient[@"ratio"]);
  const GradientColor color(stops,
                            [type isEqualToString:@"Radial"] ? GradientColorType::RADIAL : GradientColorType::LINEAR,
                            point(gradient[@"start"], FloatVec2 {0, 0}),
                            point(gradient[@"end"], FloatVec2 {1, 1}),
                            ratio ? ratio.floatValue : 1.0f);
  return [DEMCPEditResult resultWithValue:[DEValue valueWithGradientColor:color]];
}

/// Path elements as read shows them: `{ "type": "moveTo" | "lineTo" | "curveTo" | "closePath", "point", "curveFrom", "curveTo" }`.
- (DEMCPEditResult<DEValue *> *)_pathForJSON:(id)json
{
  NSArray *const elements = DESafeArray(json);
  if (!elements) {
    return _error(@"Bezier takes a list of path elements, not %@.", _describe(json));
  }
  const auto point = ^BOOL(NSDictionary<NSString *, id> *element, NSString *key, std::vector<FloatVec2> &points) {
    NSDictionary<NSString *, id> *const object = DESafeDictionary(element[key]);
    NSNumber *const x = _number(object[@"X"]);
    NSNumber *const y = _number(object[@"Y"]);
    if (!x || !y) {
      return NO;
    }
    points.push_back(FloatVec2 {x.floatValue, y.floatValue});
    return YES;
  };
  Path path;
  for (id elementJSON in elements) {
    NSDictionary<NSString *, id> *const element = DESafeDictionary(elementJSON);
    NSString *const type = DESafeString(element[@"type"]) ?: @"";
    PathElement pathElement;
    if ([type isEqualToString:@"moveTo"] || [type isEqualToString:@"lineTo"]) {
      pathElement.instruction = [type isEqualToString:@"moveTo"] ? PathInstruction::MoveTo : PathInstruction::LineTo;
      if (!point(element, @"point", pathElement.points)) {
        return _error(@R"(a %@ element needs "point": { "X", "Y" }.)", type);
      }
    } else if ([type isEqualToString:@"curveTo"]) {
      pathElement.instruction = PathInstruction::CurveTo;
      if (!point(element, @"curveFrom", pathElement.points) || !point(element, @"curveTo", pathElement.points) ||
          !point(element, @"point", pathElement.points)) {
        return _error(@R"(a curveTo element needs "curveFrom", "curveTo" and "point", each { "X", "Y" }.)");
      }
    } else if ([type isEqualToString:@"closePath"]) {
      pathElement.instruction = PathInstruction::Close;
    } else {
      return _error(@"path elements are moveTo, lineTo, curveTo or closePath, not %@.", _describe(type));
    }
    path.elements.push_back(pathElement);
  }
  return [DEMCPEditResult resultWithValue:[DEValue valueWithPath:[DEPathModel modelWithEnginePath:path]]];
}

- (DEMCPEditResult<DEValue *> *)_unstructuredForJSON:(id)json typeInfo:(DETypeInfo *)typeInfo
{
  NSDictionary<NSString *, id> *const object = DESafeDictionary(json);
  if (DEValueTypeIsLayerID(typeInfo.type, typeInfo.subtype)) {
    if (!object || !object[@"layer"]) {
      return _error(@R"(Layer takes { "layer": <layer id> } or { "layer": null }, not %@.)", _describe(json));
    }
    if (object[@"layer"] == [NSNull null]) {
      return [DEMCPEditResult resultWithValue:[DEValue valueWithUnstructured:@(DEIdentifierInvalid)]];
    }
    NSString *const layerID = DESafeString(object[@"layer"]) ?: @"";
    DEPatchInstance *const layer = DEMCPPatchForShortID(layerID, _container, _modelController);
    if (!layer.isLayer) {
      return _error(@"%@ is not a layer in this container.", _describe(layerID));
    }
    return [DEMCPEditResult resultWithValue:[DEValue valueWithUnstructured:@(layer.identifier)]];
  }
  if (typeInfo.subtype.unstructuredSubtype == DEValueSubtypeUnstructured::Font) {
    if (DESafeString(json) || (object && DESafeString(object[@"name"]))) {
      return [DEMCPEditResult resultWithValue:[DEValue valueWithUnstructured:json]];
    }
    return _error(@R"(Font takes a font name, or { "name", <axis>: value } for a variable font, not %@.)",
                  _describe(json));
  }
  if (!object || !object[@"json"] || object.count != 1) {
    return _error(@R"(JSON takes { "json": <any JSON> }, so keys like "from" are never misread; not %@.)",
                  _describe(json));
  }
  return [DEMCPEditResult resultWithValue:[DEValue valueWithUnstructured:object[@"json"]]];
}

/// `{ "resource": <handle> }`, a handle read showed for this document.
- (DEMCPEditResult<DEValue *> *)_resourceForJSON:(id)json type:(DEValueType)type typeName:(NSString *)typeName
{
  NSString *const handle = DESafeString(DESafeDictionary(json)[@"resource"]);
  if (!handle) {
    return _error(
      @R"(%@ takes { "resource": <handle> } as read shows it, or "$name" for one addResource added, not %@.)",
      typeName,
      _describe(json));
  }
  if ([handle hasPrefix:@"$"]) {
    DEValue *const added = _resourceNames[[handle substringFromIndex:1]];
    if (!added) {
      return _error(@"%@ names no resource this call added (addResource's `as`).", handle);
    }
    if (added.type != type) {
      return _error(@"%@ is %@ file, which %@ does not take.", handle, _articleTypeName(added.type), typeName);
    }
    return [DEMCPEditResult resultWithValue:added];
  }
  DECompactIdentifierEntry *const entry =
    [[_modelController compactIdentifierRegistryForResources] resolveCompactString:handle].resolvedEntry;
  if (!entry) {
    return _error(@"no resource %@ in this document.", handle);
  }
  const DEOpaque opaque = entry.identifier;
  DEValue *const value = type == DEValueType::IMAGE ? [DEValue valueWithImage:opaque]
    : type == DEValueType::VIDEO                    ? [DEValue valueWithVideo:opaque]
    : type == DEValueType::SOUND                    ? [DEValue valueWithSound:opaque]
    : type == DEValueType::MODEL_3D                 ? [DEValue valueWith3DModel:opaque]
    : type == DEValueType::KEYFRAMES                ? [DEValue valueWithKeyframes:opaque]
    : type == DEValueType::SPARK_EFFECT             ? [DEValue valueWithSparkEffect:opaque]
                                                    : [DEValue valueWithLottieAnimation:opaque];
  return [DEMCPEditResult resultWithValue:value];
}

@end

NS_ASSUME_NONNULL_END
