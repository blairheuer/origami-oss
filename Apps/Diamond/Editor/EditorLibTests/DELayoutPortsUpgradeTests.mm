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
#import <EditorLib/DEPatchUpgradeLayoutPropertiesOperation.h>
#import <EditorLib/DEPatchUpgradeResult.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorTestInfra/DEPatchLibrary+TestUtils.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEDeprecatedPorts.h>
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

// These match the defines internally in the layout upgrade operation
typedef NS_ENUM(NSUInteger, DELegacyDirection) {
  DELegacyDirectionColumn,
  DELegacyDirectionColumnReverse,
  DELegacyDirectionRow,
  DELegacyDirectionRowReverse,
};

struct DELayoutPortsUpgradeTestsTestInfo {
  // These mimic the old ports
  BOOL wrap = false;
  BOOL absolute = false;
  DELegacyDirection direction = DELegacyDirectionRow;
  FlexJustifyContent justify = FlexJustifyContent::CENTER;
  FlexAlignItems align = FlexAlignItems::CENTER;

  // These will be automatically set after the upgrade so the testFn can validate them
  FlexDirection outDirection = FlexDirection::COLUMN;
  DEFloatVec2 outAlignment = {0, 0};
  SpacingVec2 outSpacing = SpacingVec2Make(0, 0);
  PositionType outPositionType = PositionType::ABSOLUTE;

  // Block to be called to test the results
  std::function<void(const DELayoutPortsUpgradeTestsTestInfo &)> testFn = nullptr;
};

@interface DELayoutPortsUpgradeTests : XCTestCase
@end

@implementation DELayoutPortsUpgradeTests

#pragma mark - Test Infra

// We make a copy of this so we can use nicer syntax in the tests below.
- (void)_testUpgradeWithInfo:(DELayoutPortsUpgradeTestsTestInfo)info
{
  // Prepare a fake patch and inject into our operation
  DEPatchLibrary *testLibrary = [DEPatchLibrary readOnlyTestPatchLibrary];
  __block DEPatchInstance *group = [testLibrary defaultNewInstanceForPrototype:DEPatchPrototypeLayerGroup].instance;
  XCTAssertNotNil(group, @"Expected to get a valid group layer from the patch library");

  DEPortModel * (^injectPort)(NSString *, DETypeInfo *, NSUInteger) =
    ^(NSString *name, DETypeInfo *typeInfo, NSUInteger tag) {
      DEPortModel *port = [[DEPortModel alloc] initWithName:name
                                                 identifier:DEIdentifierCreate()
                                                        tag:tag
                                                   typeInfo:typeInfo
                                               defaultValue:[DEValue defaultValueWithType:typeInfo.type
                                                                                     hint:typeInfo.subtype]
                                                 editorData:[DEPortEditorData defaultEditorData]
                                               loopBehavior:DEPortLoopBehavior::Default
                                              virtualPortID:DEIdentifierInvalid];
      group = [group modelWithInputs:[group.inputs arrayByAddingObject:port]];
      return port;
    };

  // We need to inject some old ports to simulate what this prototype was like before upgrade.
  // This includes:
  // Wrap, Justify and Grow
  DEPortModel *wrap =
    injectPort(@"Wrap", [DETypeInfo typeInfoWithType:DEValueType::BOOLEAN], DEDeprecatedLayoutPortTagWrap);
  DEPortModel *justify =
    injectPort(@"Justify", [DETypeInfo typeInfoWithType:DEValueType::INTEGER], DEDeprecatedLayoutPortTagJustifyItems);
  DEPortModel *absolute = injectPort(
    @"Absolute", [DETypeInfo typeInfoWithType:DEValueType::BOOLEAN], DEDeprecatedLayoutPortTagAbsolutePosition);

  DIdentifierMutableDictionary<DEValue *> *originalValues = [DIdentifierMutableDictionary new];
  originalValues[wrap.identifier] = [DEValue valueWithBool:info.wrap];
  originalValues[justify.identifier] = [DEValue valueWithInteger:(DEInteger)info.justify];
  originalValues[absolute.identifier] = [DEValue valueWithBool:info.absolute];

  // Find and set direction and align items as well
  DEPortModel *alignItems = [group findInputPortWithTag:DELayerPortTag::FlexAlignItems];
  originalValues[alignItems.identifier] =
    [DEValue valueWithInteger:(DEInteger)info.align]; // Old type was an int, but we should get a vec2 back
  DEPortModel *direction = [group findInputPortWithTag:DELayerPortTag::FlexDirection];
  originalValues[direction.identifier] =
    [DEValue valueWithInteger:(DEInteger)info.direction]; // Old type was an int, but we should get a vec2 back

  // Perform the actual upgrade
  DEPatchUpgradeResult *result =
    [DEPatchUpgradeLayoutPropertiesOperation performUpgradeOnPatch:group
                                                     identifierMap:^(__unused DEIdentifier d) {
                                                       return DEIdentifierInvalid;
                                                     } // This block isn't used but it's a required parameter
                                                     originalPatch:group
                                                         container:nil
                                    currentContainerInsertionModel:[DEInsertionModel modelWithPatch:group]
                                              baseStaticPortValues:originalValues.immutableCopy
                                                      patchLibrary:testLibrary
                                                    upgradedStyles:@{}];

  DEInsertionModel *upgraded = result.currentContainerInsertionModelWithUpgrades;

  // Set our output values
  DEValue * (^read)(NSUInteger) = ^(NSUInteger tag) {
    DEPortModel *model = [upgraded.patch findInputPortWithTag:tag];
    return upgraded.values[@(model.identifier)] ?: model.defaultValue;
  };

  info.outDirection = (FlexDirection)read(DELayerPortTag::FlexDirection).integerValue;
  info.outAlignment = read(DELayerPortTag::FlexAlignItems).floatVec2Value;
  info.outSpacing = read(DELayerPortTag::FlexSpacing).spacingVec2Value;
  info.outPositionType = (PositionType)read(DELayerPortTag::PositionType).integerValue;

  // Call our result block and let the results be verified!
  info.testFn(info);
}

