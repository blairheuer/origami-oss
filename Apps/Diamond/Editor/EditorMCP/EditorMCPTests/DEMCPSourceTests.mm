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

#import <EditorLib/DEEditor.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEModelController+JavaScriptSource.h>
#import <EditorLib/DEResourceManager.h>
#import <EditorMCP/DEMCPEditTool.h>
#import <EditorMCP/DEMCPReadSourceTool.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorTestInfra/DERealBuiltinTestCase.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <EditorUtils/DEUndoManager.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DECommonPatches.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchEditorData+Utils.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEResourceInfo.h>
#import <Model/DEResourceInfo+Utils.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/builtins.h>
#import <diamond/foundation/layer_ports.h>

NS_ASSUME_NONNULL_BEGIN

namespace {
NSString *const kOneInputScript = @"var patch = new Patch();\n"
                                   "patch.inputs = [new PatchInput('Input', types.NUMBER)];\n"
                                   "patch.outputs = [new PatchOutput('Output', types.NUMBER)];\n"
                                   "return patch;";
NSString *const kTwoInputScript =
  @"var patch = new Patch();\n"
   "patch.inputs = [new PatchInput('Input', types.NUMBER), new PatchInput('Enabled', types.BOOLEAN)];\n"
   "patch.outputs = [new PatchOutput('Output', types.NUMBER)];\n"
   "return patch;";
NSString *const kShaderSource = @"layout(color) uniform vec4 tint;\n"
                                 "uniform float brightness;\n"
                                 "half4 main(float2 fragCoord) {\n"
                                 "  return half4(tint.rgb * brightness, tint.a);\n"
                                 "}\n";
NSString *const kBrokenShaderSource = @"half4 main(float2 fragCoord) {\n  return undeclaredVariable;\n}\n";
} // namespace

@interface DEMCPSourceTests : DERealBuiltinTestCase
@end

@implementation DEMCPSourceTests {
  DETestEditor *_testEditor;
  DEModelController *_modelController;
}

- (void)setUp
{
  [super setUp];
  NSError *error = nil;
  DTComposition composition = DTComposition(1);
  _testEditor = [DETestEditor editorFromTestComposition:composition test:self error:&error];
  XCTAssertNil(error, @"%@", error);
  _modelController = _testEditor.editor.modelController;
  // Script files are copied into the document's resources, which the test editor keeps nowhere (/dev/null) by default.
  NSURL *const resources =
    [[NSURL fileURLWithPath:NSTemporaryDirectory()] URLByAppendingPathComponent:NSUUID.UUID.UUIDString isDirectory:YES];
  [NSFileManager.defaultManager createDirectoryAtURL:resources
                         withIntermediateDirectories:YES
                                          attributes:nil
                                               error:nil];
  _modelController.resourceManager.cacheDirectoryURL = resources;
}

- (NSString *)_idOf:(DEIdentifier)identifier
{
  return [[_modelController compactIdentifierRegistryForContainer:_modelController.composition.root]
           compactStringForIdentifier:identifier]
    ?: @"";
}

- (NSDictionary<NSString *, id> *)_setSource:(NSString *)source of:(DEIdentifier)identifier
{
  NSMutableDictionary<NSString *, id> *const answer = [NSMutableDictionary dictionary];
  XCTestExpectation *const answered = [self expectationWithDescription:@"edit answered"];
  [DEMCPEditTool editWithArguments:@{
    @"revision" : @(_modelController.revision),
    @"operations" : @[ @{@"op" : @"setSource", @"id" : [self _idOf:identifier], @"source" : source} ],
  }
                   modelController:_modelController
                        completion:^(NSDictionary<NSString *, id> *result) {
                          [answer addEntriesFromDictionary:result];
                          [answered fulfill];
                        }];
  [self waitForExpectations:@[ answered ] timeout:5];
  return answer;
}

- (NSDictionary<NSString *, id> *)_readSource:(DEIdentifier)identifier
{
  return [DEMCPReadSourceTool sourceWithArguments:@{@"container" : @"root", @"id" : [self _idOf:identifier]}
                                  modelController:_modelController];
}

- (NSArray<NSString *> *)_inputNamesOf:(DEIdentifier)identifier
{
  return
    [[_modelController.composition.root findPatchWithIdentifier:identifier].inputs ?: @[] map:^id(DEPortModel *port) {
      return port.name ?: @"";
    }];
}

- (void)_insert:(DEPatchInstance *)patch values:(NSDictionary<NSNumber *, DEValue *> *)values
{
  DEInsertionModel *const insertionModel = [[[_testEditor.editor rootInsertionModel]
    insertionModelWithPatch:[[_testEditor.editor rootInsertionModel].patch modelByAddingPatch:patch]]
    insertionModelWithValues:values];
  XCTAssertTrue([_testEditor.editor insertInsertionModel:insertionModel]);
}

