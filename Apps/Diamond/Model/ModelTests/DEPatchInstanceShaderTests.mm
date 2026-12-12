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

#import <XCTest/XCTest.h>

#import <Model/DComponentReference+Utils.h>
#import <Model/DECommonPatches.h>
#import <Model/DEPatchEditorData+Utils.h>
#import <Model/DEPatchInstance+Shader.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>
#import <Model/DEValueType.h>
#import <diamond/foundation/builtins.h>
#import <diamond/foundation/layer_ports.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEPatchInstanceShaderTests : XCTestCase
@end

@implementation DEPatchInstanceShaderTests

#pragma mark - Helper Methods

/// Creates a minimal shader layer patch instance for testing with hidden shader ports
- (DEBuiltinInstance *)_createShaderPatchWithHiddenPorts
{
  DEPortEditorData *hiddenEditorData = [[DEPortEditorData defaultEditorData] withHidden:YES];
  DETypeInfo *stringTypeInfo = [DETypeInfo typeInfoWithType:DEValueType::STRING];

  DEPortModel *skslPort = [[DEPortModel alloc] initWithName:@"_skslShaderSource"
                                                 identifier:DEIdentifierCreate()
                                                        tag:diamond::engine::LayerPorts::SHADER_SKSL_SOURCE
                                                   typeInfo:stringTypeInfo
                                               defaultValue:[DEValue valueWithString:@""]
                                                 editorData:hiddenEditorData
                                               loopBehavior:DEPortLoopBehavior::Default
                                              virtualPortID:DEIdentifierInvalid];

  DEPortModel *metalPort = [[DEPortModel alloc] initWithName:@"_metalShaderSource"
                                                  identifier:DEIdentifierCreate()
                                                         tag:diamond::engine::LayerPorts::SHADER_METAL_SOURCE
                                                    typeInfo:stringTypeInfo
                                                defaultValue:[DEValue valueWithString:@""]
                                                  editorData:hiddenEditorData
                                                loopBehavior:DEPortLoopBehavior::Default
                                               virtualPortID:DEIdentifierInvalid];

  DEPortModel *uniformsPort = [[DEPortModel alloc] initWithName:@"_shaderUniforms"
                                                     identifier:DEIdentifierCreate()
                                                            tag:diamond::engine::LayerPorts::SHADER_UNIFORMS
                                                       typeInfo:stringTypeInfo
                                                   defaultValue:[DEValue valueWithString:@""]
                                                     editorData:hiddenEditorData
                                                   loopBehavior:DEPortLoopBehavior::Default
                                                  virtualPortID:DEIdentifierInvalid];

  return [DEBuiltinInstance modelWithIdentifier:DEIdentifierCreate()
                                        builtin:(DEIdentifier)diamond::engine::Builtin::SHADER_LAYER
                                      prototype:DEPatchPrototypeShaderLayer
                             componentReference:[DComponentReference emptyBecauseNotAComponent]
                                           type:DEPatchTypeLayer
                                           name:@""
                                         inputs:@[ skslPort, metalPort, uniformsPort ]
                                        outputs:@[]
                                     patchGraph:nil
                                 layerHierarchy:nil
                                     editorData:[DEPatchEditorData emptyRootEditorData]
                            replaceableBuiltins:nil
                               isPatchEphemeral:NO];
}

/// Finds the first dynamic uniform port (non-hidden, with tag in shader uniform range) in a patch
- (nullable DEPortModel *)_findUniformPortInPatch:(DEPatchInstance *)patch
{
  for (DEPortModel *port in patch.inputs) {
    if (!port.editorData.hidden && port.tag >= diamond::engine::LayerPorts::SHADER_UNIFORM_BASE &&
        port.tag <= diamond::engine::LayerPorts::SHADER_UNIFORM_MAX) {
      return port;
    }
  }
  return nil;
}

/// Finds all dynamic uniform ports in a patch
- (NSArray<DEPortModel *> *)_findAllUniformPortsInPatch:(DEPatchInstance *)patch
{
  NSMutableArray<DEPortModel *> *uniformPorts = [NSMutableArray array];
  for (DEPortModel *port in patch.inputs) {
    if (!port.editorData.hidden && port.tag >= diamond::engine::LayerPorts::SHADER_UNIFORM_BASE &&
        port.tag <= diamond::engine::LayerPorts::SHADER_UNIFORM_MAX) {
      [uniformPorts addObject:port];
    }
  }
  return uniformPorts;
}

