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

#import "DECanvasView.h"

#import <DEDevice/DEDeviceInfo.h>
#import <DEReportObjC/DEReportObjC.h>
#import <DesktopUIUtils/NSView+DEAdditions.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DELayout.h>
#import <EditorLib/DEModelController.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <EditorUtils/DEScrubbing.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DEComposition.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Renderer/DRRenderer.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/DEHiddenScrollerScrollView.h>
#import <ViewUtils/DEMultiParameterAction.h>
#import <ViewUtils/DESimpleMouseDownGestureRecognizer.h>
#import <pop/POP.h>

#import "DECanvasClipView.h"
#import "DECanvasComponentStyle.h"
#import "DECanvasControlsView.h"
#import "DECanvasLayerManipulationView.h"
#import "DECanvasResponder.h"
#import "DECanvasStateManipulationView.h"
#import "DECanvasStateRenderersView.h"
#import "DECanvasStateTitlesView.h"
#import "NSView+DECanvasAdditions.h"

inline bool operator==(const CGRect &a, const CGRect &b)
{
  return CGRectEqualToRect(a, b);
}

@interface DECanvasView () <DEHiddenScrollerScrollViewDelegate, NSGestureRecognizerDelegate>
@property (atomic, getter=isCenteringScheduled, assign) BOOL scheduleCentering;
@end

@implementation DECanvasView {
  DEHiddenScrollerScrollView *_canvasScrollView;
  DECanvasClipView *_contentView;
  CGFloat _previousMagnification;
  folly::F14FastMap<DEIdentifier, CGRect> _stateFrames;

  CGRect _overlayFrame;
  folly::F14FastMap<DEIdentifier, CGRect> _stateFramesForOverlays;
}

- (instancetype)initWithFrame:(NSRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  self.backgroundColor = [NSColor deWash];
  self.userInteractionEnabled = YES;

  _canvasScrollView = [[DEHiddenScrollerScrollView alloc] initWithFrame:frame];
  _canvasScrollView.scrollerKnobStyle = NSScrollerKnobStyleDark;
  _canvasScrollView.scrollerStyle = NSScrollerStyleOverlay;
  _canvasScrollView.maxMagnification = DECanvasComponentStyle.maxZoomAmount;
  _canvasScrollView.minMagnification = DECanvasComponentStyle.minZoomAmount;
  _canvasScrollView.allowsMagnification = YES;
  _canvasScrollView.hasVerticalScroller = YES;
  _canvasScrollView.hasHorizontalScroller = YES;
  _canvasScrollView.usesPredominantAxisScrolling = NO;
  _canvasScrollView.delegate = self;
  [NSNotificationCenter.defaultCenter addObserver:self
                                         selector:@selector(beginScalingGesture:)
                                             name:NSScrollViewWillStartLiveMagnifyNotification
                                           object:_canvasScrollView];
  [NSNotificationCenter.defaultCenter addObserver:self
                                         selector:@selector(endScalingGesture:)
                                             name:NSScrollViewDidEndLiveMagnifyNotification
                                           object:_canvasScrollView];

  _contentView = [[DECanvasClipView alloc] initWithFrame:CGRectZero];
  _contentView.centersDocumentView = YES;
  _contentView.contentInsets = DEEdgeInsetsMakeWithSameInset(100);
  // Subscribe to scroll offset changes
  _contentView.postsBoundsChangedNotifications = YES;
  [NSNotificationCenter.defaultCenter addObserver:self
                                         selector:@selector(scrollBoundsChanged:)
                                             name:NSViewBoundsDidChangeNotification
                                           object:_contentView];

  _canvasScrollView.contentView = _contentView;

  self.mainScrollView = _canvasScrollView;

  // Set up the UI Layers

  _canvasStateRenderersView = [[DECanvasStateRenderersView alloc]
    initWithFrame:{CGPointZero, maxInfiniteScrollSize(_canvasScrollView.minMagnification)}];
  _canvasScrollView.documentView = _canvasStateRenderersView;

  _canvasStateTitlesView = [[DECanvasStateTitlesView alloc] initWithFrame:CGRectZero];
  [self addSubview:_canvasStateTitlesView];

  _canvasLayerManipulationView = [[DECanvasLayerManipulationView alloc] initWithFrame:CGRectZero];

  [self addSubview:_canvasLayerManipulationView];
  _canvasStateManipulationView = [[DECanvasStateManipulationView alloc] initWithFrame:CGRectZero];
  [self addSubview:_canvasStateManipulationView];
  _canvasControlsView = [[DECanvasControlsView alloc] initWithFrame:CGRectZero];
  [self addSubview:_canvasControlsView];

  // Add a gesture recognizer to the canvas scroll view so that even when we are zoomed out we can still detect when the mouse
  // is clicked in an empty area of canvas
  DESimpleMouseDownGestureRecognizer *recognizer =
    [[DESimpleMouseDownGestureRecognizer alloc] initWithTarget:self action:@selector(mouseDownInEmptyArea:)];
  recognizer.delegate = self;
  [_canvasScrollView addGestureRecognizer:recognizer];

  // Make sure all the views have zoom level synced on start, so it isn't zero.
  [self _syncZoomLevel];

  return self;
}

