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

#import <DebugCore/DDebugCommand.h>
#import <DebugCore/DDebugCommandDefinition.h>
#import <DebugCore/DDebugCommandMenu.h>
#import <DebugCore/DDebugConsoleOutput.h>
#import <DebugCore/DDebugExecutionContext.h>
#import <EditorUI/DEDebugCreateComponentLibraryMakerCommand.h>
#import <PatchLibraryCore/DEPatchLibrarySource.h>

#pragma mark - Test Category

@interface DEDebugCreateComponentLibraryMakerCommand (Testing)
- (void)_componentLibrarySelected:(DDebugCommandMenuItem *)item;
@end

#pragma mark - Fake System Info

/// Lightweight test double for DESystemInfoModel to avoid pulling in the full
/// ComponentLibraryModel dependency chain. Only the `systemID` property is
/// accessed by `_componentLibrarySelected:`.
@interface _FakeSystemInfo : NSObject
@property (nonatomic, copy) NSString *systemID;
@end

@implementation _FakeSystemInfo
@end

#pragma mark - Test Class

@interface DEDebugCreateComponentLibraryMakerCommandTests : XCTestCase
@end

@implementation DEDebugCreateComponentLibraryMakerCommandTests {
  DEDebugCreateComponentLibraryMakerCommand *_sut;
}

- (void)setUp
{
  [super setUp];
  _sut = [DEDebugCreateComponentLibraryMakerCommand new];
}

- (void)tearDown
{
  _sut = nil;
  [super tearDown];
}

#pragma mark - readInput:context:output:

- (void)testReadInput_WhenMenuHandlesInput_ReturnsContinue
{
  // Arrange: set up a menu that will handle input successfully
  DDebugCommandMenu *menu = [DDebugCommandMenu new];
  // Add a menu item so the menu has something to select
  [menu addMenuItem:[DDebugCommandMenuItem menuItemWithLabel:@"Test" target:_sut action:@selector(description)]];
  [_sut setValue:menu forKey:@"_componentLibraryMenu"];

  id mockContext = OCMProtocolMock(@protocol(DDebugExecutionContext));
  id mockOutput = OCMProtocolMock(@protocol(DDebugConsoleOutput));

  // Act: input "0" selects the first (and only) menu item
  DDebugCommandAction action = [_sut readInput:@"0" context:mockContext output:mockOutput];

  // Assert
  XCTAssertEqual(action, DDebugCommandActionContinue, @"Should return Continue when menu handles input successfully");

  [mockContext stopMocking];
  [mockOutput stopMocking];
}

- (void)testReadInput_WhenMenuDoesNotHandleInput_ReturnsWaitForTextInput
{
  // Arrange: set up a menu that will reject invalid input
  DDebugCommandMenu *menu = [DDebugCommandMenu new];
  [menu addMenuItem:[DDebugCommandMenuItem menuItemWithLabel:@"Test" target:_sut action:@selector(description)]];
  [_sut setValue:menu forKey:@"_componentLibraryMenu"];

  id mockContext = OCMProtocolMock(@protocol(DDebugExecutionContext));
  id mockOutput = OCMProtocolMock(@protocol(DDebugConsoleOutput));

  // Act: input "999" is out of range
  DDebugCommandAction action = [_sut readInput:@"999" context:mockContext output:mockOutput];

  // Assert
  XCTAssertEqual(
    action, DDebugCommandActionWaitForTextInput, @"Should return WaitForTextInput when menu rejects invalid input");

  [mockContext stopMocking];
  [mockOutput stopMocking];
}

#pragma mark - _componentLibrarySelected: guard conditions

- (void)testComponentLibrarySelected_WhenIndexNotFound_DoesNotSetSystemID
{
  // Arrange: menu returns NSNotFound for an unknown item
  DDebugCommandMenu *menu = [DDebugCommandMenu new];
  [_sut setValue:menu forKey:@"_componentLibraryMenu"];
  [_sut setValue:@[] forKey:@"_orderedSources"];

  DDebugCommandMenuItem *unknownItem = [DDebugCommandMenuItem menuItemWithLabel:@"Unknown"
                                                                         target:_sut
                                                                         action:@selector(description)];

  // Act
  [_sut _componentLibrarySelected:unknownItem];

  // Assert: _systemID should remain nil
  NSString *systemID = [_sut valueForKey:@"_systemID"];
  XCTAssertNil(systemID, @"systemID should remain nil when menu item index is NSNotFound");
}

