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

#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchUpgradeResult.h>
#import <EditorLib/DEPatchUpgradeTextPropertiesOperation.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorTestInfra/DEInsertionModel+TestUtils.h>
#import <EditorTestInfra/DEPatchLibrary+TestUtils.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEIdentifier.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/render_layer.h>

struct DETextUpgradeTestsTestInfo {
  DEFloatVec2 originalAnchor = {0.0, 0.0};

  diamond::engine::TextAlignment expectedAlignment = diamond::engine::TextAlignment::LEFT;
  diamond::engine::VerticalAlignment expectedVerticalAlignment = diamond::engine::VerticalAlignment::TOP;
};

@interface DETextUpgradeTests : XCTestCase
@end

@implementation DETextUpgradeTests

#pragma mark - Test Helpers

- (DEPatchInstance *)_textLayerByStrippingPorts:(DEPatchInstance *)newTextLayer portTags:(NSArray<NSNumber *> *)portTags
{
  // make sure the ports exists
  NSMutableSet<DEPortModel *> *ports = [NSMutableSet set];
  for (NSNumber *portTag in portTags) {
    DEPortModel *portToStrip = [newTextLayer findInputPortWithTag:portTag.deIdentifierValue];
    if (portToStrip) {
      [ports addObject:portToStrip];
    }
  }

  // Create an original patch to trick the operation into needing upgrade
  DEPatchInstance *original = [newTextLayer modelWithInputs:[newTextLayer.inputs filter:^BOOL(DEPortModel *obj) {
                                              if ([ports containsObject:obj]) {
                                                return NO;
                                              }
                                              return YES;
                                            }]];

  return original;
}

- (void)_testUpgradeWithInfo:(const DETextUpgradeTestsTestInfo &)info
{
  // Prepare a fake patch and inject into our operation
  DEPatchLibrary *testLibrary = [DEPatchLibrary readOnlyTestPatchLibrary];
  DEPatchInstance *newTextLayer = [testLibrary defaultNewInstanceForPrototype:DEPatchPrototypeTextLayer].instance;
  XCTAssertNotNil(newTextLayer, @"Expected to get a valid text layer from the patch library");

  DEPortModel *alignmentPort = [newTextLayer findInputPortWithTag:DELayerPortTag::TextAlignment];
  DEPortModel *verticalAlignmentPort = [newTextLayer findInputPortWithTag:DELayerPortTag::VerticalAlignment];
  DEPortModel *anchorPort = [newTextLayer findInputPortWithTag:DELayerPortTag::Anchor];
  XCTAssertNotNil(anchorPort, @"Expected to find a valid anchor port");

  // Set anchor to be bottom right
  DIdentifierDictionary<DEValue *> *originalValues =
    [DIdentifierDictionary newWithSingleValue:[DEValue valueWithFloatVec2:info.originalAnchor]
                                forIdentifier:anchorPort.identifier];

  // Create an original patch to trick the operation into needing upgrade
  DEPatchInstance *original =
    [self _textLayerByStrippingPorts:newTextLayer
                            portTags:@[ @(DELayerPortTag::TextAlignment), @(DELayerPortTag::VerticalAlignment) ]];

  DEPatchUpgradeResult *result =
    [DEPatchUpgradeTextPropertiesOperation performUpgradeOnPatch:newTextLayer
                                                   identifierMap:^(__unused DEIdentifier d) {
                                                     return DEIdentifierInvalid;
                                                   } // This block isn't used but it's a required parameter
                                                   originalPatch:original
                                                       container:nil
                                  currentContainerInsertionModel:[DEInsertionModel modelWithPatch:newTextLayer]
                                            baseStaticPortValues:originalValues
                                                    patchLibrary:testLibrary
                                                  upgradedStyles:@{}];

  DEInsertionModel *upgraded = result.currentContainerInsertionModelWithUpgrades;

  // Read the values
  DEValue *textAlignmentValue = upgraded.values[@(alignmentPort.identifier)];
  XCTAssertNotNil(textAlignmentValue, @"Expected to get a text alignment value after upgrade");
  DEValue *verticalAlignmentValue = upgraded.values[@(verticalAlignmentPort.identifier)];
  XCTAssertNotNil(textAlignmentValue, @"Expected to get a vertical alignment value after upgrade");

  // Get the friendly names of the new values so we can log if the expected values don't match
  NSString *alignmentName =
    [NSString stringWithUTF8String:diamond::engine::EnumNameTextAlignment(
                                     (diamond::engine::TextAlignment)textAlignmentValue.integerValue)];
  NSString *verticalAlignmentName =
    [NSString stringWithUTF8String:diamond::engine::EnumNameVerticalAlignment(
                                     (diamond::engine::VerticalAlignment)verticalAlignmentValue.integerValue)];

  // Make sure the values are correct!
  XCTAssertEqual((diamond::engine::TextAlignment)textAlignmentValue.integerValue,
                 info.expectedAlignment,
                 @"text alignment value should be diamond::engine::TextAlignment::%@",
                 alignmentName);
  XCTAssertEqual((diamond::engine::VerticalAlignment)verticalAlignmentValue.integerValue,
                 info.expectedVerticalAlignment,
                 @"vertical alignment should be diamond::engine::VerticalAlignment::%@",
                 verticalAlignmentName);
}

