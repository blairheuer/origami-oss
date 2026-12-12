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

#import <EditorLib/DEInsertionModel+UpgradePatches.h>
#import <EditorLib/DEPatchUpgradeResult.h>
#import <EditorLib/DEPatchUpgradeSizeToDimensionOperation.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorTestInfra/DEPatchLibrary+TestUtils.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEDeprecatedPorts.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue+DefaultValue.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/builtins.h>
#import <diamond/foundation/render_layer.h>

using namespace diamond::engine;

struct DEUpgradeSizeToDimensionTestsTestInfo {
  // This should be set by the test
  DEPatchInstance *patchToUpgrade = nil;

  // This will be automatically set after the upgrade so the testFn can validate them
  DEPatchUpgradeResult *upgradeResult = nil;

  // Block to be called to test the results
  std::function<void(const DEUpgradeSizeToDimensionTestsTestInfo &)> testFn = nullptr;
};

@interface DEUpgradeSizeToDimensionTests : XCTestCase
@end

@implementation DEUpgradeSizeToDimensionTests

#pragma mark - Test Infra

// We make a copy of this so we can use nicer syntax in the tests below.
- (void)_testUpgradeWithInfo:(DEUpgradeSizeToDimensionTestsTestInfo)info
{
  // This test requires a test library so we can get the new builtin patch to upgrade to
  DEPatchLibrary *testLibrary = [DEPatchLibrary readOnlyTestPatchLibrary];

  DERoot *fakeRoot = [DERoot rootWithIdentifier:0 patchGraph:nil layerHierarchy:nil];
  if ([DEPatchUpgradeSizeToDimensionOperation operationValidForPatch:info.patchToUpgrade parentContainer:fakeRoot]) {
    // Perform the actual upgrade
    DEPatchUpgradeResult *result =
      [DEPatchUpgradeSizeToDimensionOperation performUpgradeOnPatch:info.patchToUpgrade
                                                      identifierMap:^(__unused DEIdentifier d) {
                                                        return DEIdentifierInvalid;
                                                      } // This block isn't used but it's a required parameter
                                                      originalPatch:info.patchToUpgrade
                                                          container:fakeRoot
                                     currentContainerInsertionModel:[DEInsertionModel modelWithPatch:fakeRoot]
                                               baseStaticPortValues:[DIdentifierDictionary new]
                                                       patchLibrary:testLibrary
                                                     upgradedStyles:@{}];

    // Set our outputs
    info.upgradeResult = result;
  }

  // Call our result block and let the results be verified!
  info.testFn(info);
}

- (NSArray<DEPortModel *> *)_inputsWithType:(DETypeInfo *)type
{
  // Map input indices to actual ports
  return [@[ @0, @1 ] map:^id(NSNumber *obj) {
    return [[DEPortModel alloc] initWithName:[NSString stringWithFormat:@"Input %lu", obj.unsignedIntegerValue]
                                  identifier:DEIdentifierCreate()
                                         tag:obj.unsignedIntegerValue
                                    typeInfo:type
                                defaultValue:[DEValue defaultValueWithType:type.type hint:type.subtype]
                                  editorData:[DEPortEditorData defaultEditorData]
                                loopBehavior:DEPortLoopBehavior::Default
                               virtualPortID:DEIdentifierInvalid];
  }];
}

- (DEPatchInstance *)_pointPatchWithTypeInfo:(DETypeInfo *)info name:(NSString *)name
{
  return [[DEPatchInstance alloc] initWithIdentifier:DEIdentifierCreate()
                                             builtin:(DEIdentifier)Builtin::MAKE_VEC2
                                           prototype:DEPatchPrototypePoint
                                  componentReference:[DComponentReference emptyBecauseNotAComponent]
                                                type:DEPatchTypeNormal
                                                name:name
                                              inputs:[self _inputsWithType:info]
                                             outputs:@[]
                                          patchGraph:[DEPatchGraph empty]
                                      layerHierarchy:nil
                                          editorData:nil
                                 replaceableBuiltins:@[]
                                    isPatchEphemeral:NO];
}

- (DEPatchInstance *)_oldSizePatch
{
  DETypeInfo *sizeType = [DETypeInfo typeInfoWithType:DEValueType::FLOAT
                                              subtype:{.floatSubtype = DEValueSubtypeFloat::Size}];
  return [self _pointPatchWithTypeInfo:sizeType name:@"Size"];
}

- (DEPatchInstance *)_oldPointPatch
{
  DETypeInfo *positionType = [DETypeInfo typeInfoWithType:DEValueType::FLOAT
                                                  subtype:{.floatSubtype = DEValueSubtypeFloat::Position}];
  return [self _pointPatchWithTypeInfo:positionType name:@"Position"];
}

#pragma mark - Tests

- (void)testOldSizePatchGetsUpdatedToHaveDimensionTypeInputs
{
  [self
    _testUpgradeWithInfo:(DEUpgradeSizeToDimensionTestsTestInfo) {
                           .patchToUpgrade = [self _oldSizePatch],

                           .testFn = [&](DEUpgradeSizeToDimensionTestsTestInfo info) {
                             // Ensure the input types of the upgrade result are Dimension
                             XCTAssertNotNil(info.upgradeResult.upgradedPatch, @"Expected this patch to be upgraded");
                             [info.upgradeResult.upgradedPatch.inputs
                               enumerateObjectsUsingBlock:^(DEPortModel *obj, NSUInteger idx, BOOL *stop) {
                                 XCTAssertTrue(obj.typeInfo.type == DEValueType::DIMENSION,
                                               @"Expect port %@ to be Dimension type",
                                               obj.name);
                               }];
                           }}];
}

- (void)testOldPointPatchDoesntGetUpgradedByThisOperation
{
  [self _testUpgradeWithInfo:(DEUpgradeSizeToDimensionTestsTestInfo) {
                               .patchToUpgrade = [self _oldPointPatch],

                               .testFn = [&](DEUpgradeSizeToDimensionTestsTestInfo info) {
                                 // Ensure the input types of the upgrade result are Dimension
                                 XCTAssertNil(info.upgradeResult.upgradedPatch, @"Expected this patch to skip upgrade");
                               }}];
}

@end