- (void)testComponentLibrarySelected_WhenIndexExceedsSourcesCount_DoesNotSetSystemID
{
  // Arrange: menu has 2 items but _orderedSources has only 1
  DDebugCommandMenu *menu = [DDebugCommandMenu new];
  DDebugCommandMenuItem *item1 = [DDebugCommandMenuItem menuItemWithLabel:@"Item1"
                                                                   target:_sut
                                                                   action:@selector(description)];
  DDebugCommandMenuItem *item2 = [DDebugCommandMenuItem menuItemWithLabel:@"Item2"
                                                                   target:_sut
                                                                   action:@selector(description)];
  [menu addMenuItem:item1];
  [menu addMenuItem:item2];
  [_sut setValue:menu forKey:@"_componentLibraryMenu"];

  // _orderedSources has count 0, so index 1 >= count
  [_sut setValue:@[] forKey:@"_orderedSources"];

  // Act: item2 is at index 1, but _orderedSources is empty
  [_sut _componentLibrarySelected:item2];

  // Assert
  NSString *systemID = [_sut valueForKey:@"_systemID"];
  XCTAssertNil(systemID, @"systemID should remain nil when index >= orderedSources count");
}

- (void)testComponentLibrarySelected_WhenInfoMissing_DoesNotSetSystemID
{
  // Arrange: source exists but no mapping to system info
  DDebugCommandMenu *menu = [DDebugCommandMenu new];
  DDebugCommandMenuItem *item = [DDebugCommandMenuItem menuItemWithLabel:@"Item"
                                                                  target:_sut
                                                                  action:@selector(description)];
  [menu addMenuItem:item];
  [_sut setValue:menu forKey:@"_componentLibraryMenu"];

  DEPatchLibrarySource *source = [DEPatchLibrarySource sourceWithName:@"Source"
                                                              baseURL:[NSURL URLWithString:@"file:///tmp"]
                                                           sourceType:DEPatchLibrarySourceTypeShared];
  [_sut setValue:@[ source ] forKey:@"_orderedSources"];
  // Empty dictionary means no info for this source
  [_sut setValue:@{} forKey:@"_librarySourceToSystemInfo"];

  // Act
  [_sut _componentLibrarySelected:item];

  // Assert
  NSString *systemID = [_sut valueForKey:@"_systemID"];
  XCTAssertNil(systemID, @"systemID should remain nil when system info is not found for source");
}

- (void)testComponentLibrarySelected_WhenValid_SetsSystemID
{
  // Arrange: valid source with system info mapping
  DDebugCommandMenu *menu = [DDebugCommandMenu new];
  DDebugCommandMenuItem *item = [DDebugCommandMenuItem menuItemWithLabel:@"Item"
                                                                  target:_sut
                                                                  action:@selector(description)];
  [menu addMenuItem:item];
  [_sut setValue:menu forKey:@"_componentLibraryMenu"];

  DEPatchLibrarySource *source = [DEPatchLibrarySource sourceWithName:@"MyLibrary"
                                                              baseURL:[NSURL URLWithString:@"file:///tmp"]
                                                           sourceType:DEPatchLibrarySourceTypeShared];
  [_sut setValue:@[ source ] forKey:@"_orderedSources"];

  _FakeSystemInfo *fakeInfo = [_FakeSystemInfo new];
  fakeInfo.systemID = @"com.example.test-system";
  [_sut setValue:@{source : fakeInfo} forKey:@"_librarySourceToSystemInfo"];

  // Act
  [_sut _componentLibrarySelected:item];

  // Assert
  NSString *systemID = [_sut valueForKey:@"_systemID"];
  XCTAssertEqualObjects(
    systemID, @"com.example.test-system", @"systemID should be set to the info's systemID when selection is valid");
}

@end