#pragma mark - Tests

- (void)testUpgradingAlignmentFromHorizontalAnchor
{
  // Test with top left anchor
  [self _testUpgradeWithInfo:(DETextUpgradeTestsTestInfo) {.originalAnchor = (DEFloatVec2) {0, 0},
                                                           .expectedAlignment = diamond::engine::TextAlignment::LEFT,
                                                           .expectedVerticalAlignment =
                                                             diamond::engine::VerticalAlignment::TOP}];

  // Test with top center anchor
  [self _testUpgradeWithInfo:(DETextUpgradeTestsTestInfo) {.originalAnchor = (DEFloatVec2) {0.5, 0},
                                                           .expectedAlignment = diamond::engine::TextAlignment::CENTER,
                                                           .expectedVerticalAlignment =
                                                             diamond::engine::VerticalAlignment::TOP}];

  // Test with top right anchor
  [self _testUpgradeWithInfo:(DETextUpgradeTestsTestInfo) {.originalAnchor = (DEFloatVec2) {1, 0},
                                                           .expectedAlignment = diamond::engine::TextAlignment::RIGHT,
                                                           .expectedVerticalAlignment =
                                                             diamond::engine::VerticalAlignment::TOP}];
}

- (void)testUpgradingVerticalAlignmentFromVerticalAnchor
{
  // Test with top left anchor
  [self _testUpgradeWithInfo:(DETextUpgradeTestsTestInfo) {.originalAnchor = (DEFloatVec2) {0, 0},
                                                           .expectedAlignment = diamond::engine::TextAlignment::LEFT,
                                                           .expectedVerticalAlignment =
                                                             diamond::engine::VerticalAlignment::TOP}];

  // Test with middle left anchor
  [self _testUpgradeWithInfo:(DETextUpgradeTestsTestInfo) {.originalAnchor = (DEFloatVec2) {0, 0.5},
                                                           .expectedAlignment = diamond::engine::TextAlignment::LEFT,
                                                           .expectedVerticalAlignment =
                                                             diamond::engine::VerticalAlignment::MIDDLE}];

  // Test with bottom left anchor
  [self _testUpgradeWithInfo:(DETextUpgradeTestsTestInfo) {.originalAnchor = (DEFloatVec2) {0, 1},
                                                           .expectedAlignment = diamond::engine::TextAlignment::LEFT,
                                                           .expectedVerticalAlignment =
                                                             diamond::engine::VerticalAlignment::BOTTOM}];
}

- (void)testShouldUpgradeText
{
  // Prepare a fake patch and inject into our operation
  DEPatchLibrary *testLibrary = [DEPatchLibrary readOnlyTestPatchLibrary];
  DEPatchInstance *newTextLayer = [testLibrary defaultNewInstanceForPrototype:DEPatchPrototypeTextLayer].instance;
  DEPatchInstance *rectLayer = [testLibrary defaultNewInstanceForPrototype:DEPatchPrototypeRectangleLayer].instance;

  XCTAssertNotNil(newTextLayer, @"Expected to get a valid text layer from the patch library");
  XCTAssertNotNil(rectLayer, @"Expected to get a valid rect layer from the patch library");

  DEPatchInstance *noAlignmentText =
    [self _textLayerByStrippingPorts:newTextLayer
                            portTags:@[ @(DELayerPortTag::TextAlignment), @(DELayerPortTag::VerticalAlignment) ]];
  DEPatchInstance *noTextAttributes =
    [self _textLayerByStrippingPorts:newTextLayer
                            portTags:@[ @(DELayerPortTag::TextAttributes), @(DELayerPortTag::AttributesOverride) ]];

  // Parent container below doesn't really affect the function, but we can't sent nil, so passing a fake root
  DERoot *fakeRoot = [DERoot rootWithIdentifier:0 patchGraph:nil layerHierarchy:nil];

  XCTAssertTrue([DEPatchUpgradeTextPropertiesOperation operationValidForPatch:noAlignmentText parentContainer:fakeRoot],
                @"Text Layers that do not have Text alignment should trigger update");
  XCTAssertTrue([DEPatchUpgradeTextPropertiesOperation operationValidForPatch:noTextAttributes
                                                              parentContainer:fakeRoot],
                @"Text Layers that do not have Text Attributes should trigger update");
  XCTAssertFalse([DEPatchUpgradeTextPropertiesOperation operationValidForPatch:newTextLayer parentContainer:fakeRoot],
                 @"Text Layers that have Text Attributes and Alignment should not trigger update");
  XCTAssertFalse([DEPatchUpgradeTextPropertiesOperation operationValidForPatch:rectLayer parentContainer:fakeRoot],
                 @"Only text layers should trigger text upgrade");
}

@end
