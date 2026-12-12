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

#import <Inspector/DEColorPickerController.h>
#import <Inspector/DEColorWell.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue.h>
#import <ViewUtils/DEPopover.h>

#pragma mark - Test Action Target

@interface _DEColorWellTestTarget : NSObject
@property (nonatomic, assign) BOOL actionReceived;
- (void)colorWellAction:(id)sender;
@end

@implementation _DEColorWellTestTarget
- (void)colorWellAction:(id)sender
{
  self.actionReceived = YES;
}

@end

#pragma mark - Private Method Exposure

@interface DEColorWell (Testing) <DEPopoverGradientColorPickerDelegate>
@end

#pragma mark - Test Class

@interface DEColorWellTests : XCTestCase
@end

@implementation DEColorWellTests {
  DEColorWell *_colorWell;
  id _mockColorPicker;
  NSWindow *_window;
  _DEColorWellTestTarget *_actionTarget;
}

- (void)setUp
{
  [super setUp];
  _mockColorPicker = OCMClassMock([DEColorPickerController class]);
  OCMStub([_mockColorPicker sharedColorPicker]).andReturn(_mockColorPicker);
  OCMStub([_mockColorPicker view]).andReturn([[NSView alloc] initWithFrame:NSZeroRect]);
  OCMStub([_mockColorPicker showFromView:[OCMArg any]]);

  _window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 200, 100)
                                        styleMask:NSWindowStyleMaskBorderless
                                          backing:NSBackingStoreBuffered
                                            defer:NO];
  _colorWell = [[DEColorWell alloc] initWithFrame:NSMakeRect(0, 0, 50, 50)];
  [_window.contentView addSubview:_colorWell];

  _actionTarget = [_DEColorWellTestTarget new];
  _colorWell.target = _actionTarget;
  _colorWell.action = @selector(colorWellAction:);
}

- (void)tearDown
{
  [_mockColorPicker stopMocking];
  _mockColorPicker = nil;
  [_colorWell removeFromSuperview];
  _colorWell = nil;
  _window = nil;
  _actionTarget = nil;
  [super tearDown];
}

#pragma mark - Helpers

- (NSEvent *)mouseDownEventWithModifierFlags:(NSEventModifierFlags)flags
{
  return [NSEvent mouseEventWithType:NSEventTypeLeftMouseDown
                            location:NSZeroPoint
                       modifierFlags:flags
                           timestamp:0
                        windowNumber:_window.windowNumber
                             context:nil
                         eventNumber:0
                          clickCount:1
                            pressure:1.0];
}

#pragma mark - Color Getter

- (void)testColor_WhenValueIsNil_ReturnsSetColor
{
  _colorWell.color = [NSColor redColor];
  XCTAssertEqualObjects(
    [_colorWell color], [NSColor redColor], @"color should return the directly set color when value is nil");
}

- (void)testColor_WhenValueIsSet_ReturnsValueColorValue
{
  id mockValue = OCMClassMock([DEValue class]);
  OCMStub([mockValue colorValue]).andReturn([NSColor blueColor]);
  OCMStub([mockValue copy]).andReturn(mockValue);

  [_colorWell setValue:mockValue];

  XCTAssertEqualObjects(
    [_colorWell color], [NSColor blueColor], @"color should return value.colorValue when value is set");
  [mockValue stopMocking];
}

#pragma mark - setColor

- (void)testSetColor_StoresColorAndTriggersNeedsDisplay
{
  id partialMock = OCMPartialMock(_colorWell);
  OCMExpect([partialMock setNeedsDisplay:YES]);

  _colorWell.color = [NSColor greenColor];

  OCMVerifyAll(partialMock);
  XCTAssertEqualObjects(_colorWell.color, [NSColor greenColor], @"color setter should store the color");
  [partialMock stopMocking];
}

#pragma mark - setValue

- (void)testSetValue_CopiesValueSetsColorAndTriggersDisplay
{
  id mockValue = OCMClassMock([DEValue class]);
  id mockCopy = OCMClassMock([DEValue class]);
  OCMStub([mockValue copy]).andReturn(mockCopy);
  OCMStub([mockValue colorValue]).andReturn([NSColor magentaColor]);
  OCMStub([mockCopy colorValue]).andReturn([NSColor magentaColor]);

  id partialMock = OCMPartialMock(_colorWell);
  OCMExpect([partialMock setNeedsDisplay:YES]);

  [_colorWell setValue:mockValue];

  XCTAssertEqual(_colorWell.value, mockCopy, @"setValue should store the copied value");
  XCTAssertEqualObjects(_colorWell.color, [NSColor magentaColor], @"setValue should set color from value.colorValue");
  OCMVerifyAll(partialMock);

  [partialMock stopMocking];
  [mockValue stopMocking];
  [mockCopy stopMocking];
}

#pragma mark - activate