#pragma mark - Layer Classification Tests

- (void)testShaderLayerCanContainChildLayers
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];

  XCTAssertTrue([patch canContainChildLayers:(id<DEMainLookup>)[NSObject new]]);
}

- (void)testShaderLayerDoesNotContainVirtualSublayer
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];

  XCTAssertFalse(patch.shouldContainVirtualSublayer);
}

#pragma mark - Type Mapping Tests

- (void)testFloatTypeMapsToFloat
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];
  NSString *uniformsJSON = @R"([{"name": "myFloat", "type": "float"}])";

  DEPatchInstance *result = [patch modelWithPortsFromUniformsJSON:uniformsJSON error:nil];

  XCTAssertNotNil(result);
  DEPortModel *uniformPort = [self _findUniformPortInPatch:result];
  XCTAssertNotNil(uniformPort);
  XCTAssertEqualObjects(uniformPort.name, @"myFloat");
  XCTAssertEqual(uniformPort.typeInfo.type, diamond::engine::Type::FLOAT);
}

- (void)testHalfTypeMapsToFloat
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];
  NSString *uniformsJSON = @R"([{"name": "myHalf", "type": "half"}])";

  DEPatchInstance *result = [patch modelWithPortsFromUniformsJSON:uniformsJSON error:nil];

  XCTAssertNotNil(result);
  DEPortModel *uniformPort = [self _findUniformPortInPatch:result];
  XCTAssertNotNil(uniformPort);
  XCTAssertEqual(uniformPort.typeInfo.type, diamond::engine::Type::FLOAT);
}

- (void)testFloat2TypeMapsToVec2
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];
  NSString *uniformsJSON = @R"([{"name": "myVec2", "type": "float2"}])";

  DEPatchInstance *result = [patch modelWithPortsFromUniformsJSON:uniformsJSON error:nil];

  XCTAssertNotNil(result);
  DEPortModel *uniformPort = [self _findUniformPortInPatch:result];
  XCTAssertNotNil(uniformPort);
  XCTAssertEqual(uniformPort.typeInfo.type, diamond::engine::Type::VEC2);
}

- (void)testHalf2TypeMapsToVec2
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];
  NSString *uniformsJSON = @R"([{"name": "myHalf2", "type": "half2"}])";

  DEPatchInstance *result = [patch modelWithPortsFromUniformsJSON:uniformsJSON error:nil];

  XCTAssertNotNil(result);
  DEPortModel *uniformPort = [self _findUniformPortInPatch:result];
  XCTAssertNotNil(uniformPort);
  XCTAssertEqual(uniformPort.typeInfo.type, diamond::engine::Type::VEC2);
}

- (void)testFloat3TypeMapsToVec3
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];
  NSString *uniformsJSON = @R"([{"name": "myVec3", "type": "float3"}])";

  DEPatchInstance *result = [patch modelWithPortsFromUniformsJSON:uniformsJSON error:nil];

  XCTAssertNotNil(result);
  DEPortModel *uniformPort = [self _findUniformPortInPatch:result];
  XCTAssertNotNil(uniformPort);
  XCTAssertEqual(uniformPort.typeInfo.type, diamond::engine::Type::VEC3);
}

- (void)testFloat4TypeMapsToVec4
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];
  NSString *uniformsJSON = @R"([{"name": "myVec4", "type": "float4"}])";

  DEPatchInstance *result = [patch modelWithPortsFromUniformsJSON:uniformsJSON error:nil];

  XCTAssertNotNil(result);
  DEPortModel *uniformPort = [self _findUniformPortInPatch:result];
  XCTAssertNotNil(uniformPort);
  XCTAssertEqual(uniformPort.typeInfo.type, diamond::engine::Type::VEC4);
}

