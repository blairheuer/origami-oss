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

#import <EditorLib/DETextField.h>

#pragma mark - DETextFieldCell Tests

@interface DETextFieldCellTests : XCTestCase
@end

@implementation DETextFieldCellTests

- (void)testGetRectEdgeInsets_WhenControlViewIsDETextField_ReturnsOverrideInsets
{
  DETextField *textField = [[DETextField alloc] initWithFrame:CGRectMake(0, 0, 200, 30)];
  NSEdgeInsets customInsets = {.left = 5, .right = 10, .top = 3, .bottom = 7};
  textField.overrideEdgeInsets = customInsets;

  DETextFieldCell *cell = [textField cell];
  NSEdgeInsets result = [cell getRectEdgeInsets];

  XCTAssertEqual(result.left, 5, @"Left inset should match override");
  XCTAssertEqual(result.right, 10, @"Right inset should match override");
  XCTAssertEqual(result.top, 3, @"Top inset should match override");
  XCTAssertEqual(result.bottom, 7, @"Bottom inset should match override");
}

- (void)testGetRectEdgeInsets_WhenControlViewIsNotDETextField_ReturnsDefaultInsets
{
  DETextFieldCell *cell = [[DETextFieldCell alloc] initTextCell:@"test"];
  // Cell has no controlView set, so DESafeCastToClass returns nil
  NSEdgeInsets result = [cell getRectEdgeInsets];

  XCTAssertEqual(result.left, DETextFieldInsets.left, @"Should return default left inset");
  XCTAssertEqual(result.right, DETextFieldInsets.right, @"Should return default right inset");
  XCTAssertEqual(result.top, DETextFieldInsets.top, @"Should return default top inset");
  XCTAssertEqual(result.bottom, DETextFieldInsets.bottom, @"Should return default bottom inset");
}

- (void)testIsEditing_WhenNoControlView_ReturnsFalse
{
  DETextFieldCell *cell = [[DETextFieldCell alloc] initTextCell:@"test"];
  XCTAssertFalse([cell isEditing], @"Should return NO when there is no control view");
}

@end

#pragma mark - DETextField Tests

@interface DETextField (TestExposure)
- (NSColor *)currentForegroundColor;
- (NSColor *)currentBackgroundColor;
@end

@interface DETextFieldTests : XCTestCase
@end

@implementation DETextFieldTests {
  DETextField *_textField;
  NSEvent *_dummyEvent;
}

- (void)setUp
{
  [super setUp];
  _textField = [[DETextField alloc] initWithFrame:CGRectMake(0, 0, 200, 30)];
  _dummyEvent = [NSEvent otherEventWithType:NSEventTypeApplicationDefined
                                   location:NSZeroPoint
                              modifierFlags:0
                                  timestamp:0
                               windowNumber:0
                                    context:nil
                                    subtype:0
                                      data1:0
                                      data2:0];
}

#pragma mark - Initialization

- (void)testInitWithFrame_ConfiguresTextFieldForEditing
{
  // Layer and clipping configuration
  XCTAssertFalse(_textField.clipsToBounds, @"clipsToBounds should be NO");
  XCTAssertTrue(_textField.wantsLayer, @"wantsLayer should be YES");
  XCTAssertFalse(_textField.layer.masksToBounds, @"masksToBounds should be NO");
  XCTAssertFalse(_textField.drawsBackground, @"drawsBackground should be NO");
  XCTAssertNotNil(_textField.editingForegroundColor, @"editingForegroundColor should default to black");

  // Default edge insets
  NSEdgeInsets insets = _textField.overrideEdgeInsets;
  XCTAssertEqual(insets.left, DETextFieldInsets.left, @"Default left inset should match DETextFieldInsets");
  XCTAssertEqual(insets.right, DETextFieldInsets.right, @"Default right inset should match DETextFieldInsets");
  XCTAssertEqual(insets.top, DETextFieldInsets.top, @"Default top inset should match DETextFieldInsets");
  XCTAssertEqual(insets.bottom, DETextFieldInsets.bottom, @"Default bottom inset should match DETextFieldInsets");

  // Cell configuration
  XCTAssertEqual(
    _textField.cell.lineBreakMode, NSLineBreakByTruncatingTail, @"Cell line break mode should be truncating tail");
}

#pragma mark - Hit Test

- (void)testHitTest_WhenEnabled_ReturnsNonNil
{
  _textField.enabled = YES;
  // The point must be within the text field's bounds for hitTest to return non-nil
  NSPoint pointInBounds = NSMakePoint(100, 15);
  NSView *result = [_textField hitTest:pointInBounds];
  // hitTest may return self or a subview; the key is it's not nil
  XCTAssertNotNil(result, @"hitTest should return a view when enabled and point is in bounds");
}

- (void)testHitTest_WhenDisabled_ReturnsNil
{
  _textField.enabled = NO;
  NSPoint pointInBounds = NSMakePoint(100, 15);
  NSView *result = [_textField hitTest:pointInBounds];
  XCTAssertNil(result, @"hitTest should return nil when disabled");
}

#pragma mark - Mouse Hover