#pragma mark - Tests

#if LAYOUT_ENABLED

- (void)testWrapGetsUpgradedToBeGridDirection
{
  [self
    _testUpgradeWithInfo:(DELayoutPortsUpgradeTestsTestInfo) {.wrap = true,

                                                              .testFn = [&](DELayoutPortsUpgradeTestsTestInfo info) {
                                                                XCTAssertEqual(info.outDirection, FlexDirection::GRID);
                                                              }}];
}

- (void)testJustifySpaceBetweenGetsUpgradedBasedOnAxis
{
  // Justify::SPACE_BETWEEN and SPACE_AROUND gets set properly on the spacing type

  // Horizontal
  [self _testUpgradeWithInfo:(DELayoutPortsUpgradeTestsTestInfo) {
                               .direction = DELegacyDirectionColumn,
                               .justify = FlexJustifyContent::SPACE_BETWEEN,

                               .testFn = [&](DELayoutPortsUpgradeTestsTestInfo info) {
                                 XCTAssertTrue(info.outSpacing.y.type == SpacingType::BETWEEN);
                                 XCTAssertTrue(info.outSpacing.x.type == SpacingType::FIXED);
                               }}];

  [self _testUpgradeWithInfo:(DELayoutPortsUpgradeTestsTestInfo) {
                               .direction = DELegacyDirectionColumn,
                               .justify = FlexJustifyContent::SPACE_AROUND,

                               .testFn = [&](DELayoutPortsUpgradeTestsTestInfo info) {
                                 XCTAssertTrue(info.outSpacing.y.type == SpacingType::AROUND);
                                 XCTAssertTrue(info.outSpacing.x.type == SpacingType::FIXED);
                               }}];

  // Vertical
  [self _testUpgradeWithInfo:(DELayoutPortsUpgradeTestsTestInfo) {
                               .direction = DELegacyDirectionRow,
                               .justify = FlexJustifyContent::SPACE_BETWEEN,

                               .testFn = [&](DELayoutPortsUpgradeTestsTestInfo info) {
                                 XCTAssertTrue(info.outSpacing.x.type == SpacingType::BETWEEN);
                                 XCTAssertTrue(info.outSpacing.y.type == SpacingType::FIXED);
                               }}];

  [self _testUpgradeWithInfo:(DELayoutPortsUpgradeTestsTestInfo) {
                               .direction = DELegacyDirectionRow,
                               .justify = FlexJustifyContent::SPACE_AROUND,

                               .testFn = [&](DELayoutPortsUpgradeTestsTestInfo info) {
                                 XCTAssertTrue(info.outSpacing.x.type == SpacingType::AROUND);
                                 XCTAssertTrue(info.outSpacing.y.type == SpacingType::FIXED);
                               }}];
}