- (void)testLayoutColorFloat4MapsToSolidOnlyColor
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];
  NSString *uniformsJSON = @R"([{"name": "myColor", "type": "float4", "isColor": true}])";

  DEPatchInstance *result = [patch modelWithPortsFromUniformsJSON:uniformsJSON error:nil];

  XCTAssertNotNil(result);
  DEPortModel *uniformPort = [self _findUniformPortInPatch:result];
  XCTAssertNotNil(uniformPort);
  XCTAssertEqual(uniformPort.typeInfo.type, diamond::engine::Type::COLOR);
  XCTAssertEqual(uniformPort.typeInfo.subtype.colorSubtype, DEValueSubtypeColor::SolidOnly);
}

- (void)testHalf4TypeMapsToVec4
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];
  NSString *uniformsJSON = @R"([{"name": "myHalf4", "type": "half4"}])";

  DEPatchInstance *result = [patch modelWithPortsFromUniformsJSON:uniformsJSON error:nil];

  XCTAssertNotNil(result);
  DEPortModel *uniformPort = [self _findUniformPortInPatch:result];
  XCTAssertNotNil(uniformPort);
  XCTAssertEqual(uniformPort.typeInfo.type, diamond::engine::Type::VEC4);
}

- (void)testIntTypeMapsToInteger
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];
  NSString *uniformsJSON = @R"([{"name": "myInt", "type": "int"}])";

  DEPatchInstance *result = [patch modelWithPortsFromUniformsJSON:uniformsJSON error:nil];

  XCTAssertNotNil(result);
  DEPortModel *uniformPort = [self _findUniformPortInPatch:result];
  XCTAssertNotNil(uniformPort);
  XCTAssertEqual(uniformPort.typeInfo.type, diamond::engine::Type::INTEGER);
}

- (void)testInt2TypeMapsToVec2
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];
  NSString *uniformsJSON = @R"([{"name": "myInt2", "type": "int2"}])";

  DEPatchInstance *result = [patch modelWithPortsFromUniformsJSON:uniformsJSON error:nil];

  XCTAssertNotNil(result);
  DEPortModel *uniformPort = [self _findUniformPortInPatch:result];
  XCTAssertNotNil(uniformPort);
  XCTAssertEqual(uniformPort.typeInfo.type, diamond::engine::Type::VEC2);
}

#pragma mark - Unsupported Type Tests

- (void)testShaderTypeNotSupported
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];
  NSString *uniformsJSON = @R"([{"name": "childShader", "type": "shader"}])";

  DEPatchInstance *result = [patch modelWithPortsFromUniformsJSON:uniformsJSON error:nil];

  XCTAssertNotNil(result);
  DEPortModel *uniformPort = [self _findUniformPortInPatch:result];
  XCTAssertNil(uniformPort, @"shader type should not create a port");
}

- (void)testColorFilterTypeNotSupported
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];
  NSString *uniformsJSON = @R"([{"name": "filter", "type": "colorFilter"}])";

  DEPatchInstance *result = [patch modelWithPortsFromUniformsJSON:uniformsJSON error:nil];

  XCTAssertNotNil(result);
  DEPortModel *uniformPort = [self _findUniformPortInPatch:result];
  XCTAssertNil(uniformPort, @"colorFilter type should not create a port");
}

- (void)testBlenderTypeNotSupported
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];
  NSString *uniformsJSON = @R"([{"name": "blend", "type": "blender"}])";

  DEPatchInstance *result = [patch modelWithPortsFromUniformsJSON:uniformsJSON error:nil];

  XCTAssertNotNil(result);
  DEPortModel *uniformPort = [self _findUniformPortInPatch:result];
  XCTAssertNil(uniformPort, @"blender type should not create a port");
}

#pragma mark - Port Category Tests

- (void)testUniformPortHasUniformsCategory
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];
  NSString *uniformsJSON = @R"([{"name": "myValue", "type": "float"}])";

  DEPatchInstance *result = [patch modelWithPortsFromUniformsJSON:uniformsJSON error:nil];

  XCTAssertNotNil(result);
  DEPortModel *uniformPort = [self _findUniformPortInPatch:result];
  XCTAssertNotNil(uniformPort);
  XCTAssertEqualObjects(uniformPort.editorData.category, @"Uniforms");
}

#pragma mark - Multiple Uniforms Tests

