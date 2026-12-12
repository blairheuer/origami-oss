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

#import <ComponentInfoLib/DESKSLShaderPatchEditor.h>
#import <EditorLib/DEEditorFocus+Constructors.h>
#import <EditorTestInfra/DETestEditor.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DECommonPatches.h>
#import <Model/DELayer+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchEditorData+Utils.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>
#import <Model/DEValueType.h>
#import <diamond/foundation/builtins.h>
#import <diamond/foundation/layer_ports.h>
#import <diamond/foundation/render_state.h>

using namespace diamond::engine;

namespace {
constexpr DEIdentifier kRootIdentifier = 1;

NSString *const kValidShaderSource = @R"(
layout(color) uniform vec4 tint;
uniform float brightness;

half4 main(float2 fragCoord) {
  return half4(tint.rgb * brightness, tint.a);
}
)";

NSString *const kBuiltinImageShaderSource = @R"(
uniform float brightness;

half4 main(float2 fragCoord) {
  return iImage1.eval(fragCoord) * half(brightness);
}
)";

NSString *const kInvalidShaderSource = @R"(
half4 main(float2 fragCoord) {
  return undeclaredVariable;
}
)";
} // namespace

@interface DESKSLShaderPatchEditorIntegrationTests : XCTestCase
@end

@implementation DESKSLShaderPatchEditorIntegrationTests

- (DETestEditor *)_testEditor
{
  DTComposition c = DTComposition(kRootIdentifier);

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  XCTAssertNotNil(testEditor);
  return testEditor;
}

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
                                           name:@"Shader"
                                         inputs:@[ skslPort, metalPort, uniformsPort ]
                                        outputs:@[]
                                     patchGraph:nil
                                 layerHierarchy:nil
                                     editorData:[DEPatchEditorData emptyRootEditorData]
                            replaceableBuiltins:nil
                               isPatchEphemeral:NO];
}

- (DEPatchInstance *)_insertShaderLayerIntoTestEditor:(DETestEditor *)testEditor
{
  DEEditor *editor = testEditor.editor;
  DEPatchInstance *shaderPatch = [self _createShaderPatchWithHiddenPorts];

  DEInsertionModel *insertionModel = [editor rootInsertionModel];
  insertionModel = [insertionModel insertionModelWithPatch:[insertionModel.patch modelByAddingPatch:shaderPatch]];

  NSError *error = nil;
  XCTAssertTrue([editor insertInsertionModel:insertionModel priorityRenderer:nil error:&error],
                @"Insertion model failed if it returned false");
  XCTAssertNil(error, @"error %@", error.description);

  DEPatchInstance *patch = [editor.currentContainer findPatchWithIdentifier:shaderPatch.identifier];
  XCTAssertNotNil(patch);
  return patch;
}

- (DEPatchInstance *)_insertRectangleLayerIntoTestEditor:(DETestEditor *)testEditor
                                     selectedParentPatch:(DEPatchInstance *)selectedParentPatch
{
  DEEditor *editor = testEditor.editor;
  [editor setFocus:[DEEditorFocus layerPatches:@[ @(selectedParentPatch.identifier) ]]];

  DEPatchInstance *rectanglePatch =
    [testEditor.patchLibrary defaultNewInstanceForPrototype:DEPatchPrototypeRectangleLayer].instance;
  XCTAssertNotNil(rectanglePatch);

  DEInsertionModel *insertionModel = [editor rootInsertionModel];
  insertionModel = [insertionModel
    insertionModelWithPatch:[insertionModel.patch modelByAddingPatch:rectanglePatch
                                                            toParent:nil
                                                     selectedPatches:editor.focus.selectedPatches
                                                      mutationSource:DEMutationSourceCanvasDrawing
                                                          mainLookup:testEditor.modelController.mainLookup]];

  NSError *error = nil;
  XCTAssertTrue([editor insertInsertionModel:insertionModel priorityRenderer:nil error:&error],
                @"Insertion model failed if it returned false");
  XCTAssertNil(error, @"error %@", error.description);

  DEPatchInstance *patch = [editor.currentContainer findPatchWithIdentifier:rectanglePatch.identifier];
  XCTAssertNotNil(patch);
  return patch;
}

