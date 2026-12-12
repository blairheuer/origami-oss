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

#import <EditorLib/DEResourceManager.h>
#import <EditorTestInfra/DERealBuiltinTestCase.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorUtils/DEProspectiveResource.h>
#import <Model/DECommonPatches.h>
#import <Model/DELibraryInstance.h>
#import <Model/DEPatchInstance+JS.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEResourceInfo+Utils.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>

@interface DEJavascriptPatchTypeVarianceIntegrationObserver : NSObject <DEModelObserver>

@property (nonatomic, strong) XCTestExpectation *compositionUpdateExpectation;

@end

@implementation DEJavascriptPatchTypeVarianceIntegrationObserver

- (void)modelController:(DEModelController *)modelController
   didUpdateComposition:(DEComposition *)updatedComposition
               withDiff:(DECompositionDiff *)diff
{
  [_compositionUpdateExpectation fulfill];
  _compositionUpdateExpectation = nil;
}

- (void)modelControllerDidUpdateExecutionContext:(DEModelController *)modelController
{
}

- (void)modelController:(DEModelController *)modelController
      didLoadSystemInfo:(DEComponentPublishingSystemInfoModel *)systemInfoModel
{
}

- (void)modelController:(DEModelController *)modelController
    didUpdateSystemInfo:(DEComponentPublishingSystemInfoModel *)systemInfoModel
{
}

- (void)modelController:(DEModelController *)modelController didUpdateResources:(DEResourceManager *)resourceManager
{
}

- (void)modelController:(DEModelController *)modelController
  didUpdatePatchLoopCounts:(DIdentifierDictionary<NSNumber *> *)patchLoopCounts
{
}

- (void)modelController:(DEModelController *)modelController
  didUpdateLayerLoopCounts:(DIdentifierDictionary<NSNumber *> *)layerLoopCounts
{
}

- (void)modelController:(DEModelController *)modelController didUpdateLoopedPorts:(NSSet<NSNumber *> *)loopedPorts
{
}

- (void)modelController:(DEModelController *)modelController
  didUpdateBackwardsEdges:(NSArray<DEConnectionModel *> *)backwardsEdges
{
}

- (void)modelController:(DEModelController *)modelController didUpdateErrorPatches:(NSArray<NSNumber *> *)errorPatches
{
}

- (void)modelController:(DEModelController *)modelController
  didCommitValueForPortId:(DEIdentifier)portID
              commitValue:(DEValue *)value
                 oldValue:(DEValue *)oldValue
{
}

- (void)modelController:(DEModelController *)modelController
      didAddConnections:(NSArray<DEConnectionModel *> *)connections
{
}

- (void)modelController:(DEModelController *)modelController
   didRemoveConnections:(NSArray<DEConnectionModel *> *)connections
{
}

- (void)modelControllerDidAttemptToEditExternalComponent:(DEModelController *)modelController
{
}

@end

@interface DEJavascriptPatchTypeVarianceIntegrationTests : DERealBuiltinTestCase
@end

@implementation DEJavascriptPatchTypeVarianceIntegrationTests {
  DEJavascriptPatchTypeVarianceIntegrationObserver *_modelObserver;
  DETestEditorSettings _settings;
}

- (void)setUp
{
  [super setUp];

  _modelObserver = [DEJavascriptPatchTypeVarianceIntegrationObserver new];
  _settings = {
    .modelObserver = _modelObserver,
  };
}

- (void)tearDown
{
  _modelObserver = nil;
  [super tearDown];
}

- (DETestEditor *)_testEditor
{
  NSError *error = nil;
  DTComposition composition = DTComposition();
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:composition
                                                            settings:_settings
                                                                test:self
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  XCTAssertNotNil(testEditor);
  return testEditor;
}

- (NSURL *)_temporaryJavaScriptFileURLWithName:(NSString *)name contents:(NSString *)contents
{
  NSURL *directoryURL = [NSURL fileURLWithPath:NSTemporaryDirectory() isDirectory:YES];
  NSURL *fileURL =
    [directoryURL URLByAppendingPathComponent:[NSString stringWithFormat:@"%@-%@.js", name, NSUUID.UUID.UUIDString]];
  NSError *writeError = nil;
  BOOL didWrite = [contents writeToURL:fileURL atomically:YES encoding:NSUTF8StringEncoding error:&writeError];
  XCTAssertTrue(didWrite);
  XCTAssertNil(writeError);
  return fileURL;
}