- (void)testMultipleUniformsCreateMultiplePorts
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];
  NSString *uniformsJSON = @"["
                           @"{\"name\": \"value1\", \"type\": \"float\"},"
                           @"{\"name\": \"value2\", \"type\": \"float2\"},"
                           @"{\"name\": \"value3\", \"type\": \"int\"}"
                           @"]";

  DEPatchInstance *result = [patch modelWithPortsFromUniformsJSON:uniformsJSON error:nil];

  XCTAssertNotNil(result);
  NSArray<DEPortModel *> *uniformPorts = [self _findAllUniformPortsInPatch:result];

  XCTAssertEqual(uniformPorts.count, 3U);
  XCTAssertEqualObjects(uniformPorts[0].name, @"value1");
  XCTAssertEqualObjects(uniformPorts[1].name, @"value2");
  XCTAssertEqualObjects(uniformPorts[2].name, @"value3");
}

- (void)testMixedSupportedAndUnsupportedTypes
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];
  // shader type should be skipped, others should create ports
  NSString *uniformsJSON = @"["
                           @"{\"name\": \"validFloat\", \"type\": \"float\"},"
                           @"{\"name\": \"invalidShader\", \"type\": \"shader\"},"
                           @"{\"name\": \"validInt\", \"type\": \"int\"}"
                           @"]";

  DEPatchInstance *result = [patch modelWithPortsFromUniformsJSON:uniformsJSON error:nil];

  XCTAssertNotNil(result);
  NSArray<DEPortModel *> *uniformPorts = [self _findAllUniformPortsInPatch:result];

  XCTAssertEqual(uniformPorts.count, 2U);
  XCTAssertEqualObjects(uniformPorts[0].name, @"validFloat");
  XCTAssertEqualObjects(uniformPorts[1].name, @"validInt");
}

#pragma mark - Error Handling Tests

- (void)testEmptyJSONRemovesDynamicPorts
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];

  // First add a uniform
  NSString *uniformsJSON = @R"([{"name": "myValue", "type": "float"}])";
  DEPatchInstance *withUniform = [patch modelWithPortsFromUniformsJSON:uniformsJSON error:nil];
  XCTAssertNotNil(withUniform);
  XCTAssertNotNil([self _findUniformPortInPatch:withUniform]);

  // Now clear uniforms with empty JSON
  DEPatchInstance *cleared = [withUniform modelWithPortsFromUniformsJSON:@"" error:nil];
  XCTAssertNotNil(cleared);

  // Should have no dynamic ports
  DEPortModel *uniformPort = [self _findUniformPortInPatch:cleared];
  XCTAssertNil(uniformPort, @"Empty JSON should remove all dynamic ports");
}

- (void)testInvalidJSONReturnsNilWithError
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];
  NSString *invalidJSON = @"not valid json";

  NSString *error = nil;
  DEPatchInstance *result = [patch modelWithPortsFromUniformsJSON:invalidJSON error:&error];

  XCTAssertNil(result);
  XCTAssertNotNil(error);
}

- (void)testMissingNameFieldSkipsPort
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];
  NSString *uniformsJSON = @R"([{"type": "float"}])"; // Missing "name"

  DEPatchInstance *result = [patch modelWithPortsFromUniformsJSON:uniformsJSON error:nil];

  XCTAssertNotNil(result);
  DEPortModel *uniformPort = [self _findUniformPortInPatch:result];
  XCTAssertNil(uniformPort, @"Missing name field should skip port creation");
}

- (void)testMissingTypeFieldSkipsPort
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];
  NSString *uniformsJSON = @R"([{"name": "myValue"}])"; // Missing "type"

  DEPatchInstance *result = [patch modelWithPortsFromUniformsJSON:uniformsJSON error:nil];

  XCTAssertNotNil(result);
  DEPortModel *uniformPort = [self _findUniformPortInPatch:result];
  XCTAssertNil(uniformPort, @"Missing type field should skip port creation");
}

- (void)testEmptyArrayCreatesNoUniformPorts
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];
  NSString *uniformsJSON = @"[]";

  DEPatchInstance *result = [patch modelWithPortsFromUniformsJSON:uniformsJSON error:nil];

  XCTAssertNotNil(result);
  DEPortModel *uniformPort = [self _findUniformPortInPatch:result];
  XCTAssertNil(uniformPort, @"Empty array should create no uniform ports");
}