- (void)testActivate_WhenValueIsSet_ConfiguresPickerAndShowsIt
{
  id mockValue = OCMClassMock([DEValue class]);
  OCMStub([mockValue copy]).andReturn(mockValue);
  OCMStub([mockValue colorValue]).andReturn([NSColor redColor]);
  [_colorWell setValue:mockValue];

  id mockTypeInfo = OCMClassMock([DETypeInfo class]);
  _colorWell.typeInfo = mockTypeInfo;

  [_colorWell activate:YES];

  DEColorPickerController *typedMock = _mockColorPicker;
  OCMVerify([typedMock setValue:mockValue]);
  OCMVerify([_mockColorPicker setDelegate:(id)_colorWell]);
  OCMVerify([_mockColorPicker setTypeInfo:mockTypeInfo]);
  OCMVerify([_mockColorPicker showFromView:_colorWell]);

  [mockValue stopMocking];
  [mockTypeInfo stopMocking];
}

- (void)testActivate_WhenValueIsNil_ConfiguresPickerWithColorAndShowsIt
{
  _colorWell.color = [NSColor yellowColor];

  [_colorWell activate:YES];

  OCMVerify([_mockColorPicker setColor:[NSColor yellowColor]]);
  OCMVerify([_mockColorPicker setDelegate:(id)_colorWell]);
  OCMVerify([_mockColorPicker showFromView:_colorWell]);
}

#pragma mark - mouseDown

- (void)testMouseDown_WhenEnabled_CallsActivate
{
  _colorWell.enabled = YES;
  id partialMock = OCMPartialMock(_colorWell);
  OCMExpect([partialMock activate:YES]);

  [_colorWell mouseDown:[self mouseDownEventWithModifierFlags:0]];

  OCMVerifyAll(partialMock);
  [partialMock stopMocking];
}

- (void)testMouseDown_WhenDisabled_DoesNotCallActivate
{
  _colorWell.enabled = NO;
  id partialMock = OCMPartialMock(_colorWell);
  OCMReject([partialMock activate:YES]);
  OCMReject([partialMock activate:NO]);

  [_colorWell mouseDown:[self mouseDownEventWithModifierFlags:0]];

  XCTAssertFalse(_colorWell.highlighted, @"mouseDown should not set highlighted when disabled");
  [partialMock stopMocking];
}

- (void)testMouseDown_WhenEnabled_SetsHighlighted
{
  _colorWell.enabled = YES;
  id partialMock = OCMPartialMock(_colorWell);
  OCMStub([partialMock activate:YES]);
  OCMStub([partialMock activate:NO]);

  [_colorWell mouseDown:[self mouseDownEventWithModifierFlags:0]];

  XCTAssertTrue(_colorWell.highlighted, @"mouseDown should set highlighted to YES when enabled");
  [partialMock stopMocking];
}

- (void)testMouseDown_WithShiftModifier_ActivatesNonExclusive
{
  _colorWell.enabled = YES;
  id partialMock = OCMPartialMock(_colorWell);
  OCMExpect([partialMock activate:NO]);

  [_colorWell mouseDown:[self mouseDownEventWithModifierFlags:NSEventModifierFlagShift]];

  OCMVerifyAll(partialMock);
  [partialMock stopMocking];
}

#pragma mark - Delegate Methods

- (void)testColorChanged_SetsValueAndColorAndSendsAction
{
  NSColor *newColor = [NSColor orangeColor];
  [_colorWell colorChanged:_mockColorPicker color:newColor];

  XCTAssertNotNil(_colorWell.value, @"colorChanged should set value");
  // Color goes through valueWithColor: which may convert color space,
  // so compare components instead of objects
  NSColor *resultColor = [[_colorWell color] colorUsingColorSpace:[NSColorSpace genericRGBColorSpace]];
  NSColor *expectedColor = [newColor colorUsingColorSpace:[NSColorSpace genericRGBColorSpace]];
  XCTAssertEqualWithAccuracy(resultColor.redComponent, expectedColor.redComponent, 0.01, @"Red component should match");
  XCTAssertEqualWithAccuracy(
    resultColor.greenComponent, expectedColor.greenComponent, 0.01, @"Green component should match");
  XCTAssertEqualWithAccuracy(
    resultColor.blueComponent, expectedColor.blueComponent, 0.01, @"Blue component should match");
  XCTAssertTrue(_actionTarget.actionReceived, @"colorChanged should send action to target");
}

- (void)testGradientColorChanged_SetsValueAndSendsAction
{
  id mockValue = OCMClassMock([DEValue class]);
  [_colorWell gradientColorChanged:_mockColorPicker value:mockValue];

  XCTAssertEqual(_colorWell.value, mockValue, @"gradientColorChanged should set value directly (without copying)");
  XCTAssertTrue(_actionTarget.actionReceived, @"gradientColorChanged should send action to target");
  [mockValue stopMocking];
}

- (void)testDocumentColorProviderForColorPicker_ReturnsEditor
{
  // When editor is nil, should return nil
  _colorWell.editor = nil;
  id nilResult = [_colorWell documentColorProviderForColorPicker:_mockColorPicker];
  XCTAssertNil(nilResult, @"documentColorProviderForColorPicker should return nil when editor is nil");

  // When editor is set, should return the editor
  id mockEditor = OCMProtocolMock(@protocol(DEDocumentColorProvider));
  _colorWell.editor = mockEditor;
  id result = [_colorWell documentColorProviderForColorPicker:_mockColorPicker];
  XCTAssertEqual(result, mockEditor, @"documentColorProviderForColorPicker should return editor");
  [mockEditor stopMocking];
}

@end
