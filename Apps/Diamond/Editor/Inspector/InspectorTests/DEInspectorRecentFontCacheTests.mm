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

#import <AppKit/AppKit.h>
#import <Inspector/DEInspectorRecentFontCache.h>
#import <DiamondPreferences/DEPreferences.h>

#pragma mark - Test Action Target

@interface _DEFontCacheTestTarget : NSObject
@property (nonatomic, assign) BOOL actionReceived;
- (void)fontSelected:(id)sender;
@end

@implementation _DEFontCacheTestTarget
- (void)fontSelected:(id)sender
{
  self.actionReceived = YES;
}

@end

#pragma mark - Test Class

@interface DEInspectorRecentFontCacheTests : XCTestCase
@end

@implementation DEInspectorRecentFontCacheTests {
  id _mockPreferences;
}

- (void)setUp
{
  [super setUp];
  _mockPreferences = OCMClassMock([DEPreferences class]);
}

- (void)tearDown
{
  [_mockPreferences stopMocking];
  _mockPreferences = nil;
  [super tearDown];
}

#pragma mark - registerRecentFont — Empty List

- (void)testRegisterRecentFont_WhenListIsEmpty_AddsFontAsOnlyEntry
{
  OCMStub([_mockPreferences recentFonts]).andReturn(@[]);
  __block NSArray<NSString *> *savedFonts = nil;
  OCMStub([_mockPreferences setRecentFonts:[OCMArg checkWithBlock:^BOOL(NSArray *value) {
                              savedFonts = [value copy];
                              return YES;
                            }]]);

  [DEInspectorRecentFontCache registerRecentFont:@"Courier"];

  XCTAssertEqualObjects(savedFonts, (@[ @"Courier" ]), @"Should add font when list is empty");
}

#pragma mark - registerRecentFont — New Font, List Not Full

- (void)testRegisterRecentFont_WhenNewFontAndListNotFull_InsertsFontAtFront
{
  OCMStub([_mockPreferences recentFonts]).andReturn((@[ @"Arial", @"Times" ]));
  __block NSArray<NSString *> *savedFonts = nil;
  OCMStub([_mockPreferences setRecentFonts:[OCMArg checkWithBlock:^BOOL(NSArray *value) {
                              savedFonts = [value copy];
                              return YES;
                            }]]);

  [DEInspectorRecentFontCache registerRecentFont:@"Helvetica"];

  XCTAssertEqualObjects(savedFonts[0], @"Helvetica", @"New font should be at front");
  XCTAssertEqual(savedFonts.count, 3u, @"Should grow the list by one");
}

#pragma mark - registerRecentFont — Duplicate Font

- (void)testRegisterRecentFont_WhenFontAlreadyExists_MovesToFront
{
  OCMStub([_mockPreferences recentFonts]).andReturn((@[ @"Arial", @"Helvetica", @"Courier" ]));
  __block NSArray<NSString *> *savedFonts = nil;
  OCMStub([_mockPreferences setRecentFonts:[OCMArg checkWithBlock:^BOOL(NSArray *value) {
                              savedFonts = [value copy];
                              return YES;
                            }]]);

  [DEInspectorRecentFontCache registerRecentFont:@"Courier"];

  XCTAssertEqualObjects(savedFonts[0], @"Courier", @"Existing font should move to front");
  XCTAssertEqual(savedFonts.count, 3u, @"List size should remain the same");
  NSUInteger courierCount = 0;
  for (NSString *font in savedFonts) {
    if ([font isEqualToString:@"Courier"]) {
      courierCount++;
    }
  }
  XCTAssertEqual(courierCount, 1u, @"Font should appear exactly once");
}

- (void)testRegisterRecentFont_WhenFontAlreadyAtFront_RemainsAtFront
{
  OCMStub([_mockPreferences recentFonts]).andReturn((@[ @"Helvetica", @"Arial", @"Courier" ]));
  __block NSArray<NSString *> *savedFonts = nil;
  OCMStub([_mockPreferences setRecentFonts:[OCMArg checkWithBlock:^BOOL(NSArray *value) {
                              savedFonts = [value copy];
                              return YES;
                            }]]);

  [DEInspectorRecentFontCache registerRecentFont:@"Helvetica"];

  XCTAssertEqualObjects(savedFonts[0], @"Helvetica", @"Font already at front should stay at front");
  XCTAssertEqual(savedFonts.count, 3u, @"List size should remain the same");
}

#pragma mark - registerRecentFont — List Full

- (void)testRegisterRecentFont_WhenListFullAndNewFont_RemovesOldestAndInsertsFront
{
  OCMStub([_mockPreferences recentFonts]).andReturn((@[ @"A", @"B", @"C", @"D", @"E" ]));
  __block NSArray<NSString *> *savedFonts = nil;
  OCMStub([_mockPreferences setRecentFonts:[OCMArg checkWithBlock:^BOOL(NSArray *value) {
                              savedFonts = [value copy];
                              return YES;
                            }]]);

  [DEInspectorRecentFontCache registerRecentFont:@"NewFont"];

  XCTAssertEqualObjects(savedFonts[0], @"NewFont", @"New font should be at front");
  XCTAssertEqual(savedFonts.count, 5u, @"Should not exceed max of 5");
  XCTAssertFalse([savedFonts containsObject:@"E"], @"Oldest font should be removed");
}

