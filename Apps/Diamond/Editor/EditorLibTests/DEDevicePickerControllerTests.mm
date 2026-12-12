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

#import <DEDevice/DEDeviceInfo.h>
#import <EditorLib/DEDevicePickerController.h>
#import <EditorUtils/DEUndoManager.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/// Records what the picker tells its editor, as DEEditorViewController applies it.
D_FINAL_CLASS
@interface DEDevicePickerRecordingDelegate : NSObject <DEDevicePickerControllerDelegate>
@property (nullable, nonatomic, strong) DEDeviceInfo *device;
@property (nullable, nonatomic, copy) NSString *color;
@end

@implementation DEDevicePickerRecordingDelegate

- (void)devicePicker:(DEDevicePickerController *)picker pickedSimulatedDevice:(DEDeviceInfo *)device
{
  self.device = device;
  picker.device = device;
}

- (void)devicePicker:(DEDevicePickerController *)picker pickedDeviceColor:(NSString *)deviceColor
{
  self.color = deviceColor;
  picker.deviceColor = deviceColor;
}

@end

static DEDeviceInfo *_device(NSString *key, NSString *name)
{
  return [[DEDeviceInfo alloc] initWithSerializedRepresentation:@{
    @"key" : key,
    @"displayName" : name,
    @"screenSize" : @[ @402, @874 ],
    @"screenScale" : @3,
    @"platform" : @"iOS",
    @"type" : @"phone",
  }];
}

@interface DEDevicePickerControllerTests : XCTestCase
@end

@implementation DEDevicePickerControllerTests

/// set_device (Origami MCP) picks devices through this, so it must behave as choosing one in the menu.
- (void)test_pickSimulatedDevice_tellsTheEditor_andUndoes
{
  DEDeviceInfo *const colorful = _device(@"phone.a", @"Phone A");
  DEDeviceInfo *const other = _device(@"phone.b", @"Phone B");
  NSString *const color = @"Sage";

  DEUndoManager *const undoManager = [DEUndoManager new];
  undoManager.groupsByEvent = NO;
  DEDevicePickerController *const picker = [[DEDevicePickerController alloc] initWithUndoManager:undoManager];
  DEDevicePickerRecordingDelegate *const delegate = [DEDevicePickerRecordingDelegate new];
  picker.delegate = delegate;
  picker.device = other;
  picker.deviceColor = @"Previous";

  [undoManager beginUndoGrouping];
  [picker pickSimulatedDevice:colorful deviceColor:color];
  [undoManager endUndoGrouping];
  XCTAssertTrue([delegate.device isSameBaseDevice:colorful]);
  XCTAssertEqualObjects(delegate.color, color);

  [undoManager undo];
  XCTAssertTrue([delegate.device isSameBaseDevice:other], @"one Undo goes back to the previous device and color");
  XCTAssertEqualObjects(delegate.color, @"Previous");

  delegate.color = nil;
  [undoManager beginUndoGrouping];
  [picker pickSimulatedDevice:colorful deviceColor:nil];
  [undoManager endUndoGrouping];
  XCTAssertTrue([delegate.device isSameBaseDevice:colorful], @"a device alone is picked too");
}

@end

NS_ASSUME_NONNULL_END