- (void)testMouseEntered_SetsHoverToYes
{
  XCTAssertFalse(_textField.hover, @"Hover should initially be NO");
  [_textField mouseEntered:_dummyEvent];
  XCTAssertTrue(_textField.hover, @"Hover should be YES after mouseEntered");
}

- (void)testMouseExited_SetsHoverToNo
{
  // First set hover to YES
  [_textField mouseEntered:_dummyEvent];
  XCTAssertTrue(_textField.hover, @"Hover should be YES after mouseEntered");

  [_textField mouseExited:_dummyEvent];
  XCTAssertFalse(_textField.hover, @"Hover should be NO after mouseExited");
}

#pragma mark - Current Foreground Color

- (void)testCurrentForegroundColor_WhenNoColorsSet_ReturnsBlack
{
  _textField.foregroundColor = nil;
  _textField.editingForegroundColor = nil;
  _textField.editingAppearance = NO;

  NSColor *color = [_textField currentForegroundColor];
  // When no foreground color is set and not editing, falls through to default black
  XCTAssertEqualObjects(color, [NSColor blackColor], @"Should return black when no foreground colors are configured");
}

- (void)testCurrentForegroundColor_WhenNotEditingNotHovering_ReturnsForegroundColor
{
  NSColor *expectedColor = [NSColor redColor];
  _textField.foregroundColor = expectedColor;
  _textField.editingAppearance = NO;

  NSColor *color = [_textField currentForegroundColor];
  XCTAssertEqualObjects(color, expectedColor, @"Should return foregroundColor when not editing and not hovering");
}

- (void)testCurrentForegroundColor_WhenEditingAppearance_ReturnsEditingForegroundColor
{
  NSColor *editingColor = [NSColor greenColor];
  NSColor *normalColor = [NSColor redColor];
  _textField.foregroundColor = normalColor;
  _textField.editingForegroundColor = editingColor;
  _textField.editingAppearance = YES;

  NSColor *color = [_textField currentForegroundColor];
  XCTAssertEqualObjects(color, editingColor, @"Should return editingForegroundColor when shown as editing");
}

- (void)testCurrentForegroundColor_WhenEditingAppearanceButNoEditingColor_ReturnsForegroundColor
{
  NSColor *normalColor = [NSColor redColor];
  _textField.foregroundColor = normalColor;
  _textField.editingForegroundColor = nil;
  _textField.editingAppearance = YES;

  NSColor *color = [_textField currentForegroundColor];
  XCTAssertEqualObjects(color, normalColor, @"Should fall back to foregroundColor when editingForegroundColor is nil");
}

- (void)testCurrentForegroundColor_WhenHoveringAndEnabled_ReturnsHoverForegroundColor
{
  NSColor *hoverColor = [NSColor blueColor];
  NSColor *normalColor = [NSColor redColor];
  _textField.foregroundColor = normalColor;
  _textField.hoverForegroundColor = hoverColor;
  _textField.enabled = YES;
  [_textField mouseEntered:_dummyEvent];

  NSColor *color = [_textField currentForegroundColor];
  XCTAssertEqualObjects(color, hoverColor, @"Should return hoverForegroundColor when hovering and enabled");
}

- (void)testCurrentForegroundColor_WhenHoveringButNoHoverColor_ReturnsForegroundColor
{
  NSColor *normalColor = [NSColor redColor];
  _textField.foregroundColor = normalColor;
  _textField.hoverForegroundColor = nil;
  _textField.enabled = YES;
  [_textField mouseEntered:_dummyEvent];

  NSColor *color = [_textField currentForegroundColor];
  XCTAssertEqualObjects(color, normalColor, @"Should fall back to foregroundColor when hoverForegroundColor is nil");
}

- (void)testCurrentForegroundColor_WhenHoveringButDisabled_ReturnsForegroundColor
{
  NSColor *hoverColor = [NSColor blueColor];
  NSColor *normalColor = [NSColor redColor];
  _textField.foregroundColor = normalColor;
  _textField.hoverForegroundColor = hoverColor;
  _textField.enabled = NO;
  [_textField mouseEntered:_dummyEvent];

  NSColor *color = [_textField currentForegroundColor];
  XCTAssertEqualObjects(color, normalColor, @"Should return foregroundColor when hovering but disabled");
}

- (void)testCurrentForegroundColor_EditingTakesPriorityOverHover
{
  NSColor *editingColor = [NSColor greenColor];
  NSColor *hoverColor = [NSColor blueColor];
  NSColor *normalColor = [NSColor redColor];
  _textField.foregroundColor = normalColor;
  _textField.editingForegroundColor = editingColor;
  _textField.hoverForegroundColor = hoverColor;
  _textField.editingAppearance = YES;
  _textField.enabled = YES;
  [_textField mouseEntered:_dummyEvent];

  NSColor *color = [_textField currentForegroundColor];
  XCTAssertEqualObjects(color, editingColor, @"Editing state should take priority over hover state");
}

#pragma mark - Current Background Color