- (BOOL)acceptsFirstResponder
{
  return YES;
}

#pragma mark - Canvas State

- (void)setState:(DECanvasStateModel *)state
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_state, state);
  _state = state;
  [self invalidateViewTransform];
}

#pragma mark - Scroll Delegate

- (void)scrollBoundsChanged:(NSNotification *)note
{
  DEReportMustFixIfNot(_contentView == note.object, @"Should be our _contentView sending this notification");

  [self _syncZoomLevel];

  [self setNeedsLayout];
  [_delegate canvasView:self changedScrollBounds:[_contentView bounds]];
}

- (void)_syncZoomLevel
{
  const auto currentMagnification = _canvasScrollView.magnification;
  if (_previousMagnification != currentMagnification) {
    _canvasControlsView.zoomLevel = currentMagnification;
    _canvasStateManipulationView.zoomLevel = currentMagnification;
    _canvasStateRenderersView.zoomLevel = currentMagnification;
    _previousMagnification = currentMagnification;
    _currentZoomLevel = currentMagnification;
  }
}

- (DEView *)scrollDocumentView
{
  return _canvasScrollView.documentView;
}

#pragma mark - Hidden Scroll Delegate

- (BOOL)hiddenScrollerScrollViewDidZoom:(NSEvent *)event
{
  if (event.modifierFlags & NSEventModifierFlagCommand) {
    CGFloat magnificationLevel = self.magnification;
    const BOOL supportsMomentum = (([event momentumPhase] != NSEventPhaseNone) || [event phase] != NSEventPhaseNone);
    CGFloat step = supportsMomentum ? 0.05 : 0.2;

    if (!diamond::math::FloatIsZero(event.scrollingDeltaY)) {
      step = event.scrollingDeltaY < 0 ? step : -step;
      step = _invertedZoomDirection ? -step : step;
      magnificationLevel *= (1. + step);
    }

    CGPoint startingPoint = [self pointInViewCoordinates:[event locationInWindow]];
    NSPoint pointInContentView = [self pointInContentCoordinates:startingPoint];
    [_canvasScrollView setMagnification:magnificationLevel centeredAtPoint:pointInContentView];
    return YES;
  }
  return NO;
}

#pragma mark - Scaling

- (CGFloat)magnification
{
  return _canvasScrollView.magnification;
}

- (void)setMagnification:(CGFloat)magnification
{
  _canvasScrollView.animator.magnification = magnification;
  _currentZoomLevel = magnification;
}

- (void)_zoomAction:(CGFloat)magnificationLevel
{
  if (DEPreferences.zoomInForSelection) {
    // If preference zoom in on selection is active, then center the current selection (in case there's any) before updating the magnification level.
    CGRect centerRect = [self.delegate boundingRectFromSelectedPatches];
    if (!CGRectIsNull(centerRect)) {
      [self centerRect:centerRect animated:NO];
    }
  }

  self.magnification = constrainMagnificationLevel(
    magnificationLevel, _canvasScrollView.minMagnification, _canvasScrollView.maxMagnification);
}

- (IBAction)zoomIn:(id)sender
{
  [self _zoomAction:2.0 * self.magnification];
}

- (IBAction)zoomOut:(id)sender
{
  [self _zoomAction:0.5 * self.magnification];
}

- (IBAction)zoom100:(id)sender
{
  [self _zoomAction:1.0];
}

- (void)beginScalingGesture:(NSNotification *)note
{
  _canvasStateRenderersView.isLiveZooming = YES;
}

- (void)endScalingGesture:(NSNotification *)note
{
  _canvasStateRenderersView.isLiveZooming = NO;
}

#pragma mark - Components

- (id)targetForAction:(SEL)action withSender:(id)sender
{
  id r = [super targetForAction:action withSender:sender];
  if (!r) {
    return [(NSResponder *)self.delegate targetForAction:action withSender:sender];
  } else {
    return r;
  }
}

