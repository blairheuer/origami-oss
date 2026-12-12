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
#import <EditorLib/DEPatchUpgradeBindingsToDimensionOperation.h>
#import <EditorLib/DEPatchUpgradeResult.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorTestInfra/DEPatchLibrary+TestUtils.h>
#import <EngineBridge/DEBuiltinLibrary.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEDeprecatedPorts.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEPortModel+Mutations.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue+DefaultValue.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/builtins.h>
#import <diamond/foundation/render_layer.h>

using namespace diamond::engine;

struct DEUpgradeBindingsToDimensionTestsTestInfo {
  // This should be set by the test
  DEPatchInstance *patchToUpgrade = nil;

  // This will be automatically set after the upgrade so the testFn can validate them
  DEPatchUpgradeResult *upgradeResult = nil;

  // Block to be called to test the results
  std::function<void(const DEUpgradeBindingsToDimensionTestsTestInfo &)> testFn = nullptr;
};

@interface DEUpgradeBindingsToDimensionTests : XCTestCase
@end

@implementation DEUpgradeBindingsToDimensionTests

#pragma mark - Test Infra

// We make a copy of this so we can use nicer syntax in the tests below.
- (void)_testUpgradeWithInfo:(DEUpgradeBindingsToDimensionTestsTestInfo)info
{
  // This test requires a test library so we can get the new builtin patch to upgrade to
  DEPatchLibrary *testLibrary = [DEPatchLibrary readOnlyTestPatchLibrary];

  // Parent container below doesn't really affect the function, but we can't sent nil, so passing a fake root
  DERoot *fakeRoot = [DERoot rootWithIdentifier:0 patchGraph:nil layerHierarchy:nil];
  if ([DEPatchUpgradeBindingsToDimensionOperation operationValidForPatch:info.patchToUpgrade
                                                         parentContainer:fakeRoot]) {
    // Perform the actual upgrade
    DEPatchUpgradeResult *result =
      [DEPatchUpgradeBindingsToDimensionOperation performUpgradeOnPatch:info.patchToUpgrade
                                                          identifierMap:^(__unused DEIdentifier d) {
                                                            return DEIdentifierInvalid;
                                                          } // This block isn't used but it's a required parameter
                                                          originalPatch:info.patchToUpgrade
                                                              container:fakeRoot
                                         currentContainerInsertionModel:[DEInsertionModel modelWithPatch:fakeRoot]
                                                   baseStaticPortValues:[DIdentifierDictionary new]
                                                           patchLibrary:testLibrary
                                                         upgradedStyles:{}];

    // Set our outputs
    info.upgradeResult = result;
  }

  // Call our result block and let the results be verified!
  info.testFn(info);
}

- (DEPortModel *)_portWithType:(DETypeInfo *)type name:(NSString *)name tag:(DEIdentifier)tag
{
  return [[DEPortModel alloc] initWithName:name
                                identifier:DEIdentifierCreate()
                                       tag:tag
                                  typeInfo:type
                              defaultValue:[DEValue defaultValueWithType:type.type hint:type.subtype]
                                editorData:[DEPortEditorData defaultEditorData]
                              loopBehavior:DEPortLoopBehavior::Default
                             virtualPortID:DEIdentifierInvalid];
}

- (DEPatchInstance *)_layerBindingWithType:(DETypeInfo *)type
{
  return [[DEPatchInstance alloc]
     initWithIdentifier:DEIdentifierCreate()
                builtin:(DEIdentifier)Builtin::SPLITTER
              prototype:DEPatchPrototypeLayerBinding
     componentReference:[DComponentReference emptyBecauseNotAComponent]
                   type:DEPatchTypeNormal
                   name:@"Binding"
                 inputs:@[ [self _portWithType:type name:@"Input" tag:DESplitterPortTagInput] ]
                outputs:@[ [self _portWithType:type name:@"Output" tag:DESplitterPortTagResult] ]
             patchGraph:[DEPatchGraph empty]
         layerHierarchy:nil
             editorData:nil
    replaceableBuiltins:@[]
       isPatchEphemeral:NO];
}

- (DEPatchInstance *)_combinerWithType:(DETypeInfo *)type
{
  // Combiners are harder to mock so pull it out of a test library
  DEBuiltin *combinerMain = [[DEBuiltinLibrary sharedLibrary] builtinForPrototype:DEPatchPrototypeCombinerTemplate
                                                                         withType:type.type
                                                                          subtype:type.subtype];
  DEPatchInstance *combiner = [combinerMain newInstanceWithIdentifier:DEIdentifierCreate()];

  // Change to match the type (even if combiners no longer support this type)
  return [[combiner modelByChangingPrototype:DEPatchPrototypeCombiner]
    modelWithInputs:[combiner.inputs map:^id(DEPortModel *obj) {
      if (obj.tag == DECombinerPortTagValue || obj.tag == DECombinerPortTagStartValue) {
        return [obj modelWithTypeInfo:type];
      }
      return obj;
    }]];
}

#pragma mark - Tests

- (void)testLayerBindingWithNonSizeTypeDoesntGetUpgradedByThisOperation
{
  DETypeInfo *positionType = [DETypeInfo typeInfoWithType:DEValueType::FLOAT
                                                  subtype:{.floatSubtype = DEValueSubtypeFloat::Position}];

  [self _testUpgradeWithInfo:(DEUpgradeBindingsToDimensionTestsTestInfo) {
                               .patchToUpgrade = [self _layerBindingWithType:positionType],

                               .testFn = [&](DEUpgradeBindingsToDimensionTestsTestInfo info) {
                                 // Ensure the input types of the upgrade result are Dimension
                                 XCTAssertNil(info.upgradeResult.upgradedPatch, @"Expected this patch to skip upgrade");
                               }}];
}

- (void)testLayerBindingWithSizeTypeGetsUpgradedToDimensionType
{
  DETypeInfo *sizeType = [DETypeInfo typeInfoWithType:DEValueType::FLOAT
                                              subtype:{.floatSubtype = DEValueSubtypeFloat::Size}];

  [self
    _testUpgradeWithInfo:(DEUpgradeBindingsToDimensionTestsTestInfo) {
                           .patchToUpgrade = [self _layerBindingWithType:sizeType],

                           .testFn = [&](DEUpgradeBindingsToDimensionTestsTestInfo info) {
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

- (void)testCombinerBindingWithNonSizeTypeDoesntGetUpgradedByThisOperation
{
  DETypeInfo *positionType = [DETypeInfo typeInfoWithType:DEValueType::FLOAT
                                                  subtype:{.floatSubtype = DEValueSubtypeFloat::Position}];

  [self _testUpgradeWithInfo:(DEUpgradeBindingsToDimensionTestsTestInfo) {
                               .patchToUpgrade = [self _combinerWithType:positionType],

                               .testFn = [&](DEUpgradeBindingsToDimensionTestsTestInfo info) {
                                 // Ensure the input types of the upgrade result are Dimension
                                 XCTAssertNil(info.upgradeResult.upgradedPatch, @"Expected this patch to skip upgrade");
                               }}];
}

@end
