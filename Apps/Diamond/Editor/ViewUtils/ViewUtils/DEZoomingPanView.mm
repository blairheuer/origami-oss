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

#import "DEZoomingPanView.h"

#import <QuartzCore/QuartzCore.h>

#import <Utils/DSetterDefines.h>

#import "DEDottedDecoratorView.h"
#import "DEInfiniteClipView.h"
#import "DEPanUtils.h"
#import "DEZoomSelectionUtils.h"

@interface DEZoomingPanView () <DEPanUtilsDelegate, DEZoomToSelectionUtilsDelegate>
@end

@implementation DEZoomingPanView {
  DEDottedDecoratorView *_zoomView;
  DEPanUtils *_panObject;
  DEZoomSelectionUtils *_zoomObject;
}

#pragma mark - Initializer

- (void)_createUtils
{
  _panObject = [[DEPanUtils alloc] initWithDelegate:self];
  _zoomObject = [[DEZoomSelectionUtils alloc] initWithDelegate:self];
}

- (void)_initializeDottedView
{
  _zoomView = [[DEDottedDecoratorView alloc] initWithFrame:NSZeroRect];
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  [self _createUtils];
  [self _initializeDottedView];

  return self;
}

- (BOOL)isPanningOrZooming
{
  return (self.isPanning || self.isZoomToSelection);
}

- (BOOL)isPanning
{
  return _panObject.isPanning;
}

- (BOOL)isZoomToSelection
{
  return _zoomObject.isZoomToSelection;
}

- (void)_restoreCursorRects
{
  [[self window] enableCursorRects];
  [[self window] resetCursorRects];
}

- (void)_disableCursorRects
{
  [[self window] disableCursorRects];
}

#pragma mark - First Responder

- (BOOL)resignFirstResponder
{
  BOOL resigned = [super resignFirstResponder];
  if (resigned) {
    // Whenever we resign first responder, we need to reset our pan and zoom objects, as they may
    // get stuck in a weird state not getting the mouse/key up events anymore.
    [_panObject reset];
    [_zoomObject reset];
  }
  return resigned;
}

#pragma mark - Events

- (void)keyDown:(NSEvent *)event
{
  if (_mainScrollView) {
    if ([_panObject processKeyDownEvent:event]) {
      return;
    }
    if ([_zoomObject processKeyDownEvent:event]) {
      return;
    }
  }
  [super keyDown:event];
}

- (void)keyUp:(NSEvent *)event
{
  if ([_panObject processKeyUpEvent:event]) {
    return;
  }
  if ([_zoomObject processKeyUpEvent:event]) {
    return;
  }
  [super keyUp:event];
}

- (void)mouseDown:(NSEvent *)event
{
  if ([_panObject processMouseDownEvent:event]) {
    return;
  }
  if ([_zoomObject processMouseDownEvent:event]) {
    return;
  }
  [super mouseDown:event];
}

- (void)mouseUp:(NSEvent *)event
{
  if ([_panObject processMouseUpEvent:event]) {
    return;
  }
  if ([_zoomObject processMouseUpEvent:event]) {
    return;
  }
  [super mouseUp:event];
}

- (void)mouseDragged:(NSEvent *)event
{
  if ([_panObject processMouseDraggedEvent:event]) {
    return;
  }
  if ([_zoomObject processMouseDraggedEvent:event]) {
    return;
  }
  [super mouseDragged:event];
}

- (void)otherMouseDown:(NSEvent *)event
{
  if (_mainScrollView) {
    if ([_panObject processOtherMouseDownEvent:event]) {
      return;
    }
  }
  [super otherMouseDown:event];
}

- (void)otherMouseUp:(NSEvent *)event
{
  if ([_panObject processOtherMouseUpEvent:event]) {
    return;
  }
  [super otherMouseUp:event];
}

- (void)otherMouseDragged:(NSEvent *)event
{
  if ([_panObject processOtherMouseDraggedEvent:event]) {
    return;
  }
  [super otherMouseDragged:event];
}

