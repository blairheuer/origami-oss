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

#import "DEInspectorAutocompletePanel.h"

#import <ViewUtils/DEGraphicsUtils.h>

static CGFloat const kDEPopupMinimumWidth = 150;

@interface DEInspectorAutocompletePanel ()
// This just allows us to use self.contentView to call methods on the popup view
@property (nullable, strong) DEInspectorAutocompletePopupView *contentView;
@property (nonatomic, weak) id<DEInspectorAutocompletePanelDelegate> autocompleteDelegate;
@end

@implementation DEInspectorAutocompletePanel {
  __weak NSView *_presentingView;
  NSTrackingArea *_trackingArea;
  NSUInteger _potentialClickIndex;
}

@dynamic contentView;

+ (instancetype)panelWithAutocompleteOptions:(const std::vector<DEInspectorAutocompleteOption> &)options
                              presentingView:(NSView *)presentingView
                                    delegate:(id<DEInspectorAutocompletePanelDelegate>)delegate
{
  DEInspectorAutocompletePanel *panel = [[self alloc] initWithContentRect:CGRectZero
                                                                styleMask:NSWindowStyleMaskClosable
                                                                  backing:NSBackingStoreBuffered
                                                                    defer:NO];
  if (!panel) {
    return nil;
  }

  // Set our delegate and presenting view
  panel.autocompleteDelegate = delegate;
  panel->_presentingView = presentingView;

  // Set up our panel appearance
  panel.hasShadow = YES;
  panel.backgroundColor = [NSColor clearColor];
  panel.becomesKeyOnlyIfNeeded = YES;
  panel.level = NSPopUpMenuWindowLevel;

  // Set up our content view
  panel.contentView = [[DEInspectorAutocompletePopupView alloc] initWithFrame:CGRectZero options:options];
  panel.contentView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;

  return panel;
}

- (NSUInteger)selectedIndex
{
  return self.contentView.selectedIndex;
}

- (void)selectAndPresentAutocompleteOptionAtIndex:(NSUInteger)index
{
  [self.contentView selectItemAtIndex:index];
  [self present];
}

- (void)deselectAllOptions
{
  [self.contentView selectItemAtIndex:NSNotFound];
}

- (void)present
{
  if (self.visible || _presentingView.window == nil) {
    return;
  }

  // Notify our delegate
  [self.autocompleteDelegate autocompletePanelWillAppear:self];

  // Set up notifications for when our parent window resizes. In this case we will need to re-calculate our popover position
  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(parentWindowResized:)
                                               name:NSWindowDidResizeNotification
                                             object:_presentingView.window];

  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(windowDidChangeScreen:)
                                               name:NSWindowDidChangeScreenNotification
                                             object:_presentingView.window];

  // Calculate our position in Screen coordinates and present!
  [self _positionPopoverUnderneathPresentingView];
  [_presentingView.window addChildWindow:self ordered:NSWindowAbove];
  [self _addTrackingArea];
}

- (void)dismiss
{
  [[NSNotificationCenter defaultCenter] removeObserver:self];
  [self orderOut:nil];
  [self.parentWindow removeChildWindow:self];
  [self.autocompleteDelegate autocompletePanelDidClose:self];
  [self _removeTrackingArea];
}

- (BOOL)handleCommandWithSelector:(SEL)selector
{
  // Only process events if we are visible
  if (!self.visible) {
    return NO;
  }

  if (selector == @selector(moveUp:)) {
    // Select previous item
    [self.contentView selectPreviousItem];
    return YES;
  } else if (selector == @selector(moveDown:)) {
    // Select next item
    [self.contentView selectNextItem];
    return YES;
  } else if (selector == @selector(cancelOperation:)) {
    // Close the popover
    [self dismiss];
    return YES;
  } else if (selector == @selector(insertNewline:) || selector == @selector(insertTab:)) {
    if (self.contentView.selectedIndex != NSNotFound) {
      [self.autocompleteDelegate autocompletePanel:self
                didSelectAutocompleteOptionAtIndex:self.contentView.selectedIndex
                                      withSelector:selector];
    } else {
      [self.autocompleteDelegate autocompletePanelWasClosedWithoutSelectedOption:self withSelector:selector];
    }
    [self dismiss];

    if (selector == @selector(insertTab:)) {
      [self.autocompleteDelegate autocompletePanelDidTab:self];
    }
    return YES;
  }

  // We didn't handle this command
  return NO;
}