- (DEPatchInstance *)_shaderPatchInTestEditor:(DETestEditor *)testEditor patchIdentifier:(DEIdentifier)patchIdentifier
{
  DEPatchInstance *patch = [testEditor.editor.currentContainer findPatchWithIdentifier:patchIdentifier];
  XCTAssertNotNil(patch);
  return patch;
}

- (nullable DEPortModel *)_uniformPortNamed:(NSString *)name inPatch:(DEPatchInstance *)patch
{
  for (DEPortModel *port in patch.inputs) {
    if (!port.editorData.hidden && port.tag >= diamond::engine::LayerPorts::SHADER_UNIFORM_BASE &&
        port.tag <= diamond::engine::LayerPorts::SHADER_UNIFORM_MAX && [port.name isEqualToString:name]) {
      return port;
    }
  }

  return nil;
}

- (DEValue *)_valueForPort:(DEPortModel *)port ofPatch:(DEPatchInstance *)patch testEditor:(DETestEditor *)testEditor
{
  DEValue *value = [testEditor.modelController.portValuesManager readValueForPort:port ofPatch:patch];
  XCTAssertNotNil(value);
  return value;
}

- (double)_floatShaderUniformNamed:(NSString *)uniformName
                   patchIdentifier:(DEIdentifier)patchIdentifier
                        testEditor:(DETestEditor *)testEditor
{
  RenderState renderState = [testEditor getRenderState];
  const auto &renderLayer = renderState.getLayerMustCheckIfValid(patchIdentifier, 0);
  XCTAssertTrue(renderLayer.isValid());
  XCTAssertTrue(renderLayer.shader.has_value());

  const auto &uniforms = renderLayer.shader->uniforms;
  XCTAssertEqual(uniforms.type(), diamond::engine::Unstructured::Type::ARRAY);

  const std::string expectedUniformName = uniformName.UTF8String;
  for (const auto &uniformEntry : uniforms.asArray()) {
    XCTAssertEqual(uniformEntry.type(), diamond::engine::Unstructured::Type::MAP);
    const auto &uniformMap = uniformEntry.asMap();
    const auto nameIt = uniformMap.find("name");
    const auto valueIt = uniformMap.find("value");
    if (nameIt != uniformMap.end() && valueIt != uniformMap.end() && nameIt->second.asString() == expectedUniformName) {
      return valueIt->second.asFloat();
    }
  }

  XCTFail(@"Missing shader uniform named %@", uniformName);
  return 0;
}