- (void)testCurrentBackgroundColor_WhenNotEditingNotHovering_ReturnsBackgroundColor
{
  NSColor *bgColor = [NSColor whiteColor];
  _textField.backgroundColor = bgColor;
  _textField.editingAppearance = NO;

  NSColor *color = [_textField currentBackgroundColor];
  XCTAssertEqualObjects(color, bgColor, @"Should return backgroundColor when not editing and not hovering");
}

- (void)testCurrentBackgroundColor_WhenNoColorsSet_ReturnsNil
{
  _textField.editingAppearance = NO;

  NSColor *color = [_textField currentBackgroundColor];
  XCTAssertNil(color, @"Should return nil when no background colors are configured");
}

- (void)testCurrentBackgroundColor_WhenEditingAppearance_ReturnsEditingBackgroundColor
{
  NSColor *editingBg = [NSColor yellowColor];
  NSColor *normalBg = [NSColor whiteColor];
  _textField.backgroundColor = normalBg;
  _textField.editingBackgroundColor = editingBg;
  _textField.editingAppearance = YES;

  NSColor *color = [_textField currentBackgroundColor];
  XCTAssertEqualObjects(color, editingBg, @"Should return editingBackgroundColor when shown as editing");
}

- (void)testCurrentBackgroundColor_WhenEditingButNoEditingBg_ReturnsBackgroundColor
{
  NSColor *normalBg = [NSColor whiteColor];
  _textField.backgroundColor = normalBg;
  _textField.editingBackgroundColor = nil;
  _textField.editingAppearance = YES;

  NSColor *color = [_textField currentBackgroundColor];
  XCTAssertEqualObjects(color, normalBg, @"Should fall back to backgroundColor when editingBackgroundColor is nil");
}

- (void)testCurrentBackgroundColor_WhenHoveringAndEnabled_ReturnsHoverBackgroundColor
{
  NSColor *hoverBg = [NSColor cyanColor];
  NSColor *normalBg = [NSColor whiteColor];
  _textField.backgroundColor = normalBg;
  _textField.hoverBackgroundColor = hoverBg;
  _textField.enabled = YES;
  [_textField mouseEntered:_dummyEvent];

  NSColor *color = [_textField currentBackgroundColor];
  XCTAssertEqualObjects(color, hoverBg, @"Should return hoverBackgroundColor when hovering and enabled");
}

- (void)testCurrentBackgroundColor_WhenHoveringButDisabled_ReturnsBackgroundColor
{
  NSColor *hoverBg = [NSColor cyanColor];
  NSColor *normalBg = [NSColor whiteColor];
  _textField.backgroundColor = normalBg;
  _textField.hoverBackgroundColor = hoverBg;
  _textField.enabled = NO;
  [_textField mouseEntered:_dummyEvent];

  NSColor *color = [_textField currentBackgroundColor];
  XCTAssertEqualObjects(color, normalBg, @"Should return backgroundColor when hovering but disabled");
}

- (void)testCurrentBackgroundColor_WhenHoveringButNoHoverOrNormalBg_ReturnsNil
{
  _textField.hoverBackgroundColor = nil;
  _textField.enabled = YES;
  [_textField mouseEntered:_dummyEvent];

  NSColor *color = [_textField currentBackgroundColor];
  XCTAssertNil(color, @"Should return nil when hovering with no hover or normal background color");
}

- (void)testCurrentBackgroundColor_EditingTakesPriorityOverHover
{
  NSColor *editingBg = [NSColor yellowColor];
  NSColor *hoverBg = [NSColor cyanColor];
  NSColor *normalBg = [NSColor whiteColor];
  _textField.backgroundColor = normalBg;
  _textField.editingBackgroundColor = editingBg;
  _textField.hoverBackgroundColor = hoverBg;
  _textField.editingAppearance = YES;
  _textField.enabled = YES;
  [_textField mouseEntered:_dummyEvent];

  NSColor *color = [_textField currentBackgroundColor];
  XCTAssertEqualObjects(color, editingBg, @"Editing state should take priority over hover state for background");
}

#pragma mark - Setters

- (void)testSetSingleLineMode_UpdatesCellSingleLineMode
{
  _textField.singleLineMode = YES;
  XCTAssertTrue(_textField.singleLineMode, @"singleLineMode should be YES");
  XCTAssertTrue([_textField.cell usesSingleLineMode], @"Cell should use single line mode");

  _textField.singleLineMode = NO;
  XCTAssertFalse(_textField.singleLineMode, @"singleLineMode should be NO");
  XCTAssertFalse([_textField.cell usesSingleLineMode], @"Cell should not use single line mode");
}

- (void)testSetFocusRingType_SetsDrawsCustomFocusRing
{
  _textField.focusRingType = NSFocusRingTypeNone;
  XCTAssertFalse(_textField.drawsCustomFocusRing, @"drawsCustomFocusRing should be NO when focusRingType is None");

  _textField.focusRingType = NSFocusRingTypeDefault;
  XCTAssertTrue(_textField.drawsCustomFocusRing, @"drawsCustomFocusRing should be YES when focusRingType is not None");

  _textField.focusRingType = NSFocusRingTypeExterior;
  XCTAssertTrue(_textField.drawsCustomFocusRing, @"drawsCustomFocusRing should be YES when focusRingType is Exterior");
}

@end