- (void)testRegisterRecentFont_WhenListFullAndDuplicateFont_DoesNotRemoveOldest
{
  OCMStub([_mockPreferences recentFonts]).andReturn((@[ @"A", @"B", @"C", @"D", @"E" ]));
  __block NSArray<NSString *> *savedFonts = nil;
  OCMStub([_mockPreferences setRecentFonts:[OCMArg checkWithBlock:^BOOL(NSArray *value) {
                              savedFonts = [value copy];
                              return YES;
                            }]]);

  [DEInspectorRecentFontCache registerRecentFont:@"C"];

  XCTAssertEqualObjects(savedFonts[0], @"C", @"Duplicate font should move to front");
  XCTAssertEqual(savedFonts.count, 5u, @"List size should remain 5");
  XCTAssertTrue([savedFonts containsObject:@"E"], @"Oldest should be preserved when moving duplicate");
}

#pragma mark - injectRecentItemsIntoMenu — Empty Recents

- (void)testInjectRecentItems_WhenNoRecents_DoesNotModifyMenu
{
  OCMStub([_mockPreferences recentFonts]).andReturn(@[]);
  NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Fonts"];
  [menu addItemWithTitle:@"Existing" action:nil keyEquivalent:@""];
  NSInteger originalCount = menu.itemArray.count;
  _DEFontCacheTestTarget *target = [_DEFontCacheTestTarget new];

  [DEInspectorRecentFontCache injectRecentItemsIntoMenu:menu target:target action:@selector(fontSelected:)];

  XCTAssertEqual(menu.itemArray.count, (NSUInteger)originalCount, @"Menu should not be modified when no recents");
}

#pragma mark - injectRecentItemsIntoMenu — With Recents

- (void)testInjectRecentItems_WhenRecentsExist_InsertsItemsAtTopInCorrectOrder
{
  OCMStub([_mockPreferences recentFonts]).andReturn((@[ @"Helvetica", @"Arial" ]));
  NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Fonts"];
  [menu addItemWithTitle:@"Existing" action:nil keyEquivalent:@""];
  _DEFontCacheTestTarget *target = [_DEFontCacheTestTarget new];

  [DEInspectorRecentFontCache injectRecentItemsIntoMenu:menu target:target action:@selector(fontSelected:)];

  XCTAssertEqual(menu.itemArray.count, 4u, @"Should have 2 recents + separator + 1 existing");
  XCTAssertEqualObjects(menu.itemArray[0].title, @"Helvetica", @"First recent should be first item");
  XCTAssertEqualObjects(menu.itemArray[1].title, @"Arial", @"Second recent should be second item");
  XCTAssertTrue(menu.itemArray[2].isSeparatorItem, @"Third item should be a separator");
  XCTAssertEqualObjects(menu.itemArray[3].title, @"Existing", @"Original items follow after separator");
}

- (void)testInjectRecentItems_SetsTargetAndActionOnItems
{
  OCMStub([_mockPreferences recentFonts]).andReturn(@[ @"Helvetica" ]);
  NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Fonts"];
  _DEFontCacheTestTarget *target = [_DEFontCacheTestTarget new];

  [DEInspectorRecentFontCache injectRecentItemsIntoMenu:menu target:target action:@selector(fontSelected:)];

  NSMenuItem *recentItem = menu.itemArray[0];
  XCTAssertEqual(recentItem.target, target, @"Recent item should have the specified target");
  XCTAssertEqual(recentItem.action, @selector(fontSelected:), @"Recent item should have the specified action");
  XCTAssertEqualObjects(recentItem.representedObject, @"Helvetica", @"representedObject should be the font name");
}

- (void)testInjectRecentItems_CalledTwice_RemovesPreviousRecentItems
{
  OCMStub([_mockPreferences recentFonts]).andReturn(@[ @"Helvetica" ]);
  NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Fonts"];
  [menu addItemWithTitle:@"Existing" action:nil keyEquivalent:@""];
  _DEFontCacheTestTarget *target = [_DEFontCacheTestTarget new];

  [DEInspectorRecentFontCache injectRecentItemsIntoMenu:menu target:target action:@selector(fontSelected:)];

  // Re-stub with new recents and inject again
  [_mockPreferences stopMocking];
  _mockPreferences = OCMClassMock([DEPreferences class]);
  OCMStub([_mockPreferences recentFonts]).andReturn((@[ @"Courier", @"Times" ]));

  [DEInspectorRecentFontCache injectRecentItemsIntoMenu:menu target:target action:@selector(fontSelected:)];

  XCTAssertEqualObjects(menu.itemArray[0].title, @"Courier", @"First should be updated recent");
  XCTAssertEqualObjects(menu.itemArray[1].title, @"Times", @"Second should be updated recent");
  BOOL containsHelvetica = NO;
  for (NSMenuItem *item in menu.itemArray) {
    if ([item.title isEqualToString:@"Helvetica"]) {
      containsHelvetica = YES;
    }
  }
  XCTAssertFalse(containsHelvetica, @"Previous recent font items should be removed");
}

#pragma mark - registerRecentFont — Nil Preferences State

- (void)testRegisterRecentFont_WhenPreferencesReturnsNil_CreatesNewList
{
  OCMStub([_mockPreferences recentFonts]).andReturn(nil);
  __block NSArray<NSString *> *savedFonts = nil;
  OCMStub([_mockPreferences setRecentFonts:[OCMArg checkWithBlock:^BOOL(NSArray *value) {
                              savedFonts = [value copy];
                              return YES;
                            }]]);

  [DEInspectorRecentFontCache registerRecentFont:@"Futura"];

  XCTAssertEqualObjects(savedFonts, (@[ @"Futura" ]), @"Should create new list when preferences returns nil");
}

@end