- (void)testCompileAndApplySource_updatesShaderPatchAndSupportsUndoRedo
{
  DETestEditor *testEditor = [self _testEditor];
  DEPatchInstance *initialPatch = [self _insertShaderLayerIntoTestEditor:testEditor];
  const DEIdentifier shaderLayerIdentifier = initialPatch.identifier;

  DESKSLCompilationResult *result = [DESKSLShaderPatchEditor compileAndApplySource:kValidShaderSource
                                                                 toPatchIdentifier:shaderLayerIdentifier
                                                                            editor:testEditor.editor];

  XCTAssertTrue(result.success);
  XCTAssertEqual(result.errors.count, 0);

  DEPatchInstance *patch = [self _shaderPatchInTestEditor:testEditor patchIdentifier:shaderLayerIdentifier];
  DEPortModel *skslPort = [patch findInputPortWithTag:diamond::engine::LayerPorts::SHADER_SKSL_SOURCE];
  DEPortModel *metalPort = [patch findInputPortWithTag:diamond::engine::LayerPorts::SHADER_METAL_SOURCE];
  DEPortModel *uniformsPort = [patch findInputPortWithTag:diamond::engine::LayerPorts::SHADER_UNIFORMS];
  XCTAssertNotNil(skslPort);
  XCTAssertNotNil(metalPort);
  XCTAssertNotNil(uniformsPort);

  XCTAssertEqualObjects([self _valueForPort:skslPort ofPatch:patch testEditor:testEditor],
                        [DEValue valueWithString:kValidShaderSource]);

  DEValue *metalValue = [self _valueForPort:metalPort ofPatch:patch testEditor:testEditor];
  XCTAssertGreaterThan(metalValue.stringValue.length, 0);

  DEValue *uniformsValue = [self _valueForPort:uniformsPort ofPatch:patch testEditor:testEditor];
  XCTAssertTrue([uniformsValue.stringValue containsString:@"\"tint\""]);
  XCTAssertTrue([uniformsValue.stringValue containsString:@"\"brightness\""]);

  DEPortModel *tintPort = [self _uniformPortNamed:@"tint" inPatch:patch];
  DEPortModel *brightnessPort = [self _uniformPortNamed:@"brightness" inPatch:patch];
  XCTAssertNotNil(tintPort);
  XCTAssertNotNil(brightnessPort);

  [testEditor.editor.undoManager undo];

  patch = [self _shaderPatchInTestEditor:testEditor patchIdentifier:shaderLayerIdentifier];
  skslPort = [patch findInputPortWithTag:diamond::engine::LayerPorts::SHADER_SKSL_SOURCE];
  metalPort = [patch findInputPortWithTag:diamond::engine::LayerPorts::SHADER_METAL_SOURCE];
  uniformsPort = [patch findInputPortWithTag:diamond::engine::LayerPorts::SHADER_UNIFORMS];
  XCTAssertEqualObjects([self _valueForPort:skslPort ofPatch:patch testEditor:testEditor],
                        [DEValue valueWithString:@""]);
  XCTAssertEqualObjects([self _valueForPort:metalPort ofPatch:patch testEditor:testEditor],
                        [DEValue valueWithString:@""]);
  XCTAssertEqualObjects([self _valueForPort:uniformsPort ofPatch:patch testEditor:testEditor],
                        [DEValue valueWithString:@""]);
  XCTAssertNil([self _uniformPortNamed:@"tint" inPatch:patch]);
  XCTAssertNil([self _uniformPortNamed:@"brightness" inPatch:patch]);

  [testEditor.editor.undoManager redo];

  patch = [self _shaderPatchInTestEditor:testEditor patchIdentifier:shaderLayerIdentifier];
  XCTAssertNotNil([self _uniformPortNamed:@"tint" inPatch:patch]);
  XCTAssertNotNil([self _uniformPortNamed:@"brightness" inPatch:patch]);
  skslPort = [patch findInputPortWithTag:diamond::engine::LayerPorts::SHADER_SKSL_SOURCE];
  XCTAssertEqualObjects([self _valueForPort:skslPort ofPatch:patch testEditor:testEditor],
                        [DEValue valueWithString:kValidShaderSource]);
}