/// The new script file reaches the resource manager once the engine has it.
- (void)_waitForScriptOf:(DEIdentifier)identifier toBe:(NSString *)source
{
  DEModelController *const modelController = _modelController;
  NSPredicate *const predicate = [NSPredicate predicateWithBlock:^BOOL(id object, NSDictionary *bindings) {
    DEPatchInstance *const patch = [modelController.composition.root findPatchWithIdentifier:identifier];
    return patch && [[modelController javaScriptSourceOfPatch:patch] isEqualToString:source];
  }];
  [self waitForExpectations:@[ [[XCTNSPredicateExpectation alloc] initWithPredicate:predicate object:nil] ] timeout:5];
}

#pragma mark - JavaScript

/// Two JavaScript patches using one script file, as duplicating a JavaScript patch makes.
- (NSArray<NSNumber *> *)_insertJavaScriptPatchesSharingScript
{
  DEResourceInfo *const resource = [_modelController scriptResourceWithSource:kOneInputScript];
  XCTAssertNotNil(resource);
  if (!resource) {
    return @[];
  }
  DEValue *const scriptValue = [DEValue valueWithScriptForOpaque:resource.opaque];
  DEInsertionModel *insertionModel = [_testEditor.editor rootInsertionModel];
  NSMutableDictionary<NSNumber *, DEValue *> *const values = [NSMutableDictionary dictionary];
  NSMutableArray<NSNumber *> *const identifiers = [NSMutableArray array];
  for (NSUInteger index = 0; index < 2; index++) {
    // A JavaScript patch takes the script's ports when its script is set; these only need the script file.
    DEPatchInstance *const patch =
      [self.patchLibrary defaultNewInstanceForPrototype:DEPatchPrototypeJavascript].instance;
    XCTAssertNotNil(patch);
    if (patch) {
      insertionModel = [insertionModel insertionModelWithPatch:[insertionModel.patch modelByAddingPatch:patch]];
      values[@(patch.inputs.firstObject.identifier)] = scriptValue;
      [identifiers addObject:@(patch.identifier)];
    }
  }
  insertionModel = [[insertionModel insertionModelWithValues:values] insertionModelWithResources:@[ resource ]];
  XCTAssertTrue([_testEditor.editor insertInsertionModel:insertionModel]);
  return identifiers;
}

- (void)test_aJavaScriptPatchsScript_isReadAndSet_forEveryPatchSharingIt_asOneUndoStep
{
  NSArray<NSNumber *> *const patches = [self _insertJavaScriptPatchesSharingScript];
  const DEIdentifier first = patches.firstObject.deIdentifierValue;
  const DEIdentifier second = patches.lastObject.deIdentifierValue;

  NSDictionary<NSString *, id> *const before = [self _readSource:first];
  XCTAssertEqualObjects(before[@"kind"], @"javascript");
  XCTAssertEqualObjects(before[@"source"], kOneInputScript);
  XCTAssertEqualObjects(before[@"sharedWith"], (@[ @{@"container" : @"root", @"id" : [self _idOf:second]} ]));

  NSDictionary<NSString *, id> *const result = [self _setSource:kTwoInputScript of:first];
  XCTAssertNil(result[@"error"], @"%@", result);
  XCTAssertTrue([[self _inputNamesOf:first] containsObject:@"Enabled"]);
  XCTAssertTrue([[self _inputNamesOf:second] containsObject:@"Enabled"], @"the patch sharing the script changes too");
  [self _waitForScriptOf:second toBe:kTwoInputScript];
  XCTAssertEqualObjects([self _readSource:second][@"source"], kTwoInputScript);

  [_modelController.undoManager undo];
  XCTAssertFalse([[self _inputNamesOf:first] containsObject:@"Enabled"]);
  XCTAssertFalse([[self _inputNamesOf:second] containsObject:@"Enabled"]);
  XCTAssertEqualObjects([self _readSource:first][@"source"], kOneInputScript);
}

- (void)test_afterASourceChange_theAnswerHasWhatTheChangedPatchesLogged
{
  NSArray<NSNumber *> *const patches = [self _insertJavaScriptPatchesSharingScript];
  NSString *const throwing = [kTwoInputScript
    stringByReplacingOccurrencesOfString:@"return patch;"
                              withString:@"patch.evaluate = function() { throw new Error('boom'); };\nreturn patch;"];
  NSDictionary<NSString *, id> *const result = [self _setSource:throwing of:patches.firstObject.deIdentifierValue];
  XCTAssertNil(result[@"error"], @"%@", result);
  NSArray<NSDictionary<NSString *, id> *> *const diagnostics = DESafeArray(result[@"diagnostics"]);
  XCTAssertEqual(diagnostics.count, 2u, @"both patches sharing the script: %@", result);
  XCTAssertNotNil(diagnostics.firstObject[@"errors"]);
  XCTAssertNotNil(diagnostics.firstObject[@"warnings"]);
}

