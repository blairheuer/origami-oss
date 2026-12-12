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

#import "DEPatchInstance+Shader.h"

#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DEEngineTypes.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue+WireDefs.h>
#import <Utils/DESafeAccess.h>
#import <diamond/foundation/layer_ports.h>
#import <diamond/foundation/types.h>

#import "DEPatchModel+Mutations.h"

NS_ASSUME_NONNULL_BEGIN

namespace {
using namespace diamond::engine;

/// Maps a SKSL uniform type string to an Origami Type.
/// Type strings are lowercase from skslTypeName() (e.g., "float", "float2", "half4").
/// Returns std::nullopt for unsupported types (shader, colorFilter, blender).
std::optional<Type> typeFromUniformTypeString(NSString *typeString)
{
  // Float types (lowercase from skslTypeName)
  if ([typeString isEqualToString:@"float"] || [typeString isEqualToString:@"half"]) {
    return Type::FLOAT;
  }
  if ([typeString isEqualToString:@"float2"] || [typeString isEqualToString:@"half2"] ||
      [typeString isEqualToString:@"int2"]) {
    return Type::VEC2;
  }
  if ([typeString isEqualToString:@"float3"] || [typeString isEqualToString:@"half3"] ||
      [typeString isEqualToString:@"int3"]) {
    return Type::VEC3;
  }
  if ([typeString isEqualToString:@"float4"] || [typeString isEqualToString:@"half4"] ||
      [typeString isEqualToString:@"int4"]) {
    return Type::VEC4;
  }

  // Integer type
  if ([typeString isEqualToString:@"int"]) {
    return Type::INTEGER;
  }

  // Color type - note: skslTypeName returns "float4" for Color, but we handle it
  // specially based on uniform metadata if needed

  // Matrix types - map to Unstructured (not directly supported)
  if ([typeString hasPrefix:@"float2x2"] || [typeString hasPrefix:@"float3x3"] || [typeString hasPrefix:@"float4x4"] ||
      [typeString hasPrefix:@"half2x2"] || [typeString hasPrefix:@"half3x3"] || [typeString hasPrefix:@"half4x4"]) {
    return Type::UNSTRUCTURED;
  }

  // Child effect types are NOT supported as ports
  if ([typeString isEqualToString:@"shader"] || [typeString isEqualToString:@"colorFilter"] ||
      [typeString isEqualToString:@"blender"]) {
    return std::nullopt;
  }

  // Unknown type - default to Unstructured
  return Type::UNSTRUCTURED;
}

/// Creates a default Value for the given Origami type.
Value defaultValueForType(Type type)
{
  switch (type) {
    case Type::FLOAT:
      return Value {0.0f};
    case Type::VEC2:
      return Value {FloatVec2 {0.0f, 0.0f}};
    case Type::VEC3:
      return Value {FloatVec3 {0.0f, 0.0f, 0.0f}};
    case Type::VEC4:
      return Value {FloatVec4 {0.0f, 0.0f, 0.0f, 1.0f}};
    case Type::INTEGER:
      return Value {static_cast<int32_t>(0)};
    case Type::COLOR:
      return Value {GradientColor {{1.0f, 1.0f, 1.0f, 1.0f}}};
    case Type::UNSTRUCTURED:
      return Value {Unstructured {}};
    case Type::BOOLEAN:
      return Value {false};
    case Type::IMAGE:
    case Type::VIDEO:
    case Type::SOUND:
    case Type::PATH:
    case Type::STRING:
    case Type::DATAFILE:
    case Type::SCRIPT:
    case Type::DIMENSION:
    case Type::DIMENSION_VEC2:
    case Type::TEXT_ATTRIBUTES:
    case Type::SPACING:
    case Type::SPACING_VEC2:
    case Type::KEYFRAMES:
    case Type::PHOTO_LIBRARY_ASSET:
    case Type::PATCH_INDEX_PATH:
    case Type::SPARK_EFFECT:
    case Type::LAYER_EFFECTS:
    case Type::LOTTIE_ANIMATION:
    case Type::RAW_DATA:
    case Type::MODEL_3D:
    default:
      // These types are not supported for shader uniforms
      return Value {0.0f};
  }
}

/// Creates TypeInfo for a uniform JSON dictionary.
/// Supports explicit color metadata: { "isColor": true } for layout(color) uniforms.
TypeInfo typeInfoFromUniformDict(NSDictionary *uniformDict)
{
  NSString *typeString = uniformDict[@"type"];
  auto maybeType = typeFromUniformTypeString(typeString);
  Type type = maybeType.has_value() ? maybeType.value() : Type::UNSTRUCTURED;

  NSNumber *isColorNumber = DESafeNumber(uniformDict[@"isColor"]);
  const BOOL isColor = isColorNumber != nil && isColorNumber.boolValue;
  if (isColor) {
    return TypeInfo {Type::COLOR, static_cast<Subtype>(SubtypeColor::SolidOnly)};
  }

  return TypeInfo {type};
}

/// Reads a default value from a //@origami annotation's `defaultValue` array.
/// Falls back to the type's zero-value if the array is empty or has the
/// wrong number of components for the type.
Value defaultValueFromAnnotation(NSArray<NSNumber *> *values, Type type)
{
  switch (type) {
    case Type::FLOAT:
      if (values.count >= 1) {
        return Value {static_cast<float>(values[0].doubleValue)};
      }
      break;
    case Type::VEC2:
      if (values.count >= 2) {
        return Value {FloatVec2 {static_cast<float>(values[0].doubleValue), static_cast<float>(values[1].doubleValue)}};
      }
      break;
    case Type::VEC3:
      if (values.count >= 3) {
        return Value {FloatVec3 {static_cast<float>(values[0].doubleValue),
                                 static_cast<float>(values[1].doubleValue),
                                 static_cast<float>(values[2].doubleValue)}};
      }
      break;
    case Type::VEC4:
      if (values.count >= 4) {
        return Value {FloatVec4 {static_cast<float>(values[0].doubleValue),
                                 static_cast<float>(values[1].doubleValue),
                                 static_cast<float>(values[2].doubleValue),
                                 static_cast<float>(values[3].doubleValue)}};
      }
      break;
    case Type::COLOR:
      if (values.count >= 4) {
        return Value {GradientColor {{static_cast<float>(values[0].doubleValue),
                                      static_cast<float>(values[1].doubleValue),
                                      static_cast<float>(values[2].doubleValue),
                                      static_cast<float>(values[3].doubleValue)}}};
      }
      break;
    case Type::INTEGER:
      if (values.count >= 1) {
        return Value {static_cast<int32_t>(values[0].intValue)};
      }
      break;
    case Type::BOOLEAN:
    case Type::UNSTRUCTURED:
    case Type::IMAGE:
    case Type::VIDEO:
    case Type::SOUND:
    case Type::PATH:
    case Type::STRING:
    case Type::DATAFILE:
    case Type::SCRIPT:
    case Type::DIMENSION:
    case Type::DIMENSION_VEC2:
    case Type::TEXT_ATTRIBUTES:
    case Type::SPACING:
    case Type::SPACING_VEC2:
    case Type::KEYFRAMES:
    case Type::PHOTO_LIBRARY_ASSET:
    case Type::PATCH_INDEX_PATH:
    case Type::SPARK_EFFECT:
    case Type::LAYER_EFFECTS:
    case Type::LOTTIE_ANIMATION:
    case Type::RAW_DATA:
    case Type::MODEL_3D:
    default:
      break;
  }
  return defaultValueForType(type);
}

/// Creates a DEPortModel from uniform JSON dictionary.
/// uniformIndex is used to calculate the port tag (SHADER_UNIFORM_BASE + index).
DEPortModel *_Nullable portModelFromUniformDict(NSDictionary *uniformDict,
                                                DEIdentifier identifier,
                                                NSUInteger uniformIndex)
{
  NSString *name = uniformDict[@"name"];
  NSString *typeString = uniformDict[@"type"];

  if (!name || !typeString) {
    return nil;
  }

  auto maybeType = typeFromUniformTypeString(typeString);
  if (!maybeType.has_value()) {
    return nil;
  }

  TypeInfo typeInfo = typeInfoFromUniformDict(uniformDict);

  Value defaultValue;
  NSArray<NSNumber *> *annotationDefault = DESafeArray(uniformDict[@"defaultValue"]);
  if (annotationDefault.count > 0) {
    defaultValue = defaultValueFromAnnotation(annotationDefault, typeInfo.type);
  } else {
    defaultValue = defaultValueForType(typeInfo.type);
  }

  // Add "Uniforms" category so ports appear grouped in Inspector
  DEPortEditorData *portEditorData = [[DEPortEditorData defaultEditorData] withCategory:@"Uniforms"];

  // Assign a tag from the shader uniform range (14100 + index)
  // This allows ShaderConfiguratorHelper to identify dynamic uniform ports
  DEIdentifier tag = LayerPorts::SHADER_UNIFORM_BASE + static_cast<DEIdentifier>(uniformIndex);

  return [[DEPortModel alloc] initWithName:name
                                identifier:identifier
                                       tag:tag
                                  typeInfo:diamond::DETypeInfoFromWireTypeInfo(typeInfo)
                              defaultValue:[DEValue valueWithWireValue:defaultValue]
                                editorData:portEditorData
                              loopBehavior:DEPortLoopBehavior::Default
                             virtualPortID:DEIdentifierInvalid];
}

/// Creates port models from uniform JSON array, preserving existing port identifiers.
NSMutableArray<DEPortModel *> *portModelsFromUniformsArray(NSArray<NSDictionary *> *uniforms,
                                                           NSArray<DEPortModel *> *existingDynamicPorts)
{
  NSMutableArray<DEPortModel *> *result = [NSMutableArray arrayWithCapacity:uniforms.count];

  for (NSUInteger i = 0; i < uniforms.count; i++) {
    // Preserve existing port identifiers to avoid breaking cables
    DEIdentifier identifier =
      (i < existingDynamicPorts.count) ? existingDynamicPorts[i].identifier : DEIdentifierCreate();

    DEPortModel *port = portModelFromUniformDict(uniforms[i], identifier, i);
    if (port) {
      [result addObject:port];
    }
  }

  return result;
}

/// Returns the number of hidden shader ports at the end of the inputs array.
/// These are: _skslShaderSource, _metalShaderSource, _shaderUniforms
NSUInteger hiddenShaderPortCount(NSArray<DEPortModel *> *inputs)
{
  NSUInteger count = 0;
  for (DEPortModel *port in [inputs reverseObjectEnumerator]) {
    if (port.editorData.hidden) {
      count++;
    } else {
      break;
    }
  }
  return count;
}

/// Returns true if the tag is a dynamic shader uniform port tag (14100-14199)
BOOL isShaderUniformTag(DEIdentifier tag)
{
  return tag >= LayerPorts::SHADER_UNIFORM_BASE && tag <= LayerPorts::SHADER_UNIFORM_MAX;
}
} // namespace

