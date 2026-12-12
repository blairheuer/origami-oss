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

#import <CanvasLib/DECanvasDefaultToolbarItems.h>
#import <CanvasLib/DECanvasDrawingToolbarItem.h>
#import <CanvasLib/DECanvasLayerModel.h>
#import <CanvasLib/DECanvasToolbarItem.h>
#import <Common/DRCursor.h>
#import <EditorUtils/DECanvasProperty.h>
#import <Model/DECommonPatches.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <Utils/DESafeAccess.h>

#pragma mark - Test Class

@interface DECanvasDefaultToolbarItemsTests : XCTestCase
@end

@implementation DECanvasDefaultToolbarItemsTests {
  DECanvasDrawingToolbarItem *_group;
  DECanvasDrawingToolbarItem *_rectangle;
  DECanvasDrawingToolbarItem *_ellipse;
  DECanvasDrawingToolbarItem *_text;
  DECanvasDrawingToolbarItem *_hitArea;
}

- (void)setUp
{
  [super setUp];
  _group = DESafeCastToClass(groupToolbarItem(), DECanvasDrawingToolbarItem);
  _rectangle = DESafeCastToClass(rectangleToolbarItem(), DECanvasDrawingToolbarItem);
  _ellipse = DESafeCastToClass(ellipseToolbarItem(), DECanvasDrawingToolbarItem);
  _text = DESafeCastToClass(textToolbarItem(), DECanvasDrawingToolbarItem);
  _hitArea = DESafeCastToClass(hitAreaToolbarItem(), DECanvasDrawingToolbarItem);
}

#pragma mark - Layer Prototype Wiring

- (void)testAllToolbarItems_UseCorrectLayerPrototypes
{
  // Each factory function must wire the correct engine prototype string.
  // A mismatch here would cause the wrong layer type to be inserted on the canvas.
  XCTAssertEqualObjects(_group.layerPrototype, DEPatchPrototypeLayerGroup, @"Group prototype mismatch");
  XCTAssertEqualObjects(_rectangle.layerPrototype, DEPatchPrototypeRectangleLayer, @"Rectangle prototype mismatch");
  XCTAssertEqualObjects(_ellipse.layerPrototype, DEPatchPrototypeEllipse, @"Ellipse prototype mismatch");
  XCTAssertEqualObjects(_text.layerPrototype, DEPatchPrototypeTextLayer, @"Text prototype mismatch");
  XCTAssertEqualObjects(_hitArea.layerPrototype, DEPatchPrototypeHitArea, @"Hit area prototype mismatch");
}

#pragma mark - Behavioral Distinctions Across Tools

- (void)testAutoSize_OnlyTextAndHitAreaSupportAutoSize
{
  // Shape tools should NOT auto-size because they have explicit dimensions drawn by the user.
  // Text and hit area tools SHOULD auto-size because their content determines their size.
  XCTAssertFalse(_group.supportsAutoSize, @"Group should not auto size");
  XCTAssertFalse(_rectangle.supportsAutoSize, @"Rectangle should not auto size");
  XCTAssertFalse(_ellipse.supportsAutoSize, @"Ellipse should not auto size");
  XCTAssertTrue(_text.supportsAutoSize, @"Text should auto size to fit content");
  XCTAssertTrue(_hitArea.supportsAutoSize, @"Hit area should auto size");
}

- (void)testCursor_TextUsesIBeam_DrawingToolsUseCrosshair
{
  // Text tool uses IBeam cursor to indicate text editing mode.
  // All other drawing tools use crosshair cursor for shape drawing.
  DRCursor *crosshair = [DRCursor crosshairCursor];
  XCTAssertEqualObjects(_group.cursor, crosshair, @"Group should use crosshair cursor");
  XCTAssertEqualObjects(_rectangle.cursor, crosshair, @"Rectangle should use crosshair cursor");
  XCTAssertEqualObjects(_ellipse.cursor, crosshair, @"Ellipse should use crosshair cursor");
  XCTAssertEqualObjects(_hitArea.cursor, crosshair, @"Hit area should use crosshair cursor");
  XCTAssertEqualObjects(_text.cursor, [DRCursor IBeamCursor], @"Text should use IBeam cursor");
}

- (void)testGroupInitialValuesBlock_SetsWhiteBackgroundColor
{
  // The group toolbar item's initialValuesBlock sets a white default background color.
  // This is the only factory function with actual logic beyond parameter passing.
  XCTAssertNotNil(_group.initialValuesBlock, @"Group should have initial values block");

  // Create mocks for the DECanvasLayerModel dependency chain
  id mockPortModel = OCMClassMock([DEPortModel class]);
  DEIdentifier testIdentifier = 42;
  OCMStub([(DEPortModel *)mockPortModel identifier]).andDo(^(NSInvocation *invocation) {
    DEIdentifier value = testIdentifier;
    [invocation setReturnValue:&value];
  });

  id mockProperty = OCMClassMock([DECanvasProperty class]);
  OCMStub([mockProperty layerPort]).andReturn(mockPortModel);

  id mockLayerModel = OCMClassMock([DECanvasLayerModel class]);
  OCMStub([mockLayerModel backgroundColorProperty]).andReturn(mockProperty);

  // Invoke the block
  NSDictionary<NSNumber *, DEValue *> *result = _group.initialValuesBlock(mockLayerModel);

  // Verify the block returns a dictionary with the background color port identifier
  XCTAssertNotNil(result, @"Initial values block should return a dictionary");
  XCTAssertEqual(result.count, 1u, @"Should contain exactly one initial value entry");

  // Verify the actual color value is white (SRGB {1, 1, 1, 1})
  DEValue *colorValue = result[@(testIdentifier)];
  DEValue *expectedWhite = [DEValue valueWithColorSRGBComponents:{1, 1, 1, 1}];
  XCTAssertTrue([colorValue isEqualToDEValue:expectedWhite], @"Group initial color should be white (SRGB 1,1,1,1)");

  [mockPortModel stopMocking];
  [mockProperty stopMocking];
  [mockLayerModel stopMocking];
}

- (void)testNonGroupTools_HaveNoInitialValuesBlock
{
  // Only the group tool sets initial values (white background).
  // All other tools rely on engine defaults for their initial appearance.
  XCTAssertNil(_rectangle.initialValuesBlock, @"Rectangle should not override initial values");
  XCTAssertNil(_ellipse.initialValuesBlock, @"Ellipse should not override initial values");
  XCTAssertNil(_text.initialValuesBlock, @"Text should not override initial values");
  XCTAssertNil(_hitArea.initialValuesBlock, @"Hit area should not override initial values");
}

@end
