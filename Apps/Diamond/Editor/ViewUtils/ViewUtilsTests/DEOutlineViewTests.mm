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
#import <ViewUtils/DEOutlineView.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEOutlineViewTestDataSource : NSObject <NSOutlineViewDataSource, DEOutlineViewDelegate>
@end

@implementation DEOutlineViewTestDataSource

- (NSInteger)outlineView:(NSOutlineView *)outlineView numberOfChildrenOfItem:(nullable id)item
{
  return item == nil ? 3 : 0;
}

- (id)outlineView:(NSOutlineView *)outlineView child:(NSInteger)index ofItem:(nullable id)item
{
  return @(index);
}

- (BOOL)outlineView:(NSOutlineView *)outlineView isItemExpandable:(id)item
{
  return NO;
}

- (nullable NSView *)outlineView:(NSOutlineView *)outlineView
              viewForTableColumn:(nullable NSTableColumn *)tableColumn
                            item:(id)item
{
  return [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 200, outlineView.rowHeight)];
}

@end

@interface DEOutlineViewTests : XCTestCase
@end

@implementation DEOutlineViewTests {
  NSWindow *_window;
  DEOutlineView *_outlineView;
  DEOutlineViewTestDataSource *_dataSource;
}

- (void)setUp
{
  [super setUp];

  [NSApplication sharedApplication];

  _window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 200, 200)
                                        styleMask:NSWindowStyleMaskBorderless
                                          backing:NSBackingStoreBuffered
                                            defer:NO];
  _window.releasedWhenClosed = NO;
  _outlineView = [[DEOutlineView alloc] initWithFrame:_window.contentView.bounds];
  _outlineView.selectsRowsOnMouseDown = YES;
  _outlineView.allowsMultipleSelection = YES;
  _outlineView.rowHeight = 28;

  NSTableColumn *column = [[NSTableColumn alloc] initWithIdentifier:@"column"];
  [_outlineView addTableColumn:column];
  _outlineView.outlineTableColumn = column;

  _dataSource = [DEOutlineViewTestDataSource new];
  _outlineView.dataSource = _dataSource;
  _outlineView.delegate = _dataSource;
  _window.contentView = _outlineView;
  [_outlineView reloadData];
  [_outlineView layoutSubtreeIfNeeded];
  [_window makeKeyAndOrderFront:nil];
}

- (void)tearDown
{
  [_window orderOut:nil];
  [_window close];
  _dataSource = nil;
  _outlineView = nil;
  _window = nil;
  [super tearDown];
}

- (NSEvent *)_mouseEventWithType:(NSEventType)type point:(NSPoint)point timestamp:(NSTimeInterval)timestamp
{
  point = [_outlineView convertPoint:point toView:nil];
  NSEvent *_Nullable event = [NSEvent mouseEventWithType:type
                                                location:point
                                           modifierFlags:0
                                               timestamp:timestamp
                                            windowNumber:_window.windowNumber
                                                 context:nil
                                             eventNumber:0
                                              clickCount:1
                                                pressure:type == NSEventTypeLeftMouseUp ? 0 : 1];
  NSCAssert(event != nil, @"Failed to create mouse event");
  return event;
}

- (void)testUnmodifiedPressDoesNotExtendSelectionAcrossRowBoundaryBeforeDragBegins
{
  NSRect firstRow = [_outlineView rectOfRow:0];
  NSRect secondRow = [_outlineView rectOfRow:1];
  NSEvent *mouseDown = [self _mouseEventWithType:NSEventTypeLeftMouseDown
                                           point:NSMakePoint(20, NSMaxY(firstRow) - 1)
                                       timestamp:1];
  NSEvent *mouseDragged = [self _mouseEventWithType:NSEventTypeLeftMouseDragged
                                              point:NSMakePoint(20, NSMinY(secondRow) + 1)
                                          timestamp:1.01];
  NSEvent *mouseUp = [self _mouseEventWithType:NSEventTypeLeftMouseUp
                                         point:NSMakePoint(20, NSMinY(secondRow) + 1)
                                     timestamp:1.02];
  [NSApp postEvent:mouseUp atStart:YES];
  [NSApp postEvent:mouseDragged atStart:YES];

  [_outlineView mouseDown:mouseDown];

  XCTAssertEqualObjects(_outlineView.selectedRowIndexes, [NSIndexSet indexSetWithIndex:0]);
}

- (void)testUnmodifiedPressOnSoleSelectedRowDoesNotExtendSelectionWhenReleasedOverAnotherRow
{
  [_outlineView selectRowIndexes:[NSIndexSet indexSetWithIndex:0] byExtendingSelection:NO];

  NSRect firstRow = [_outlineView rectOfRow:0];
  NSRect secondRow = [_outlineView rectOfRow:1];
  NSEvent *mouseDown = [self _mouseEventWithType:NSEventTypeLeftMouseDown
                                           point:NSMakePoint(20, NSMaxY(firstRow) - 1)
                                       timestamp:1];
  NSEvent *mouseDragged = [self _mouseEventWithType:NSEventTypeLeftMouseDragged
                                              point:NSMakePoint(20, NSMinY(secondRow) + 1)
                                          timestamp:1.01];
  NSEvent *mouseUp = [self _mouseEventWithType:NSEventTypeLeftMouseUp
                                         point:NSMakePoint(20, NSMinY(secondRow) + 1)
                                     timestamp:1.02];
  [NSApp postEvent:mouseUp atStart:YES];
  [NSApp postEvent:mouseDragged atStart:YES];

  [_outlineView mouseDown:mouseDown];

  XCTAssertEqualObjects(_outlineView.selectedRowIndexes, [NSIndexSet indexSetWithIndex:0]);
}

@end

NS_ASSUME_NONNULL_END