- (void)testCompileAndApplySource_onFailurePreservesSourceAndClearsCompiledOutputs
{
  DETestEditor *testEditor = [self _testEditor];
  DEPatchInstance *initialPatch = [self _insertShaderLayerIntoTestEditor:testEditor];
  const DEIdentifier shaderLayerIdentifier = initialPatch.identifier;

  DESKSLCompilationResult *successfulResult = [DESKSLShaderPatchEditor compileAndApplySource:kValidShaderSource
                                                                           toPatchIdentifier:shaderLayerIdentifier
                                                                                      editor:testEditor.editor];
  XCTAssertTrue(successfulResult.success);

  DESKSLCompilationResult *result = [DESKSLShaderPatchEditor compileAndApplySource:kInvalidShaderSource
                                                                 toPatchIdentifier:shaderLayerIdentifier
                                                                            editor:testEditor.editor];

  XCTAssertFalse(result.success);
  XCTAssertGreaterThan(result.errors.count, 0);

  DEPatchInstance *patch = [self _shaderPatchInTestEditor:testEditor patchIdentifier:shaderLayerIdentifier];
  DEPortModel *skslPort = [patch findInputPortWithTag:diamond::engine::LayerPorts::SHADER_SKSL_SOURCE];
  DEPortModel *metalPort = [patch findInputPortWithTag:diamond::engine::LayerPorts::SHADER_METAL_SOURCE];
  DEPortModel *uniformsPort = [patch findInputPortWithTag:diamond::engine::LayerPorts::SHADER_UNIFORMS];

  XCTAssertEqualObjects([self _valueForPort:skslPort ofPatch:patch testEditor:testEditor],
                        [DEValue valueWithString:kInvalidShaderSource]);
  XCTAssertEqualObjects([self _valueForPort:metalPort ofPatch:patch testEditor:testEditor],
                        [DEValue valueWithString:@""]);
  XCTAssertEqualObjects([self _valueForPort:uniformsPort ofPatch:patch testEditor:testEditor],
                        [DEValue valueWithString:@""]);

  XCTAssertNotNil([self _uniformPortNamed:@"tint" inPatch:patch]);
  XCTAssertNotNil([self _uniformPortNamed:@"brightness" inPatch:patch]);
}

- (void)testCompileAndApplySource_withBuiltinImageChildKeepsItHidden
{
  DETestEditor *testEditor = [self _testEditor];
  DEPatchInstance *initialPatch = [self _insertShaderLayerIntoTestEditor:testEditor];
  const DEIdentifier shaderLayerIdentifier = initialPatch.identifier;

  DESKSLCompilationResult *result = [DESKSLShaderPatchEditor compileAndApplySource:kBuiltinImageShaderSource
                                                                 toPatchIdentifier:shaderLayerIdentifier
                                                                            editor:testEditor.editor];

  XCTAssertTrue(result.success);
  XCTAssertEqual(result.errors.count, 0);

  DEPatchInstance *patch = [self _shaderPatchInTestEditor:testEditor patchIdentifier:shaderLayerIdentifier];
  DEPortModel *metalPort = [patch findInputPortWithTag:diamond::engine::LayerPorts::SHADER_METAL_SOURCE];
  DEPortModel *uniformsPort = [patch findInputPortWithTag:diamond::engine::LayerPorts::SHADER_UNIFORMS];
  XCTAssertNotNil(metalPort);
  XCTAssertNotNil(uniformsPort);

  DEValue *metalValue = [self _valueForPort:metalPort ofPatch:patch testEditor:testEditor];
  XCTAssertTrue([metalValue.stringValue containsString:@"iImage1Texture"]);
  XCTAssertTrue([metalValue.stringValue containsString:@"iImage1Sampler"]);

  DEValue *uniformsValue = [self _valueForPort:uniformsPort ofPatch:patch testEditor:testEditor];
  XCTAssertTrue([uniformsValue.stringValue containsString:@"\"brightness\""]);
  XCTAssertFalse([uniformsValue.stringValue containsString:@"\"iImage1\""]);

  XCTAssertNotNil([self _uniformPortNamed:@"brightness" inPatch:patch]);
  XCTAssertNil([self _uniformPortNamed:@"iImage1" inPatch:patch]);
}

