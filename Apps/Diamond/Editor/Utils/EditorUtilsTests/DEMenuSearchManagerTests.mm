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

#import <AppKit/AppKit.h>
#import <EditorUtils/DEMenuSearchHandler.h>
#import <EditorUtils/DEMenuSearchManager.h>

#pragma mark - Test Helper Classes

@interface _DETestMenuDelegate : NSObject <NSMenuDelegate>
@property (nonatomic, assign) BOOL menuWillOpenCalled;
@property (nonatomic, assign) BOOL menuDidCloseCalled;
@end

@implementation _DETestMenuDelegate

- (void)menuWillOpen:(NSMenu *)menu
{
  self.menuWillOpenCalled = YES;
}

- (void)menuDidClose:(NSMenu *)menu
{
  self.menuDidCloseCalled = YES;
}

@end

@interface _DETestSearchHandler : NSObject <DEMenuSearchHandler>
@property (nonatomic, copy) NSArray<NSMenuItem *> * (^filterBlock)(NSArray<NSMenuItem *> *, NSString *);
@end

@implementation _DETestSearchHandler

- (NSArray<NSMenuItem *> *)filterItems:(NSArray<NSMenuItem *> *)items withSearch:(NSString *)search
{
  if (self.filterBlock) {
    return self.filterBlock(items, search);
  }
  return @[];
}

@end

#pragma mark - Test Class

@interface DEMenuSearchManagerTests : XCTestCase
@end

@implementation DEMenuSearchManagerTests {
  NSMenu *_menu;
  _DETestSearchHandler *_searchHandler;
  DEMenuSearchManager *_manager;
}

- (void)setUp
{
  [super setUp];
  _menu = [[NSMenu alloc] initWithTitle:@"Test"];
  [_menu addItemWithTitle:@"Alpha" action:nil keyEquivalent:@""];
  [_menu addItemWithTitle:@"Beta" action:nil keyEquivalent:@""];
  [_menu addItemWithTitle:@"Gamma" action:nil keyEquivalent:@""];
  _searchHandler = [_DETestSearchHandler new];
  _manager = [[DEMenuSearchManager alloc] initWithMenu:_menu placeholder:@"Search..." searchHandler:_searchHandler];
}

- (void)tearDown
{
  _manager = nil;
  _menu = nil;
  _searchHandler = nil;
  [super tearDown];
}

#pragma mark - Initialization Tests

- (void)testInit_ProxyDelegateForwardsToSearchManager
{
  // Arrange - a fresh menu with items
  NSMenu *menu = [[NSMenu alloc] initWithTitle:@"ProxyTest"];
  [menu addItemWithTitle:@"Item1" action:nil keyEquivalent:@""];
  _DETestSearchHandler *handler = [_DETestSearchHandler new];
  DEMenuSearchManager *manager = [[DEMenuSearchManager alloc] initWithMenu:menu
                                                               placeholder:@"Find"
                                                             searchHandler:handler];
  (void)manager;

  // Act - call menuWillOpen through the proxy delegate
  [menu.delegate menuWillOpen:menu];

  // Assert - search field was injected, proving the proxy forwarded to the search manager
  XCTAssertEqual(
    menu.itemArray.count, 2u, @"Proxy should forward menuWillOpen to search manager which injects search field");
  XCTAssertNotNil(menu.itemArray[0].view, @"First item should be the search field view");
}

- (void)testInit_PreservesExistingDelegate
{
  // Arrange
  NSMenu *menu = [[NSMenu alloc] initWithTitle:@"TestWithDelegate"];
  [menu addItemWithTitle:@"Item1" action:nil keyEquivalent:@""];
  _DETestMenuDelegate *originalDelegate = [_DETestMenuDelegate new];
  menu.delegate = originalDelegate;

  // Act
  _DETestSearchHandler *handler = [_DETestSearchHandler new];
  DEMenuSearchManager *manager = [[DEMenuSearchManager alloc] initWithMenu:menu
                                                               placeholder:@"Search"
                                                             searchHandler:handler];
  (void)manager; // Silence unused variable warning

  [menu.delegate menuWillOpen:menu];
  [menu.delegate menuDidClose:menu];

  // Assert
  XCTAssertTrue(originalDelegate.menuWillOpenCalled, @"Original delegate's menuWillOpen should be called");
  XCTAssertTrue(originalDelegate.menuDidCloseCalled, @"Original delegate's menuDidClose should be called");
}

#pragma mark - Menu Lifecycle Tests