- (void)testUpgradingAlignAndJustifyToVectorPositionInHorizontalAxis
{
  // We now show align/justify as an anchor type port - so ensure we upgrade
  [self
    _testUpgradeWithInfo:(DELayoutPortsUpgradeTestsTestInfo) {.direction = DELegacyDirectionColumn,
                                                              .justify = FlexJustifyContent::FLEX_START,
                                                              .align = FlexAlignItems::START,

                                                              .testFn = [&](DELayoutPortsUpgradeTestsTestInfo info) {
                                                                XCTAssertEqual(info.outAlignment.x, 0);
                                                                XCTAssertEqual(info.outAlignment.y, 0);
                                                              }}];

  [self
    _testUpgradeWithInfo:(DELayoutPortsUpgradeTestsTestInfo) {.direction = DELegacyDirectionColumn,
                                                              .justify = FlexJustifyContent::CENTER,
                                                              .align = FlexAlignItems::START,

                                                              .testFn = [&](DELayoutPortsUpgradeTestsTestInfo info) {
                                                                XCTAssertEqual(info.outAlignment.x, 0);
                                                                XCTAssertEqual(info.outAlignment.y, 0.5);
                                                              }}];

  [self
    _testUpgradeWithInfo:(DELayoutPortsUpgradeTestsTestInfo) {.direction = DELegacyDirectionColumn,
                                                              .justify = FlexJustifyContent::FLEX_END,
                                                              .align = FlexAlignItems::START,

                                                              .testFn = [&](DELayoutPortsUpgradeTestsTestInfo info) {
                                                                XCTAssertEqual(info.outAlignment.x, 0);
                                                                XCTAssertEqual(info.outAlignment.y, 1);
                                                              }}];

  [self
    _testUpgradeWithInfo:(DELayoutPortsUpgradeTestsTestInfo) {.direction = DELegacyDirectionColumn,
                                                              .justify = FlexJustifyContent::FLEX_START,
                                                              .align = FlexAlignItems::CENTER,

                                                              .testFn = [&](DELayoutPortsUpgradeTestsTestInfo info) {
                                                                XCTAssertEqual(info.outAlignment.x, 0.5);
                                                                XCTAssertEqual(info.outAlignment.y, 0);
                                                              }}];

  [self
    _testUpgradeWithInfo:(DELayoutPortsUpgradeTestsTestInfo) {.direction = DELegacyDirectionColumn,
                                                              .justify = FlexJustifyContent::FLEX_START,
                                                              .align = FlexAlignItems::END,

                                                              .testFn = [&](DELayoutPortsUpgradeTestsTestInfo info) {
                                                                XCTAssertEqual(info.outAlignment.x, 1);
                                                                XCTAssertEqual(info.outAlignment.y, 0);
                                                              }}];
}

- (void)testUpgradingAlignAndJustifyToVectorPositionInVerticalAxis
{
  // We now show align/justify as an anchor type port - so ensure we upgrade
  [self
    _testUpgradeWithInfo:(DELayoutPortsUpgradeTestsTestInfo) {.direction = DELegacyDirectionRow,
                                                              .justify = FlexJustifyContent::FLEX_START,
                                                              .align = FlexAlignItems::START,

                                                              .testFn = [&](DELayoutPortsUpgradeTestsTestInfo info) {
                                                                XCTAssertEqual(info.outAlignment.x, 0);
                                                                XCTAssertEqual(info.outAlignment.y, 0);
                                                              }}];

  [self
    _testUpgradeWithInfo:(DELayoutPortsUpgradeTestsTestInfo) {.direction = DELegacyDirectionRow,
                                                              .justify = FlexJustifyContent::CENTER,
                                                              .align = FlexAlignItems::START,

                                                              .testFn = [&](DELayoutPortsUpgradeTestsTestInfo info) {
                                                                XCTAssertEqual(info.outAlignment.x, 0.5);
                                                                XCTAssertEqual(info.outAlignment.y, 0);
                                                              }}];

  [self
    _testUpgradeWithInfo:(DELayoutPortsUpgradeTestsTestInfo) {.direction = DELegacyDirectionRow,
                                                              .justify = FlexJustifyContent::FLEX_END,
                                                              .align = FlexAlignItems::START,

                                                              .testFn = [&](DELayoutPortsUpgradeTestsTestInfo info) {
                                                                XCTAssertEqual(info.outAlignment.x, 1);
                                                                XCTAssertEqual(info.outAlignment.y, 0);
                                                              }}];

  [self
    _testUpgradeWithInfo:(DELayoutPortsUpgradeTestsTestInfo) {.direction = DELegacyDirectionRow,
                                                              .justify = FlexJustifyContent::FLEX_START,
                                                              .align = FlexAlignItems::CENTER,

                                                              .testFn = [&](DELayoutPortsUpgradeTestsTestInfo info) {
                                                                XCTAssertEqual(info.outAlignment.x, 0);
                                                                XCTAssertEqual(info.outAlignment.y, 0.5);
                                                              }}];

  [self
    _testUpgradeWithInfo:(DELayoutPortsUpgradeTestsTestInfo) {.direction = DELegacyDirectionRow,
                                                              .justify = FlexJustifyContent::FLEX_START,
                                                              .align = FlexAlignItems::END,

                                                              .testFn = [&](DELayoutPortsUpgradeTestsTestInfo info) {
                                                                XCTAssertEqual(info.outAlignment.x, 0);
                                                                XCTAssertEqual(info.outAlignment.y, 1);
                                                              }}];
}

- (void)testUpgradingAbsolutePosition
{
  [self _testUpgradeWithInfo:(DELayoutPortsUpgradeTestsTestInfo) {
                               .absolute = true,

                               .testFn = [&](DELayoutPortsUpgradeTestsTestInfo info) {
                                 XCTAssertEqual(info.outPositionType, PositionType::ABSOLUTE);
                               }}];

  [self _testUpgradeWithInfo:(DELayoutPortsUpgradeTestsTestInfo) {
                               .absolute = false,

                               .testFn = [&](DELayoutPortsUpgradeTestsTestInfo info) {
                                 XCTAssertEqual(info.outPositionType, PositionType::RELATIVE);
                               }}];
}

#endif

@end