- (void)testCompileAndApplySource_rehydratesUniformValuesAfterRecoveringFromInvalidShader
{
  DETestEditor *testEditor = [self _testEditor];
  DEPatchInstance *initialPatch = [self _insertShaderLayerIntoTestEditor:testEditor];
  const DEIdentifier shaderLayerIdentifier = initialPatch.identifier;

  DESKSLCompilationResult *initialCompileResult = [DESKSLShaderPatchEditor compileAndApplySource:kValidShaderSource
                                                                               toPatchIdentifier:shaderLayerIdentifier
                                                                                          editor:testEditor.editor];
  XCTAssertTrue(initialCompileResult.success);

  DEPatchInstance *patch = [self _shaderPatchInTestEditor:testEditor patchIdentifier:shaderLayerIdentifier];
  DEPortModel *brightnessPort = [self _uniformPortNamed:@"brightness" inPatch:patch];
  XCTAssertNotNil(brightnessPort);

  [testEditor.modelController.portValuesManager writeValue:[DEValue valueWithFloat:0.5f]
                                                   forPort:brightnessPort.identifier];
  [testEditor evaluateAndWaitEditorUpdate:self];

  XCTAssertEqualWithAccuracy([self _floatShaderUniformNamed:@"brightness"
                                            patchIdentifier:shaderLayerIdentifier
                                                 testEditor:testEditor],
                             0.5,
                             0.0001);

  DESKSLCompilationResult *invalidCompileResult = [DESKSLShaderPatchEditor compileAndApplySource:kInvalidShaderSource
                                                                               toPatchIdentifier:shaderLayerIdentifier
                                                                                          editor:testEditor.editor];
  XCTAssertFalse(invalidCompileResult.success);
  [testEditor evaluateAndWaitEditorUpdate:self];

  DESKSLCompilationResult *recoveredCompileResult = [DESKSLShaderPatchEditor compileAndApplySource:kValidShaderSource
                                                                                 toPatchIdentifier:shaderLayerIdentifier
                                                                                            editor:testEditor.editor];
  XCTAssertTrue(recoveredCompileResult.success);
  [testEditor evaluateAndWaitEditorUpdate:self];

  patch = [self _shaderPatchInTestEditor:testEditor patchIdentifier:shaderLayerIdentifier];
  brightnessPort = [self _uniformPortNamed:@"brightness" inPatch:patch];
  XCTAssertNotNil(brightnessPort);
  XCTAssertEqualObjects([self _valueForPort:brightnessPort ofPatch:patch testEditor:testEditor],
                        [DEValue valueWithFloat:0.5f]);
  XCTAssertEqualWithAccuracy([self _floatShaderUniformNamed:@"brightness"
                                            patchIdentifier:shaderLayerIdentifier
                                                 testEditor:testEditor],
                             0.5,
                             0.0001);
}

- (void)testShaderLayerInsertion_canContainChildrenWithoutVirtualSublayer
{
  DETestEditor *testEditor = [self _testEditor];
  DEPatchInstance *shaderPatch = [self _insertShaderLayerIntoTestEditor:testEditor];

  XCTAssertTrue([shaderPatch canContainChildLayers:testEditor.modelController.mainLookup]);
  XCTAssertFalse(shaderPatch.shouldContainVirtualSublayer);
}

- (void)testInsertingRectangleWithShaderLayerSelected_insertsInsideShaderLayer
{
  DETestEditor *testEditor = [self _testEditor];
  DEPatchInstance *shaderPatch = [self _insertShaderLayerIntoTestEditor:testEditor];
  DEPatchInstance *rectanglePatch = [self _insertRectangleLayerIntoTestEditor:testEditor
                                                          selectedParentPatch:shaderPatch];

  DELayer *rootLayer = testEditor.editor.currentContainer.layerHierarchy.root;
  XCTAssertEqual(rootLayer.sublayers.count, 1);

  DELayer *insertedShaderLayer = rootLayer.sublayers.firstObject;
  XCTAssertEqual(insertedShaderLayer.identifier, shaderPatch.identifier);
  XCTAssertEqual(insertedShaderLayer.sublayers.count, 1);
  XCTAssertEqual(insertedShaderLayer.sublayers.firstObject.identifier, rectanglePatch.identifier);
}

@end