#pragma mark - Mouse Events

- (void)_addTrackingArea
{
  [self _removeTrackingArea];
  NSTrackingAreaOptions options = (NSTrackingActiveAlways | NSTrackingInVisibleRect | NSTrackingMouseMoved);
  _trackingArea = [[NSTrackingArea alloc] initWithRect:self.contentView.bounds options:options owner:self userInfo:nil];
  [self.contentView addTrackingArea:_trackingArea];
}

- (void)_removeTrackingArea
{
  if (_trackingArea) {
    [self.contentView removeTrackingArea:_trackingArea];
    _trackingArea = nil;
  }
}

- (void)mouseMoved:(NSEvent *)event
{
  // Work out what the index of the current mouse position is and select that option
  NSUInteger indexToSelect = [self _indexOfItemWithMouseEvent:event];
  if (indexToSelect != NSNotFound) {
    [self.contentView selectItemAtIndex:indexToSelect];
  }
}

- (void)mouseDown:(NSEvent *)event
{
  // Keep track of the potential index and if we mouse up over the same index we select it
  _potentialClickIndex = [self _indexOfItemWithMouseEvent:event];
}

- (void)mouseUp:(NSEvent *)event
{
  NSUInteger clickedIndex = [self _indexOfItemWithMouseEvent:event];
  if (clickedIndex != NSNotFound && clickedIndex == _potentialClickIndex) {
    // Select this item
    [self.autocompleteDelegate autocompletePanel:self didSelectAutocompleteOptionAtIndex:clickedIndex withSelector:nil];
    _potentialClickIndex = NSNotFound;
  }
}

- (NSUInteger)_indexOfItemWithMouseEvent:(NSEvent *)event
{
  // First convert to window coordinates
  NSPoint windowLocation = event.locationInWindow;
  // Flip the origin
  windowLocation.y = self.contentView.bounds.size.height - windowLocation.y;

  // Ask our content view what the index should be
  return [self.contentView indexOfItemAtPosition:windowLocation];
}

- (NSRect)constrainFrameRect:(NSRect)frameRect toScreen:(NSScreen *)screen
{
  // Screen is often nil when this is called so only constrain when we get a valid screen
  if (!screen) {
    return frameRect;
  }

  CGRect screenBounds = screen.frame;
  CGPoint origin = originOfPopupWindow(_presentingView, frameRect.size);
  // Taken from NSMenu when it moves to not be offscreen
  const CGFloat padding = 6.f;
  if ((origin.x + CGRectGetWidth(frameRect)) > (CGRectGetMaxX(screenBounds) - padding)) {
    origin.x = CGRectGetMaxX(screenBounds) - (CGRectGetWidth(frameRect) + padding);
  }
  return (CGRect) {origin, frameRect.size};
}

#pragma mark - Window Notifications

- (void)parentWindowResized:(NSNotification *)notification
{
  [self _positionPopoverUnderneathPresentingView];
}

- (void)windowDidChangeScreen:(NSNotification *)notification
{
  [self.contentView setNeedsLayout];
}

#pragma mark - Helpers

NS_INLINE CGPoint originOfPopupWindow(NSView *presentingView, CGSize windowSize)
{
  // Convert our position to screen coordinates
  CGRect frameInWindow = [presentingView convertRect:presentingView.bounds toView:nil];
  CGPoint origin = [presentingView.window convertRectToScreen:frameInWindow].origin;
  origin.y -= (windowSize.height + 8);
  return origin;
}

- (void)_positionPopoverUnderneathPresentingView
{
  // Calculate our position in Screen coordinates and present!
  CGSize windowSize = [self.contentView sizeThatFits:CGSizeMake(CGFLOAT_MAX, CGFLOAT_MAX)];
  windowSize.width = MAX(windowSize.width, kDEPopupMinimumWidth);

  CGRect frame = {originOfPopupWindow(_presentingView, windowSize), windowSize};
  [self setFrame:[self constrainFrameRect:frame toScreen:_presentingView.window.screen] display:YES];
}

@end