#pragma mark - Port Identifier Preservation Tests

- (void)testPortIdentifiersPreservedOnUpdate
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];

  // Add initial uniforms
  NSString *uniformsJSON1 = @R"([{"name": "value1", "type": "float"}])";
  DEPatchInstance *result1 = [patch modelWithPortsFromUniformsJSON:uniformsJSON1 error:nil];
  XCTAssertNotNil(result1);

  DEPortModel *port1 = [self _findUniformPortInPatch:result1];
  XCTAssertNotNil(port1);
  DEIdentifier originalIdentifier = port1.identifier;

  // Update with same uniform (should preserve identifier)
  NSString *uniformsJSON2 = @R"([{"name": "value1", "type": "float"}])";
  DEPatchInstance *result2 = [result1 modelWithPortsFromUniformsJSON:uniformsJSON2 error:nil];
  XCTAssertNotNil(result2);

  DEPortModel *port2 = [self _findUniformPortInPatch:result2];
  XCTAssertNotNil(port2);

  XCTAssertEqual(port2.identifier, originalIdentifier, @"Port identifier should be preserved on update");
}

#pragma mark - Port Tag Tests

- (void)testUniformPortsHaveCorrectTags
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];
  NSString *uniformsJSON = @"["
                           @"{\"name\": \"value1\", \"type\": \"float\"},"
                           @"{\"name\": \"value2\", \"type\": \"float2\"},"
                           @"{\"name\": \"value3\", \"type\": \"int\"}"
                           @"]";

  DEPatchInstance *result = [patch modelWithPortsFromUniformsJSON:uniformsJSON error:nil];

  XCTAssertNotNil(result);
  NSArray<DEPortModel *> *uniformPorts = [self _findAllUniformPortsInPatch:result];

  XCTAssertEqual(uniformPorts.count, 3U);
  // Tags should be SHADER_UNIFORM_BASE + index (14100, 14101, 14102)
  XCTAssertEqual(uniformPorts[0].tag, diamond::engine::LayerPorts::SHADER_UNIFORM_BASE + 0);
  XCTAssertEqual(uniformPorts[1].tag, diamond::engine::LayerPorts::SHADER_UNIFORM_BASE + 1);
  XCTAssertEqual(uniformPorts[2].tag, diamond::engine::LayerPorts::SHADER_UNIFORM_BASE + 2);
}

#pragma mark - //@origami annotation default values

- (void)testAnnotationDefaultValueAppliedToFloat
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];
  NSString *uniformsJSON = @R"([{"name": "pixelWidth", "type": "float", "defaultValue": [0.04]}])";

  DEPatchInstance *result = [patch modelWithPortsFromUniformsJSON:uniformsJSON error:nil];
  XCTAssertNotNil(result);

  DEPortModel *port = [self _findUniformPortInPatch:result];
  XCTAssertNotNil(port);
  XCTAssertEqualWithAccuracy(port.defaultValue.floatValue, 0.04, 1e-6);
}

- (void)testAnnotationDefaultValueAppliedToInt
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];
  NSString *uniformsJSON = @R"([{"name": "mode", "type": "int", "defaultValue": [1]}])";

  DEPatchInstance *result = [patch modelWithPortsFromUniformsJSON:uniformsJSON error:nil];
  XCTAssertNotNil(result);

  DEPortModel *port = [self _findUniformPortInPatch:result];
  XCTAssertNotNil(port);
  XCTAssertEqualWithAccuracy(port.defaultValue.floatValue, 1.0, 1e-6);
}

- (void)testAnnotationMissingDefaultUsesZero
{
  DEPatchInstance *patch = [self _createShaderPatchWithHiddenPorts];
  NSString *uniformsJSON = @R"([{"name": "noDefault", "type": "float"}])";

  DEPatchInstance *result = [patch modelWithPortsFromUniformsJSON:uniformsJSON error:nil];
  XCTAssertNotNil(result);

  DEPortModel *port = [self _findUniformPortInPatch:result];
  XCTAssertNotNil(port);
  XCTAssertEqualWithAccuracy(port.defaultValue.floatValue, 0.0, 1e-6);
}

@end

NS_ASSUME_NONNULL_END