@implementation DEPatchInstance (Shader)

- (nullable instancetype)modelWithPortsFromUniformsJSON:(NSString *)uniformsJSON
                                                  error:(NSString *_Nullable *_Nullable)error
{
  // Parse the JSON
  if (uniformsJSON.length == 0) {
    // Empty uniforms - remove all dynamic ports but keep hidden ports
    NSUInteger hiddenCount = hiddenShaderPortCount(self.inputs);
    NSArray<DEPortModel *> *staticPorts =
      [self.inputs subarrayWithRange:NSMakeRange(0, self.inputs.count - hiddenCount)];
    NSArray<DEPortModel *> *hiddenPorts =
      [self.inputs subarrayWithRange:NSMakeRange(self.inputs.count - hiddenCount, hiddenCount)];

    // Filter out any existing dynamic uniform ports (those with shader uniform tags)
    NSMutableArray<DEPortModel *> *newInputs = [NSMutableArray array];
    for (DEPortModel *port in staticPorts) {
      // Keep only standard layer ports (those that are NOT shader uniform ports)
      if (!isShaderUniformTag(port.tag)) {
        [newInputs addObject:port];
      }
    }
    [newInputs addObjectsFromArray:hiddenPorts];

    return [self modelWithInputs:newInputs];
  }

  NSData *jsonData = [uniformsJSON dataUsingEncoding:NSUTF8StringEncoding];
  if (!jsonData) {
    if (error) {
      *error = @"Failed to encode uniforms JSON as UTF-8";
    }
    return nil;
  }

  NSError *parseError = nil;
  NSArray<NSDictionary *> *uniforms = [NSJSONSerialization JSONObjectWithData:jsonData options:0 error:&parseError];
  if (parseError || ![uniforms isKindOfClass:[NSArray class]]) {
    if (error) {
      *error = [NSString
        stringWithFormat:@"Failed to parse uniforms JSON: %@", parseError.localizedDescription ?: @"Invalid format"];
    }
    return nil;
  }

  // Separate hidden ports from other ports
  NSUInteger hiddenCount = hiddenShaderPortCount(self.inputs);
  NSArray<DEPortModel *> *nonHiddenPorts =
    [self.inputs subarrayWithRange:NSMakeRange(0, self.inputs.count - hiddenCount)];
  NSArray<DEPortModel *> *hiddenPorts =
    [self.inputs subarrayWithRange:NSMakeRange(self.inputs.count - hiddenCount, hiddenCount)];

  // Find existing dynamic uniform ports (non-hidden ports without standard layer port tags)
  // and identify the position to insert uniform ports (before Stroke category)
  NSMutableArray<DEPortModel *> *existingDynamicPorts = [NSMutableArray array];
  NSMutableArray<DEPortModel *> *portsBeforeStroke = [NSMutableArray array];
  NSMutableArray<DEPortModel *> *strokeAndAfterPorts = [NSMutableArray array];

  // Stroke-related port tags
  NSSet<NSNumber *> *strokeTags = [NSSet setWithArray:@[
    @(diamond::engine::LayerPorts::StrokeColor),
    @(diamond::engine::LayerPorts::StrokeWidth),
    @(diamond::engine::LayerPorts::StrokeStart),
    @(diamond::engine::LayerPorts::StrokeEnd)
  ]];

  BOOL reachedStroke = NO;
  for (DEPortModel *port in nonHiddenPorts) {
    // Check if this is a Stroke category port
    if ([strokeTags containsObject:@(port.tag)]) {
      reachedStroke = YES;
    }

    // Check if this is a dynamic shader uniform port
    if (isShaderUniformTag(port.tag)) {
      // Dynamic shader uniform ports - collect for identifier preservation
      [existingDynamicPorts addObject:port];
    } else if (port.tag != DEIdentifierInvalid) {
      // Standard layer ports have valid tags from LayerPorts enum
      if (reachedStroke) {
        [strokeAndAfterPorts addObject:port];
      } else {
        [portsBeforeStroke addObject:port];
      }
    }
    // Note: ports with DEIdentifierInvalid tag are legacy dynamic ports
    // (from before we added shader uniform tags) - they will be dropped
    // and recreated with proper tags
  }

  // Create new dynamic ports from uniforms
  NSMutableArray<DEPortModel *> *newDynamicPorts = portModelsFromUniformsArray(uniforms, existingDynamicPorts);

  // Combine: ports before Stroke + dynamic uniform ports + Stroke and after ports + hidden ports
  // This ensures "Uniforms" category appears before "Stroke" category
  NSMutableArray<DEPortModel *> *newInputs = [NSMutableArray
    arrayWithCapacity:portsBeforeStroke.count + newDynamicPorts.count + strokeAndAfterPorts.count + hiddenPorts.count];
  [newInputs addObjectsFromArray:portsBeforeStroke];
  [newInputs addObjectsFromArray:newDynamicPorts];
  [newInputs addObjectsFromArray:strokeAndAfterPorts];
  [newInputs addObjectsFromArray:hiddenPorts];

  return [self modelWithInputs:newInputs];
}

@end

NS_ASSUME_NONNULL_END