- (DEResourceInfo *)_uploadedScriptResourceForEditor:(DETestEditor *)testEditor
                                             fileURL:(NSURL *)fileURL
                                               value:(DEValue **)value
{
  __block NSArray<DEResourceInfo *> *resolvedResources = nil;
  XCTestExpectation *resolveExpectation = [self expectationWithDescription:@"Resolve script resource"];
  DEProspectiveResource *resource = [DEProspectiveResource resourceWithURL:fileURL liveResource:NO];
  [testEditor.modelController.resourceManager
    resolveProspectiveResources:@[ resource ]
                     completion:^(NSArray<DEResourceInfo *> *processedResources,
                                  NSDictionary<NSNumber *, DEValue *> *valuesByOpaque,
                                  NSArray<DEProspectiveResource *> *failures) {
                       resolvedResources = processedResources;
                       XCTAssertEqual(failures.count, 0);
                       XCTAssertEqual(processedResources.count, 1);
                       [resolveExpectation fulfill];
                     }];
  [self waitForExpectations:@[ resolveExpectation ] timeout:5.0];

  __block NSArray<DEResourceInfo *> *uploadedResources = nil;
  XCTestExpectation *uploadExpectation = [self expectationWithDescription:@"Upload script resource"];
  [testEditor.modelController.resourceManager uploadResourcesToEngine:resolvedResources
                                                           completion:^(NSArray<DEResourceInfo *> *processedResources) {
                                                             uploadedResources = processedResources;
                                                             [uploadExpectation fulfill];
                                                           }];
  [self waitForExpectations:@[ uploadExpectation ] timeout:5.0];

  XCTAssertEqual(uploadedResources.count, 1);
  DEResourceInfo *resourceInfo = uploadedResources.firstObject;
  if (value) {
    *value = resourceInfo.value;
  }
  return resourceInfo;
}

- (nullable DEPatchInstance *)_firstJavaScriptPatchInEditor:(DETestEditor *)testEditor
{
  for (DEPatchInstance *patch in testEditor.modelController.composition.root.patchGraph.patches) {
    if ([patch.prototype isEqualToString:DEPatchPrototypeJavascript]) {
      return patch;
    }
  }
  return nil;
}

- (nullable DEPatchInstance *)_insertJavaScriptPatchInEditor:(DETestEditor *)testEditor
                                                      script:(NSString *)script
                                               resourceValue:(DEValue *)resourceValue
                                                       error:(NSString **)error
{
  DELibraryInstance libraryInstance =
    [testEditor.patchLibrary defaultNewInstanceForPrototype:DEPatchPrototypeJavascript];
  DEPatchInstance *patch = [libraryInstance.instance modelWithPortsFromScript:script error:error];
  if (!patch) {
    return nil;
  }

  DEInsertionModel *insertionModel = [testEditor.editor rootInsertionModel];
  insertionModel = [insertionModel
    insertionModelWithPatch:[insertionModel.patch modelByAddingPatch:patch
                                                            toParent:nil
                                                     selectedPatches:testEditor.editor.focus.selectedPatches
                                                      mutationSource:DEMutationSourceCanvasDrawing
                                                          mainLookup:testEditor.modelController.mainLookup]];
  insertionModel = [insertionModel addValues:@{
    @(patch.inputs.firstObject.identifier) : resourceValue,
  }];
  XCTAssertTrue([testEditor.editor insertInsertionModel:insertionModel priorityRenderer:nil error:nil]);
  return [self _firstJavaScriptPatchInEditor:testEditor];
}

- (DEPatchInstance *)_changePatch:(DEPatchInstance *)patch
                           toType:(DEValueType)type
                      usingScript:(NSString *)script
                         inEditor:(DETestEditor *)testEditor
{
  NSString *error = nil;
  DEPatchInstance *updatedPatch = [patch modelWithPortsFromScript:script
                                                preferredTypeInfo:[DETypeInfo typeInfoWithType:type]
                                                            error:&error];
  XCTAssertNotNil(updatedPatch);
  XCTAssertNil(error);

  DEInsertionModel *insertionModel = [testEditor.editor rootInsertionModel];
  insertionModel = [insertionModel insertionModelWithPatch:[insertionModel.patch modelWithUpdate:updatedPatch]];
  XCTAssertTrue([testEditor.editor insertInsertionModel:insertionModel priorityRenderer:nil error:nil]);

  DEPatchInstance *currentPatch = [self _firstJavaScriptPatchInEditor:testEditor];
  XCTAssertNotNil(currentPatch);
  return currentPatch;
}