- (void)invalidateViewTransform
{
  [self setNeedsLayout];
}

#pragma mark - Idle/Pause

- (void)setPaused:(BOOL)paused
{
  DSetterReturnIfSameValue(_paused, paused);
  _paused = paused;
  [self invalidateOffscreenRenderers];
}

#pragma mark - Gesture Events

- (BOOL)gestureRecognizer:(NSGestureRecognizer *)gestureRecognizer shouldAttemptToRecognizeWithEvent:(NSEvent *)event
{
  return [self canvasGestureIsValidForEvent:event];
}

- (void)mouseDownInEmptyArea:(NSGestureRecognizer *)gesture
{
  [self.delegate canvasView:self mouseDownInEmptyArea:gesture];
}

#pragma mark - Layout

- (void)recalculateViewTransform
{
  // Grab the renderer for the current state, but if that doesn't work for some reason,
  // try to fallback to the active renderer according to our delegate.
  DRRenderer *const primaryRenderer = [self rendererForStateID:_state.stateID] ?: self.delegate.activeRenderer;

  // Recalculate transform
  const CGAffineTransform transform = primaryRenderer
    ? [primaryRenderer.outputView affineTransformToView:_canvasLayerManipulationView]
    : CGAffineTransformIdentity;

  _canvasLayerManipulationView.transformFromContent = transform;
  [self.delegate canvasView:self recalculatedTransformFromContent:transform];
}

- (void)dispatchScheduledMethods
{
  if (self.isCenteringScheduled) {
    // Set both flags to know, If for whatever reason there was a pending scrolling, this needs to be overrided by the centering.
    self.scheduleCentering = NO;
    [self centerAndFitCanvas];
  }
}

- (void)recalculateOverlayCanvasStateFrames
{
  // Adjust frames into the overlay coordinates
  auto frames = _stateFrames;
  std::for_each(frames.begin(), frames.end(), [&](std::pair<const DEIdentifier, CGRect> &p) {
    p.second = [_canvasScrollView.documentView convertRect:p.second toView:_canvasStateManipulationView];
  });
  _stateFramesForOverlays = std::move(frames);

  _canvasStateManipulationView.canvasStateFrames = _stateFramesForOverlays;
  _canvasStateTitlesView.canvasStateFrames = _stateFramesForOverlays;

  // After we have frames rendered, check if you have any pending methods that depended on this, and fire them.
  [self dispatchScheduledMethods];
}

- (void)setStateFrames:(const folly::F14FastMap<DEIdentifier, CGRect> &)stateFrames
{
  if (_stateFrames == stateFrames) {
    return;
  }

  _stateFrames = stateFrames;

  _canvasStateRenderersView.canvasStateFrames = _stateFrames;

  [self recalculateOverlayCanvasStateFrames];
}

- (void)invalidateOffscreenRenderers
{
  for (auto p : _stateFramesForOverlays) {
    const DEIdentifier rendererStateID = p.first;
    auto *const renderer = [self rendererForStateID:rendererStateID];

    if (_paused) {
      // Always pause all renderers if we are paused
      renderer.paused = YES;
      continue;
    }

    // We pause any Renderer that is offscreen. Note that this doesn't necessarily pause the Evaluator, which might have other Renderers attached.
    // For example, whichever Evaluator is being observed to show values in the patch graph has a DEValueObservingRenderer keeping it running.
    const BOOL isOffscreen =
      !CGRectIntersectsRect(p.second, _overlayFrame) || renderer.outputView.isHiddenOrHasHiddenAncestor;
    renderer.paused = isOffscreen;
  }
}

- (DRRenderer *)rendererForStateID:(DEIdentifier)stateID
{
  return [_canvasStateRenderersView rendererForStateID:stateID];
}