#pragma mark - Pan Utils Delegate

- (CGRect)visibleRect
{
  return [_mainScrollView.contentView documentVisibleRect];
}

- (CGFloat)zoomLevel
{
  return _mainScrollView.magnification;
}

- (void)panToPoint:(CGPoint)panOffset
{
  [_mainScrollView.documentView scrollPoint:panOffset];
}

- (void)viewWillStartPan
{
  [self _disableCursorRects];
}

- (void)viewDidEndPan
{
  [self _restoreCursorRects];
}

- (void)viewDidCancelPan
{
  [self _restoreCursorRects];
}

#pragma mark - Zoom Utils Delegate

- (CGPoint)pointInViewCoordinates:(CGPoint)point
{
  return [self convertPoint:point fromView:nil];
}

- (CGPoint)pointInContentCoordinates:(CGPoint)point
{
  return [_mainScrollView.contentView convertPoint:point fromView:self];
}

- (CGRect)rectInDocumentCoordinates:(CGRect)rect
{
  return [_mainScrollView.documentView convertRect:rect fromView:self];
}

- (void)zoomToSelection:(CGRect)selectionRect
{
  NSClipView *clipView = _mainScrollView.contentView;
  CGRect rect = [_mainScrollView.documentView convertRect:selectionRect toView:clipView];
  [_mainScrollView.animator magnifyToFitRect:rect];
}

- (void)zoomToPoint:(CGPoint)point magnification:(CGFloat)magnification
{
  CGFloat magnificationLevel =
    constrainMagnificationLevel(magnification, _mainScrollView.minMagnification, _mainScrollView.maxMagnification);
  [_mainScrollView.animator setMagnification:magnificationLevel centeredAtPoint:point];
}

- (void)viewWillStartZoomToSelection
{
  _zoomView.frame = NSZeroRect;
  [self _disableCursorRects];
}

- (void)viewDidEndZoomToSelection
{
  _zoomView.frame = NSZeroRect;
  [self _restoreCursorRects];
}

- (void)viewDidCancelZoomToSelection
{
  _zoomView.frame = NSZeroRect;
  [self _restoreCursorRects];
}

- (void)viewHasUpdatedSelectionRect:(CGRect)rect
{
  _zoomView.frame = rect;
}

#pragma mark - Utilities

- (void)setMainScrollView:(NSScrollView *)mainScrollView
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_mainScrollView,
                                                                                        mainScrollView);
  if (nil == mainScrollView) {
    [_mainScrollView removeFromSuperview];
    _mainScrollView = nil;
  } else {
    // When adding the scrollView, make sure to reorder the dotted decorator view at the top.
    _mainScrollView = mainScrollView;
    [_zoomView removeFromSuperview];
    [self addSubview:mainScrollView];
    [self addSubview:_zoomView];
  }
}

- (void)centerRect:(CGRect)rect animated:(BOOL)animated
{
  CGFloat W = _mainScrollView.contentView.documentVisibleRect.size.width;
  CGFloat H = _mainScrollView.contentView.documentVisibleRect.size.height;

  CGFloat w = rect.size.width;
  CGFloat h = rect.size.height;

  CGFloat x = rect.origin.x;
  CGFloat y = rect.origin.y;

  CGFloat Sx = x - (W / 2. - w / 2.);
  CGFloat Sy = y - (H / 2. - h / 2.);

  if (animated) {
    NSClipView *clipView = _mainScrollView.contentView;
    NSScrollView *scrollView = _mainScrollView;
    [NSAnimationContext
      runAnimationGroup:^(NSAnimationContext *context) {
        context.duration = 0.25;
        context.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
        // We need to ensure we convert the point to the clipView
        [clipView.animator setBoundsOrigin:[scrollView.documentView convertPoint: {Sx, Sy} toView:clipView]];
      }
      completionHandler:nil];
  } else {
    [_mainScrollView.documentView scrollPoint:{Sx, Sy}];
  }
}

@end