- (void)test_add_createsAJavaScriptPatch_withItsSource
{
  NSMutableDictionary<NSString *, id> *const answer = [NSMutableDictionary dictionary];
  XCTestExpectation *const answered = [self expectationWithDescription:@"edit answered"];
  [DEMCPEditTool editWithArguments:@{
    @"revision" : @(_modelController.revision),
    @"operations" :
      @[ @{@"op" : @"add", @"as" : @"js", @"prototype" : DEPatchPrototypeJavascript, @"source" : kTwoInputScript} ],
  }
                   modelController:_modelController
                        completion:^(NSDictionary<NSString *, id> *result) {
                          [answer addEntriesFromDictionary:result];
                          [answered fulfill];
                        }];
  [self waitForExpectations:@[ answered ] timeout:5];
  XCTAssertNil(answer[@"error"], @"%@", answer);
  NSString *const shortID = DESafeString(answer[@"created"][@"js"]) ?: @"";
  NSDictionary<NSString *, id> *const source =
    [DEMCPReadSourceTool sourceWithArguments:@{@"container" : @"root", @"id" : shortID}
                             modelController:_modelController];
  XCTAssertEqualObjects(source[@"source"], kTwoInputScript);
  XCTAssertEqual(DESafeArray(answer[@"diagnostics"]).count, 1u, @"%@", answer);
}

- (void)test_aScriptThatDefinesNoPatch_failsWithItsError_andChangesNothing
{
  const DEIdentifier patch = [self _insertJavaScriptPatchesSharingScript].firstObject.deIdentifierValue;
  NSDictionary<NSString *, id> *const result = [self _setSource:@"this is not javascript (" of:patch];
  XCTAssertTrue([DESafeString(result[@"error"]) containsString:@"The script cannot be used"], @"%@", result);
  XCTAssertEqualObjects([self _readSource:patch][@"source"], kOneInputScript);
}

#pragma mark - Shader

- (DEIdentifier)_insertShaderLayer
{
  DEPortEditorData *const hidden = [[DEPortEditorData defaultEditorData] withHidden:YES];
  DETypeInfo *const string = [DETypeInfo typeInfoWithType:DEValueType::STRING];
  NSArray<DEPortModel *> *const inputs = [@[
    @(diamond::engine::LayerPorts::SHADER_SKSL_SOURCE),
    @(diamond::engine::LayerPorts::SHADER_METAL_SOURCE),
    @(diamond::engine::LayerPorts::SHADER_UNIFORMS),
  ] map:^id(NSNumber *tag) {
    return [[DEPortModel alloc] initWithName:@""
                                  identifier:DEIdentifierCreate()
                                         tag:tag.unsignedLongLongValue
                                    typeInfo:string
                                defaultValue:[DEValue valueWithString:@""]
                                  editorData:hidden
                                loopBehavior:DEPortLoopBehavior::Default
                               virtualPortID:DEIdentifierInvalid];
  }];
  DEBuiltinInstance *const shader =
    [DEBuiltinInstance modelWithIdentifier:DEIdentifierCreate()
                                   builtin:static_cast<DEIdentifier>(diamond::engine::Builtin::SHADER_LAYER)
                                 prototype:DEPatchPrototypeShaderLayer
                        componentReference:[DComponentReference emptyBecauseNotAComponent]
                                      type:DEPatchTypeLayer
                                      name:@"Shader"
                                    inputs:inputs
                                   outputs:@[]
                                patchGraph:nil
                            layerHierarchy:nil
                                editorData:[DEPatchEditorData emptyRootEditorData]
                       replaceableBuiltins:nil
                          isPatchEphemeral:NO];
  [self _insert:shader values:@{}];
  return shader.identifier;
}

- (void)test_aShaderLayersSource_isReadAndSet_withItsUniformInputs_asOneUndoStep
{
  const DEIdentifier shader = [self _insertShaderLayer];
  XCTAssertEqualObjects([self _readSource:shader][@"kind"], @"shader");

  NSDictionary<NSString *, id> *const result = [self _setSource:kShaderSource of:shader];
  XCTAssertNil(result[@"error"], @"%@", result);
  XCTAssertEqualObjects([self _readSource:shader][@"source"], kShaderSource);
  NSArray<NSString *> *const inputs = [self _inputNamesOf:shader];
  XCTAssertTrue([inputs containsObject:@"tint"] && [inputs containsObject:@"brightness"], @"%@", inputs);

  [_modelController.undoManager undo];
  XCTAssertEqualObjects([self _readSource:shader][@"source"], @"");
  XCTAssertFalse([[self _inputNamesOf:shader] containsObject:@"tint"]);
}

- (void)test_aShaderThatDoesNotCompile_failsWithTheCompilerErrors_andChangesNothing
{
  const DEIdentifier shader = [self _insertShaderLayer];
  NSDictionary<NSString *, id> *const result = [self _setSource:kBrokenShaderSource of:shader];
  XCTAssertTrue([DESafeString(result[@"error"]) containsString:@"does not compile: line"], @"%@", result);
  XCTAssertEqualObjects([self _readSource:shader][@"source"], @"");
}

@end

NS_ASSUME_NONNULL_END