- (void)layout
{
  CGRect bounds = self.bounds;
  CGFloat adjustment = 52; // Maybe this is the height of the toolbar?
  if (@available(macOS 26.0, *)) {
    adjustment = self.safeAreaInsets.top;
  }
  bounds.origin = CGPointMake(bounds.origin.x, bounds.origin.y + adjustment);
  bounds.size = CGSizeMake(bounds.size.width, std::max(bounds.size.height - adjustment, 0.));

  // Account for title bar content inset
  CGRect visibleRect = [self visibleRectInWindowForRect:bounds];
  // TODO: This code is meant to help identify whether this is still happening
  // after the std::max() call was added above.
  if (CGRectHasNaNs(visibleRect)) {
    DEReportMustFix(@"Visible rect for canvas has invalid origin or size: %@", NSStringFromRect(visibleRect));
    visibleRect = CGRectKillNaNs(visibleRect);
  }
  _overlayFrame = visibleRect;

  _canvasLayerManipulationView.frame = _overlayFrame;
  _canvasControlsView.frame = _overlayFrame;
  _canvasStateManipulationView.frame = _overlayFrame;
  _canvasStateTitlesView.frame = _overlayFrame;

  // Whenever we scroll, we have to take that into account for the overlay components
  [self recalculateViewTransform];
  [self invalidateOffscreenRenderers];

  _canvasScrollView.frame = bounds;

  [super layout];

  // After the layout is done, check if there's any pending scheduled method.
  [self dispatchScheduledMethods];
}

- (void)setHidden:(BOOL)hidden
{
  BOOL wasHidden = self.hidden;
  [super setHidden:hidden];
  if (wasHidden != self.hidden) {
    [self invalidateOffscreenRenderers];
  }
}

#pragma mark - Center Canvas

static CGRect _stateFramesBoundingBox(const folly::F14FastMap<DEIdentifier, CGRect> &stateFrames)
{
  CGFloat minX = CGFLOAT_MAX;
  CGFloat maxX = CGFLOAT_MIN;
  CGFloat minY = CGFLOAT_MAX;
  CGFloat maxY = CGFLOAT_MIN;
  for (auto const &p : stateFrames) {
    CGFloat tmpX = p.second.size.width + p.second.origin.x;
    if (tmpX > maxX) {
      maxX = tmpX;
    }
    CGFloat tmpY = p.second.size.height + p.second.origin.y;
    if (tmpY > maxY) {
      maxY = tmpY;
    }
    if (p.second.origin.x < minX) {
      minX = p.second.origin.x;
    }
    if (p.second.origin.y < minY) {
      minY = p.second.origin.y;
    }
  }
  return CGRectMake(minX, minY, maxX - minX, maxY - minY);
}

- (void)_fitCanvas
{
  // Adjust the scale factor if the bounding box for canvas would extend beyond the view.
  const CGRect boundingBox = _stateFramesBoundingBox(_stateFrames);

  CGFloat additionalScaleFactor = 1;
  if ((boundingBox.size.width * additionalScaleFactor) > _canvasScrollView.contentSize.width) {
    additionalScaleFactor *= _canvasScrollView.contentSize.width / boundingBox.size.width;
  }
  if ((boundingBox.size.height * additionalScaleFactor) > _canvasScrollView.contentSize.height) {
    additionalScaleFactor *= _canvasScrollView.contentSize.height / boundingBox.size.height;
  }
  additionalScaleFactor *= 0.9; // Let's give a little extra room for titles and such
  _canvasScrollView.magnification *= additionalScaleFactor;
}

- (void)_centerCanvas
{
  const CGSize mainSize = _canvasScrollView.contentSize;
  const CGRect boundingBox = _stateFramesBoundingBox(_stateFrames);

  const CGFloat toolbarHeight = DECanvasComponentStyle.canvasToolbarHeight;
  NSPoint scrollToPoint = NSZeroPoint;
  scrollToPoint.x = boundingBox.origin.x - (mainSize.width - boundingBox.size.width) / 2.0;
  scrollToPoint.y =
    boundingBox.origin.y - toolbarHeight - ((mainSize.height - toolbarHeight) - boundingBox.size.height) / 2.0;
  [[_canvasScrollView documentView] scrollPoint:scrollToPoint];
}

- (void)centerAndFitCanvas
{
  // If we already have some frames and the view has been sized, then we can proceed
  // immediately to do the centering.
  // Otherwise we need to wait for some internals to finish such as the initial layout.
  // Then we just need to schedule this centering after we have frames on recalculateRenderFrames...
  if (!_stateFrames.empty() && _canvasScrollView.contentSize.width > 0 && _canvasScrollView.contentSize.height > 0) {
    [self _centerCanvas];
    [self _fitCanvas];
  } else {
    self.scheduleCentering = YES;
  }
}

- (void)offsetScrollPosition:(CGPoint)offset
{
  CGRect visibleRect = _canvasScrollView.documentVisibleRect;
  [_canvasScrollView.documentView scrollPoint:visibleRect.origin - offset];
}

- (BOOL)resignFirstResponder
{
  BOOL resigned = [super resignFirstResponder];
  if (resigned) {
    [_delegate canvasViewDidResignFirstResponder:self];
  }
  return resigned;
}

@end
