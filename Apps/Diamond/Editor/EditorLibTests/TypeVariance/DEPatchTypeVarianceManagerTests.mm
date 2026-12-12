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

#import <OCMock/OCMock.h>
#import <XCTest/XCTest.h>

#import <EditorLib/DEEditor.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorLib/DEPatchTypeVarianceManager.h>
#import <EditorLib/DEPortValuesManager.h>
#import <EditorLib/DEResourceManager.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorTestInfra/DERealBuiltinTestCase.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorUtils/DEProspectiveResource.h>
#import <Model/DECommonPatches.h>
#import <Model/DELibraryInstance.h>
#import <Model/DEPatchInstance+JS.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEResourceInfo+Utils.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>
#import <Utils/NSArray+DAdditions.h>

@interface DEPatchTypeVarianceManagerTests : DERealBuiltinTestCase
@end

@implementation DEPatchTypeVarianceManagerTests

- (DETestEditor *)_emptyEditor
{
  NSError *error = nil;
  DTComposition composition = DTComposition();
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:composition test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  XCTAssertNotNil(testEditor);
  return testEditor;
}

- (DEPatchTypeVarianceManager *)_managerWithJavaScriptScript:(NSString *)script
                                               patchInstance:(DEPatchInstance **)patchInstance
{
  NSString *scriptError = nil;
  DELibraryInstance libraryInstance = [self.patchLibrary defaultNewInstanceForPrototype:DEPatchPrototypeJavascript];
  DEPatchInstance *instance = [libraryInstance.instance modelWithPortsFromScript:script error:&scriptError];
  XCTAssertNotNil(instance);
  XCTAssertNil(scriptError);

  NSURL *fileURL = [self _temporaryJavaScriptFileURLWithName:@"js-type-variance-manager" contents:script];
  NSData *scriptData = [script dataUsingEncoding:NSUTF8StringEncoding];
  DEIdentifier resourceOpaque = 42;
  DEResourceInfo *resourceInfo = [[DEResourceInfo alloc] initWithOpaque:resourceOpaque
                                                                   type:DEResourceTypeScript
                                                          containerType:0
                                                                   size:CGSizeZero
                                                                  scale:0
                                                               duration:0
                                                                   name:fileURL.lastPathComponent
                                                                    key:nil
                                                           documentType:nil
                                                            urlsForType:@{@(DEResourceInfoURLTypeFile) : fileURL}
                                                               fileSize:@(scriptData.length)
                                                             fileUTType:@"public.javascript"];

  id resourceManager = OCMClassMock([DEResourceManager class]);
  OCMStub([resourceManager resourceInfoForOpaque:resourceOpaque]).andReturn(resourceInfo);
  OCMStub([resourceManager readDataFromCacheForID:resourceOpaque extension:[OCMArg any]]).andReturn(scriptData);

  id portValuesManager = OCMClassMock([DEPortValuesManager class]);
  OCMStub([portValuesManager valueGetterPortValueForPort:instance.inputs.firstObject])
    .andReturn([DEValue valueWithScriptForOpaque:resourceOpaque]);

  if (patchInstance) {
    *patchInstance = instance;
  }
  return [[DEPatchTypeVarianceManager alloc] initWithPatchLibrary:self.patchLibrary
                                                  resourceManager:resourceManager
                                                portValuesManager:portValuesManager];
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

- (DEPatchInstance *)_insertJavaScriptPatchInEditor:(DETestEditor *)testEditor
                                             script:(NSString *)script
                                      resourceValue:(DEValue *)resourceValue
{
  NSString *scriptError = nil;
  DELibraryInstance libraryInstance =
    [testEditor.patchLibrary defaultNewInstanceForPrototype:DEPatchPrototypeJavascript];
  DEPatchInstance *patch = [libraryInstance.instance modelWithPortsFromScript:script error:&scriptError];
  XCTAssertNotNil(patch);
  XCTAssertNil(scriptError);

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
  for (DEPatchInstance *candidate in testEditor.modelController.composition.root.patchGraph.patches) {
    if ([candidate.prototype isEqualToString:DEPatchPrototypeJavascript]) {
      return candidate;
    }
  }
  return nil;
}

- (void)testBuiltinVariantPatchDelegatesToPatchLibrary
{
  DETestEditor *testEditor = [self _emptyEditor];
  DEPatchInstance *patchInstance =
    [[testEditor.patchLibrary variantPatchForPrototype:DEPatchPrototypeWirelessBroadcaster
                                          withPortType:DEValueType::FLOAT] newUniqueInstance]
      .instance;

  NSArray<DETypeInfo *> *expected = [testEditor.patchLibrary supportedTypesForPatch:patchInstance];
  NSArray<DETypeInfo *> *actual = [testEditor.modelController.typeVarianceManager supportedTypesForPatch:patchInstance];

  XCTAssertEqualObjects([NSSet setWithArray:actual], [NSSet setWithArray:expected]);
  XCTAssertEqual([testEditor.modelController.typeVarianceManager canChangeTypeOfPatch:patchInstance],
                 [testEditor.patchLibrary canChangeTypeOfPatch:patchInstance]);
}

- (void)testBuiltinNonVariantPatchDelegatesToPatchLibrary
{
  DETestEditor *testEditor = [self _emptyEditor];
  DEPatchInstance *patchInstance =
    [testEditor.patchLibrary defaultNewInstanceForPrototype:DEPatchPrototypeSwitch].instance;

  NSArray<DETypeInfo *> *expected = [testEditor.patchLibrary supportedTypesForPatch:patchInstance];
  NSArray<DETypeInfo *> *actual = [testEditor.modelController.typeVarianceManager supportedTypesForPatch:patchInstance];

  XCTAssertEqualObjects([NSSet setWithArray:actual], [NSSet setWithArray:expected]);
  XCTAssertEqual([testEditor.modelController.typeVarianceManager canChangeTypeOfPatch:patchInstance],
                 [testEditor.patchLibrary canChangeTypeOfPatch:patchInstance]);
}

- (void)testJavaScriptPatchWithoutTypeVarianceReturnsNoSupportedTypes
{
  NSString *script = @
  "var patch = new Patch();\n"
                      "patch.inputs = [new PatchInput('Input', types.NUMBER)];\n"
                      "patch.outputs = [new PatchOutput('Output', types.NUMBER)];\n"
                      "return patch;";
  DEPatchInstance *patchInstance = nil;
  DEPatchTypeVarianceManager *manager = [self _managerWithJavaScriptScript:script patchInstance:&patchInstance];
  XCTAssertNotNil(patchInstance);

  NSArray<DETypeInfo *> *supportedTypes = [manager supportedTypesForPatch:patchInstance];
  XCTAssertEqual(supportedTypes.count, 0);
  XCTAssertFalse([manager canChangeTypeOfPatch:patchInstance]);
}

- (void)testJavaScriptPatchWithSingleSupportedVariantDoesNotExposeTypeMenu
{
  NSString *script = @
  "var patch = new Patch();\n"
                      "patch.inputs = [new PatchInput('Input', types.VARIANT)];\n"
                      "patch.outputs = [new PatchOutput('Output', types.VARIANT)];\n"
                      "patch.variants = [types.STRING];\n"
                      "return patch;";
  DEPatchInstance *patchInstance = nil;
  DEPatchTypeVarianceManager *manager = [self _managerWithJavaScriptScript:script patchInstance:&patchInstance];
  XCTAssertNotNil(patchInstance);

  NSArray<DETypeInfo *> *supportedTypes = [manager supportedTypesForPatch:patchInstance];
  XCTAssertEqual(supportedTypes.count, 1);
  XCTAssertEqual(supportedTypes.firstObject.type, DEValueType::STRING);
  XCTAssertFalse([manager canChangeTypeOfPatch:patchInstance]);
}

- (void)testJavaScriptPatchWithMultipleSupportedVariantsReturnsConcreteTypes
{
  NSString *script = @
  "var patch = new Patch();\n"
                      "patch.inputs = [new PatchInput('Input', types.VARIANT)];\n"
                      "patch.outputs = [new PatchOutput('Output', types.VARIANT)];\n"
                      "patch.variants = variants.PLUSABLE;\n"
                      "return patch;";
  DEPatchInstance *patchInstance = nil;
  DEPatchTypeVarianceManager *manager = [self _managerWithJavaScriptScript:script patchInstance:&patchInstance];
  XCTAssertNotNil(patchInstance);

  NSArray<DETypeInfo *> *supportedTypes = [manager supportedTypesForPatch:patchInstance];
  XCTAssertTrue(supportedTypes.count > 1);
  XCTAssertTrue([supportedTypes containsObject:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]]);
  XCTAssertTrue([supportedTypes containsObject:[DETypeInfo typeInfoWithType:DEValueType::STRING]]);
  XCTAssertTrue([manager canChangeTypeOfPatch:patchInstance]);
}

- (void)testWirelessReceiverCannotChangeTypeEvenWhenSupportedTypesExist
{
  DETestEditor *testEditor = [self _emptyEditor];
  DEPatchInstance *patchInstance =
    [[testEditor.patchLibrary variantPatchForPrototype:DEPatchPrototypeWirelessReceiver
                                          withPortType:DEValueType::FLOAT] newUniqueInstance]
      .instance;

  XCTAssertTrue([testEditor.modelController.typeVarianceManager supportedTypesForPatch:patchInstance].count > 1);
  XCTAssertFalse([testEditor.modelController.typeVarianceManager canChangeTypeOfPatch:patchInstance]);
}

@end