- (void)testVariantJavaScriptPatchSupportsTypeChangeUndoAndRedo
{
  DETestEditor *testEditor = [self _testEditor];
  NSString *script = @
  "var patch = new Patch();\n"
                      "patch.inputs = [new PatchInput('Input', types.VARIANT)];\n"
                      "patch.outputs = [new PatchOutput('Output', types.VARIANT)];\n"
                      "patch.variants = [types.STRING, types.NUMBER];\n"
                      "return patch;";

  NSURL *fileURL = [self _temporaryJavaScriptFileURLWithName:@"js-variance-integration-type-change" contents:script];
  DEValue *resourceValue = nil;
  [self _uploadedScriptResourceForEditor:testEditor fileURL:fileURL value:&resourceValue];

  NSString *scriptError = nil;
  DEPatchInstance *patch = [self _insertJavaScriptPatchInEditor:testEditor
                                                         script:script
                                                  resourceValue:resourceValue
                                                          error:&scriptError];
  XCTAssertNotNil(patch);
  XCTAssertNil(scriptError);
  XCTAssertEqual(patch.javaScriptSelectedVariantTypeInfo.type, DEValueType::STRING);
  XCTAssertEqual(patch.inputs.count, 2);
  XCTAssertEqual(patch.outputs.count, 1);
  XCTAssertEqual(patch.inputs[1].typeInfo.type, DEValueType::STRING);
  XCTAssertEqual(patch.outputs.firstObject.typeInfo.type, DEValueType::STRING);

  DEIdentifier patchIdentifier = patch.identifier;
  patch = [self _changePatch:patch toType:DEValueType::FLOAT usingScript:script inEditor:testEditor];
  XCTAssertEqual(patch.identifier, patchIdentifier);
  XCTAssertEqual(patch.javaScriptSelectedVariantTypeInfo.type, DEValueType::FLOAT);
  XCTAssertEqual(patch.inputs[1].typeInfo.type, DEValueType::FLOAT);
  XCTAssertEqual(patch.outputs.firstObject.typeInfo.type, DEValueType::FLOAT);

  [testEditor.editor.undoManager undo];
  patch = [self _firstJavaScriptPatchInEditor:testEditor];
  XCTAssertNotNil(patch);
  XCTAssertEqual(patch.identifier, patchIdentifier);
  XCTAssertEqual(patch.javaScriptSelectedVariantTypeInfo.type, DEValueType::STRING);
  XCTAssertEqual(patch.inputs[1].typeInfo.type, DEValueType::STRING);
  XCTAssertEqual(patch.outputs.firstObject.typeInfo.type, DEValueType::STRING);

  [testEditor.editor.undoManager redo];
  patch = [self _firstJavaScriptPatchInEditor:testEditor];
  XCTAssertNotNil(patch);
  XCTAssertEqual(patch.identifier, patchIdentifier);
  XCTAssertEqual(patch.javaScriptSelectedVariantTypeInfo.type, DEValueType::FLOAT);
  XCTAssertEqual(patch.inputs[1].typeInfo.type, DEValueType::FLOAT);
  XCTAssertEqual(patch.outputs.firstObject.typeInfo.type, DEValueType::FLOAT);
}

- (void)testReloadingVariantJavaScriptPatchPreservesSelectedTypeAndUpdatesStructure
{
  DETestEditor *testEditor = [self _testEditor];
  NSString *originalScript = @
  "var patch = new Patch();\n"
                              "patch.inputs = [new PatchInput('Input', types.VARIANT)];\n"
                              "patch.outputs = [new PatchOutput('Output', types.VARIANT)];\n"
                              "patch.variants = [types.STRING, types.NUMBER];\n"
                              "return patch;";

  NSURL *originalURL = [self _temporaryJavaScriptFileURLWithName:@"js-variance-integration-reload-original"
                                                        contents:originalScript];
  DEValue *resourceValue = nil;
  DEResourceInfo *resourceInfo = [self _uploadedScriptResourceForEditor:testEditor
                                                                fileURL:originalURL
                                                                  value:&resourceValue];

  NSString *scriptError = nil;
  DEPatchInstance *patch = [self _insertJavaScriptPatchInEditor:testEditor
                                                         script:originalScript
                                                  resourceValue:resourceValue
                                                          error:&scriptError];
  XCTAssertNotNil(patch);
  XCTAssertNil(scriptError);

  DEIdentifier patchIdentifier = patch.identifier;
  patch = [self _changePatch:patch toType:DEValueType::FLOAT usingScript:originalScript inEditor:testEditor];
  XCTAssertEqual(patch.javaScriptSelectedVariantTypeInfo.type, DEValueType::FLOAT);

  NSString *updatedScript = @
  "var patch = new Patch();\n"
                             "patch.inputs = [\n"
                             "  new PatchInput('Input', types.VARIANT),\n"
                             "  new PatchInput('Enabled', types.BOOLEAN),\n"
                             "];\n"
                             "patch.outputs = [new PatchOutput('Output', types.VARIANT)];\n"
                             "patch.variants = [types.NUMBER, types.STRING, types.POSITION];\n"
                             "return patch;";
  NSURL *updatedURL = [self _temporaryJavaScriptFileURLWithName:@"js-variance-integration-reload-updated"
                                                       contents:updatedScript];

  _modelObserver.compositionUpdateExpectation = [self expectationWithDescription:@"Wait for JavaScript patch reload"];
  [testEditor.modelController.resourceManager updateScript:resourceInfo toResourceAtURL:updatedURL];
  [self waitForExpectations:@[ _modelObserver.compositionUpdateExpectation ] timeout:5.0];

  patch = [self _firstJavaScriptPatchInEditor:testEditor];
  XCTAssertNotNil(patch);
  XCTAssertEqual(patch.identifier, patchIdentifier);
  XCTAssertEqual(patch.javaScriptSelectedVariantTypeInfo.type, DEValueType::FLOAT);
  XCTAssertEqual(patch.inputs.count, 3);
  XCTAssertEqualObjects(patch.inputs[2].name, @"Enabled");
  XCTAssertEqual(patch.inputs[1].typeInfo.type, DEValueType::FLOAT);
  XCTAssertEqual(patch.inputs[2].typeInfo.type, DEValueType::BOOLEAN);
  XCTAssertEqual(patch.outputs.firstObject.typeInfo.type, DEValueType::FLOAT);
}

@end