- (void)testMenuWillOpen_InjectsSearchFieldAndShowsAllOriginalItems
{
  // Act
  [_menu.delegate menuWillOpen:_menu];

  // Assert - search field injected at top with all original items following
  XCTAssertEqual(_menu.itemArray.count, 4u, @"Menu should have 4 items (search field + 3 original)");
  XCTAssertNotNil(_menu.itemArray[0].view, @"First item should have a view (search field)");
  XCTAssertEqualObjects(_menu.itemArray[1].title, @"Alpha", @"First original item should be Alpha");
  XCTAssertEqualObjects(_menu.itemArray[2].title, @"Beta", @"Second original item should be Beta");
  XCTAssertEqualObjects(_menu.itemArray[3].title, @"Gamma", @"Third original item should be Gamma");
}

- (void)testMenuWillOpen_ThenClose_RestoresOriginalItems
{
  // Arrange
  NSUInteger originalCount = _menu.itemArray.count;
  XCTAssertEqual(originalCount, 3u, @"Should start with 3 items");

  // Act
  [_menu.delegate menuWillOpen:_menu];
  [_menu.delegate menuDidClose:_menu];

  // Assert
  XCTAssertEqual(_menu.itemArray.count, originalCount, @"Should restore original item count");
  XCTAssertEqualObjects(_menu.itemArray[0].title, @"Alpha", @"First item should be Alpha");
  XCTAssertEqualObjects(_menu.itemArray[1].title, @"Beta", @"Second item should be Beta");
  XCTAssertEqualObjects(_menu.itemArray[2].title, @"Gamma", @"Third item should be Gamma");
}

- (void)testMenuWillOpen_ResetsSearchField
{
  // Act
  [_menu.delegate menuWillOpen:_menu];

  // Assert
  NSView *searchView = _menu.itemArray[0].view;
  XCTAssertNotNil(searchView, @"Search view should exist");
  NSView *firstSubview = searchView.subviews.firstObject;
  XCTAssertTrue([firstSubview isKindOfClass:[NSTextField class]], @"First subview should be an NSTextField");
  NSTextField *textField = (NSTextField *)firstSubview; // NOLINT(facebook-objc-unsafe-type-casts)
  XCTAssertNotNil(textField, @"Text field should exist in search view");
  XCTAssertEqualObjects(textField.stringValue, @"", @"Search field should be empty on open");
}

- (void)testMenuDidClose_RemovesSearchFieldView
{
  // Act
  [_menu.delegate menuWillOpen:_menu];
  [_menu.delegate menuDidClose:_menu];

  // Assert
  for (NSMenuItem *item in _menu.itemArray) {
    XCTAssertNil(item.view, @"Menu items should not have views after close");
  }
}

- (void)testMenuDidClose_CalledWithoutOpen_PreservesOriginalItems
{
  // Arrange
  NSUInteger originalCount = _menu.itemArray.count;

  // Act
  [_menu.delegate menuDidClose:_menu];

  // Assert - items should be preserved (the original 3 items)
  XCTAssertEqual(_menu.itemArray.count, originalCount, @"Item count should be preserved when closing without opening");
  XCTAssertEqualObjects(_menu.itemArray[0].title, @"Alpha", @"First item should still be Alpha");
}

- (void)testSearchHandler_NotCalledForEmptySearch
{
  // Arrange
  __block BOOL handlerCalled = NO;
  _searchHandler.filterBlock = ^NSArray<NSMenuItem *> *(NSArray<NSMenuItem *> *items, NSString *search)
  {
    handlerCalled = YES;
    return @[];
  };

  // Act
  [_menu.delegate menuWillOpen:_menu];

  // Assert
  XCTAssertFalse(handlerCalled, @"Search handler should not be called for empty search");
}

- (void)testMultipleOpenClose_MaintainsCorrectState
{
  // Act - first cycle
  [_menu.delegate menuWillOpen:_menu];
  [_menu.delegate menuDidClose:_menu];

  // Act - second cycle
  [_menu.delegate menuWillOpen:_menu];
  [_menu.delegate menuDidClose:_menu];

  // Assert
  XCTAssertEqual(_menu.itemArray.count, 3u, @"Should have 3 items after multiple cycles");
  XCTAssertEqualObjects(_menu.itemArray[0].title, @"Alpha", @"First item should be Alpha");
  XCTAssertEqualObjects(_menu.itemArray[1].title, @"Beta", @"Second item should be Beta");
  XCTAssertEqualObjects(_menu.itemArray[2].title, @"Gamma", @"Third item should be Gamma");
}

@end
