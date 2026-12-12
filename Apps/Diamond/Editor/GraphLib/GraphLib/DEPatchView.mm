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

#import "DEPatchView.h"

#import <Common/DRCursor.h>
#import <DEReportObjC/DEReportObjC.h>
#import <DebugCore/DebugCore.h>
#import <EditorLib/DEEditorFocus+Helpers.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPanGestureRecognizer.h>
#import <EditorLib/DEPatchGraphRightClickGestureRecognizer.h>
#import <EditorLib/DEPatchViewLayout.h>
#import <EditorLib/DEStyle.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPortModel.h>
#import <OrigamiStyles/DEColor.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEDoubleClickGestureRecognizer.h>
#import <ViewUtils/DEImageView.h>
#import <ViewUtils/DELayerUtils.h>
#import <ViewUtils/DESimpleMouseDownGestureRecognizer.h>
#import <ViewUtils/NSMenu+DelayedPopUp.h>

#import "DEPatchObserver.h"
#import "DEPatchSelectionView.h"

@interface DEPatchView () <NSGestureRecognizerDelegate, NSTextFieldDelegate> {
  BOOL _needsComponentUpdate;
  BOOL _forceOneComponentUpdateEvenOffscreen;

  BOOL _dimmed;
  BOOL _insertionHover;

  // Separate layer so that it can be *outside* the bounds.
  CALayer *_borderLayer;

  // View that is overlayed to dim out the patch when needed.
  DEView *_dimmer;

  NSHashTable<id<DEPatchObserver>> *_observers;
}

/// Whether currently dragging the patch.
@property (nonatomic, readonly, assign) BOOL isDraggingPatch;

@end

@implementation DEPatchView

- (instancetype)initWithPatch:(DEPatchInstance *)patch
                     delegate:(id<DEPatchViewDelegate>)delegate
              modelController:(DEModelController *)modelController
               valueFormatter:(DEValueFormatter *)valueFormatter
              resourceManager:(DEResourceManager *)resourceManager
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }

  self.clipsToBounds = NO; // Some overlays go outside bounds

  [self setupViewsAndLayers];
  _delegate = delegate;
  [self mountPatch:patch];
  _modelController = modelController;
  self.portValuesManager = modelController.portValuesManager;
  self.valueFormatter = valueFormatter;
  self.resourceManager = resourceManager;
  self.wantsMouseMovedEvents = YES;
  self.loopCount = 1;
  [self setNeedsLayout];

  return self;
}

- (void)setupViewsAndLayers
{
  _borderLayer = [CALayer new];
  [_borderLayer de_disableActions];
  _borderLayer.cornerRadius = [DEStyle patchCornerRadius];
  _borderLayer.borderColor = [NSColor separatorColor].CGColor;
  _borderLayer.borderWidth = 0.5;
  [self.layer addSublayer:_borderLayer];

  _selectionView = [[DEPatchSelectionView alloc] initWithFrame:NSZeroRect];
  [self addSubview:_selectionView];

  _backgroundLayer = [CALayer new];
  [_backgroundLayer de_disableActions];
  _backgroundLayer.cornerRadius = [DEStyle patchCornerRadius];
  _backgroundLayer.masksToBounds = YES;
  [self.layer addSublayer:_backgroundLayer];

  // Dimmer should always be the topmost view added to be on top.
  _dimmer = [DEView new];
  _dimmer.userInteractionEnabled = NO;
  _dimmer.wantsLayer = YES;
  _dimmer.layer.cornerRadius = [DEStyle patchCornerRadius];
  _dimmer.layer.zPosition = 1;
  _dimmer.hidden = YES; // Default to off
  [self addSubview:_dimmer];

  self.layer.shadowColor = [NSColor fbeNodeShadow].CGColor;
  self.layer.shadowOffset = [DEStyle patchShadowOffset];
  self.layer.shadowRadius = [DEStyle patchShadowRadius];
  self.layer.shadowOpacity = deColorEnabled() ? 0. : [DEStyle patchShadowOpacity];

  const auto downRecognizer = [[DESimpleMouseDownGestureRecognizer alloc] initWithTarget:self
                                                                                  action:@selector(mouseDownOnPatch:)];
  downRecognizer.delegate = self;
  [self addGestureRecognizer:downRecognizer];

  const auto doubleClickRecognizer = [[DEDoubleClickGestureRecognizer alloc] initWithTarget:self
                                                                                     action:@selector(doubleClick:)];
  doubleClickRecognizer.delegate = self;
  [self addGestureRecognizer:doubleClickRecognizer];

  const auto panRecognizer = [[DEPanGestureRecognizer alloc] initWithTarget:self action:@selector(dragOnPatch:)];
  panRecognizer.delegate = self;
  panRecognizer.beginsOnMouseDown = YES;
  [self addGestureRecognizer:panRecognizer];

  self.wantsMouseMovedEvents = YES;
}

- (NSMenu *)getMenuForRightClick
{
  return [self.delegate menuForPatch:self.patchID];
}

#pragma mark - Mounting

- (void)mountPatch:(DEPatchInstance *)instance
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(self.patch, instance);

  if (!_patch || (instance.identifier != _patch.identifier)) {
    _forceOneComponentUpdateEvenOffscreen = YES;
  } else {
    // Still the same patch. We only need to force a layout if the ports have changed (which is rare)
    if (![_patch.inputs isEqualToArray:instance.inputs] || ![_patch.outputs isEqualToArray:instance.outputs]) {
      _forceOneComponentUpdateEvenOffscreen = YES;
    }
  }
  _patch = instance;
  [self setNeedsReconfiguration];
}

- (DEIdentifier)patchID
{
  return self.patch.identifier;
}

#pragma mark - Image generation

- (NSImage *)imageRepresentation
{
  [self layout];
  NSSize mySize = self.bounds.size;
  NSSize imgSize = NSMakeSize(mySize.width, mySize.height);
  NSBitmapImageRep *bir = [self bitmapImageRepForCachingDisplayInRect:[self bounds]];
  [bir setSize:imgSize];
  [self cacheDisplayInRect:[self bounds] toBitmapImageRep:bir];

  NSImage *image = [[NSImage alloc] initWithSize:imgSize];
  [image addRepresentation:bir];
  return image;
}

- (NSBitmapImageRep *)bitmapImageRepForRect:(CGRect)rect scale:(CGFloat)scale
{
  NSBitmapImageRep *rep =
    [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
                                            pixelsWide:static_cast<NSInteger>(ceil(rect.size.width * scale))
                                            pixelsHigh:static_cast<NSInteger>(ceil(rect.size.height * scale))
                                         bitsPerSample:8
                                       samplesPerPixel:4
                                              hasAlpha:YES
                                              isPlanar:NO
                                        colorSpaceName:NSDeviceRGBColorSpace
                                           bytesPerRow:0
                                          bitsPerPixel:0];
  rep.size = rect.size;
  [self cacheDisplayInRect:rect toBitmapImageRep:rep];
  return rep;
}

#pragma mark - Props

- (void)setFocus:(DEEditorFocus *)focus
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_focus, focus);
  DEEditorFocus *oldFocus = _focus;
  _focus = focus;
  if ([_focus containsPatch:self.patchID] != [oldFocus containsPatch:self.patchID]) {
    [self setNeedsReconfiguration];
  } else if ([self focusShouldReconfigureForOldPort:oldFocus.selectedPort orNewPort:_focus.selectedPort]) {
    [self setNeedsReconfiguration];
  } else if ([_focus editingPatchTitle:self.patchID] != [oldFocus editingPatchTitle:self.patchID]) {
    [self setNeedsReconfiguration];
  }
}

- (BOOL)focusShouldReconfigureForOldPort:(DEIdentifier)oldPort orNewPort:(DEIdentifier)newPort
{
  // Port didn't change. Should not reconfigure.
  if (oldPort == newPort) {
    return NO;
  }
  // Should reconfigure if old or new port is input of this patch
  for (DEPortModel *port in self.patch.inputs) {
    if (port.identifier == oldPort || port.identifier == newPort) {
      return YES;
    }
  }
  // Should reconfigure if old or new port is output of this patch
  for (DEPortModel *port in self.patch.outputs) {
    if (port.identifier == oldPort || port.identifier == newPort) {
      return YES;
    }
  }
  return NO;
}

- (void)setConnectedPorts:(NSSet<NSNumber *> *)connectedPorts
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_connectedPorts,
                                                                                        connectedPorts);
  _connectedPorts = connectedPorts;
  [self setNeedsReconfiguration];
}

- (void)setLoopedPorts:(NSSet<NSNumber *> *)loopedPorts
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_loopedPorts, loopedPorts);
  _loopedPorts = loopedPorts;
  [self setNeedsReconfiguration];
}

- (void)setResourceManager:(DEResourceManager *)resourceManager
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_resourceManager,
                                                                                        resourceManager);
  _resourceManager = resourceManager;
  [self setNeedsReconfiguration];
}

- (void)setValueFormatter:(DEValueFormatter *)valueFormatter
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_valueFormatter,
                                                                                        valueFormatter);
  _valueFormatter = valueFormatter;
  [self setNeedsReconfiguration];
}

- (void)setCurrentContainer:(DEPatchContainer *)currentContainer
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_currentContainer,
                                                                                        currentContainer);
  _currentContainer = currentContainer;
  [self setNeedsReconfiguration];
}

- (void)setSystemLookup:(DESystemLookup *)systemLookup
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_systemLookup, systemLookup);
  _systemLookup = systemLookup;
  [self setNeedsReconfiguration];
}

- (void)setSearchStyle:(enum DEPatchSearchStyle)searchStyle
{
  DSetterReturnIfSameValue(_searchStyle, searchStyle);
  _searchStyle = searchStyle;
  [self setNeedsReconfiguration];
}

- (void)setIsStillBeingInserted:(BOOL)isStillBeingInserted
{
  DSetterReturnIfSameValue(_isStillBeingInserted, isStillBeingInserted);
  _isStillBeingInserted = isStillBeingInserted;
  [self setNeedsReconfiguration];
}

- (void)setIsOrigamiAISelectionMode:(BOOL)isOrigamiAISelectionMode
{
  DSetterReturnIfSameValue(_isOrigamiAISelectionMode, isOrigamiAISelectionMode);
  _isOrigamiAISelectionMode = isOrigamiAISelectionMode;
  [self setNeedsReconfiguration];
}

- (void)setIsOffscreen:(BOOL)isOffscreen
{
  DSetterReturnIfSameValue(_isOffscreen, isOffscreen);
  _isOffscreen = isOffscreen;
  self.hidden = isOffscreen;

  if (!_isOffscreen && _needsComponentUpdate) {
    [self setNeedsLayout];
  }
}

#pragma mark - Reconfigure

- (void)forceOneComponentUpdateEvenOffscreen
{
  _forceOneComponentUpdateEvenOffscreen = YES;
}

- (void)setNeedsReconfiguration
{
  _needsComponentUpdate = YES;

  BOOL isShowing = !self.isOffscreen && !self.isHiddenOrHasHiddenAncestor;
  if (isShowing || _forceOneComponentUpdateEvenOffscreen) {
    [self setNeedsLayout];
  }
}

/*
 This will be called during the view layout pass. Subclasses should override this to update their appearance lazily.
 */
- (void)reconfigureIfNeeded
{
  _forceOneComponentUpdateEvenOffscreen = NO;

  if (!_needsComponentUpdate) {
    return;
  }

  [self reconfigure];

  _needsComponentUpdate = NO;
}

- (void)reconfigure
{
  [_selectionView resizeAndUpdateVisibilityWithFrame:self.bounds
                                      andSearchStyle:self.searchStyle
                                            andFocus:[_focus patchSelected:self.patchID]
                              origamiAISelectionMode:_isOrigamiAISelectionMode];

  // Subclasses should have set the frame for the backgroundLayer already.
  const CGRect frame = self.backgroundLayer.frame;

  const CGFloat inset = -_borderLayer.borderWidth; // Shift outwards by border width.
  _borderLayer.frame = NSInsetRect(frame, inset, inset);

  _dimmer.frame = frame;
}

- (void)layout
{
  BOOL isShowing = !self.isOffscreen && !self.isHiddenOrHasHiddenAncestor;
  if (isShowing || _forceOneComponentUpdateEvenOffscreen) {
    [self reconfigureIfNeeded];
  }

  [super layout];
}

- (BOOL)wantsUpdateLayer
{
  return YES;
}

- (void)updateLayer
{
  [super updateLayer];

  _dimmer.layer.backgroundColor =
    deColorOr([[DEColor backgroundPatchGraph] colorWithAlphaComponent:.4], [NSColor colorWithWhite:0. alpha:.4])
      .CGColor;

  // NOTE: Remove next lines when deColorEnabled() is removed.
  {
    _borderLayer.hidden = !deColorEnabled();
    self.layer.shadowOpacity = deColorEnabled() ? 0. : [DEStyle patchShadowOpacity];
  }
}

- (void)viewDidUnhide
{
  if (_needsComponentUpdate) {
    [self setNeedsLayout];
  }
}

#pragma mark - Colors/Dimmed

- (void)updatePatchColors
{
  // Call setNeedsLayout so patches can update colors in updateLayer.
  [self.layer setNeedsDisplay];
}

- (void)updateDimmed
{
  // Compute dimmed from other state.
  const BOOL dimmed =
    // Dim if being inserted, but not if hovered while inserting.
    (self.isStillBeingInserted && !_insertionHover)
    // Dim if searching and not a matched patch.
    || (self.searchStyle == DEPatchSearchStyleNotMatched);

  DSetterReturnIfSameValue(_dimmed, dimmed);
  _dimmed = dimmed;

  _dimmer.hidden = !_dimmed;
}

#pragma mark - Insertion Events

- (void)updatePatchStateForInsertionHover:(BOOL)hover
{
  DSetterReturnIfSameValue(_insertionHover, hover);
  _insertionHover = hover;
  [self updateDimmed];
}

#pragma mark - Layout Queries

- (nullable DEComponentIndexPath *)nextEditingPortInForwardDirection:(BOOL)isForward
{
  DEReportMustFix(@"This must be overridden by a subclass!");
  return nil;
}

- (void)mouseEntered:(NSEvent *)event
{
  [super mouseEntered:event];

  if (self.isStillBeingInserted) {
    [[DRCursor dragCopyCursor] push];
    [self updatePatchStateForInsertionHover:YES];
  }

  for (id<DEPatchObserver> obs in _observers.allObjects) {
    [obs patch:self.patchID isHovered:YES];
  }
}

- (void)mouseExited:(NSEvent *)event
{
  [super mouseExited:event];

  if (self.isStillBeingInserted) {
    [DRCursor pop];
    [self updatePatchStateForInsertionHover:NO];
  }

  for (id<DEPatchObserver> obs in _observers.allObjects) {
    [obs patch:self.patchID isHovered:NO];
  }
}

#pragma mark - Gesture Recognizer Methods

- (void)mouseDownOnPatch:(DESimpleMouseDownGestureRecognizer *)recognizer
{
  if (recognizer.state != NSGestureRecognizerStateBegan) {
    return;
  }

  // If its ctrl-click catch it as a right-click
  if (@available(macOS 26.0, *)) {
    if ((recognizer.modifierFlags & NSEventModifierFlagDeviceIndependentFlagsMask) == NSEventModifierFlagControl) {
      [self rightClickSelectionForPatch:recognizer];
      return;
    }
  } else {
    auto event = [NSApp currentEvent];
    if ((event.modifierFlags & NSEventModifierFlagDeviceIndependentFlagsMask) == NSEventModifierFlagControl) {
      [self rightClickSelectionForPatch:recognizer];
      return;
    }
  }

  // Allow clicking on a patch being inserted to actually insert it
  if (self.isStillBeingInserted) {
    [self.delegate patchClickedDuringInsertion:self.patchID];
    return;
  }
  [self.delegate mouseDownOnPatch:recognizer patch:self.patchID];
}

- (nullable NSMenu *)menuForEvent:(NSEvent *)event
{
  return [self getMenuForRightClick];
}

- (void)rightClickSelectionForPatch:(NSGestureRecognizer *)recognizer
{
  NSMenu *menu = [self getMenuForRightClick];
  if (menu) {
    CGPoint popUpLocation = [recognizer locationInView:recognizer.view];
    [menu de_popUpMenuPositioningItem:nil atLocation:popUpLocation inView:recognizer.view];
  }
}

- (void)doubleClick:(DEDoubleClickGestureRecognizer *)recognizer
{
  // Ignore double click if on a port control
  if (![self gestureHitsAControl:recognizer]) {
    [self.delegate doubleClicked:recognizer patch:self.patchID];
  }
}

- (BOOL)isDraggingPatch
{
  return _dragMode == DEPatchViewDragModePatch;
}

- (void)dragOnPatch:(DEPanGestureRecognizer *)recognizer
{
  switch (recognizer.state) {
    case NSGestureRecognizerStateBegan: {
      _dragMode = DEPatchViewDragModePatch;
      [self.delegate draggedPatch:recognizer patch:self.patchID];
      break;
    }
    case NSGestureRecognizerStateChanged: {
      [self.delegate draggedPatch:recognizer patch:self.patchID];
      break;
    }

    // We just end the same for cancelled and failure for now and people can undo.
    case NSGestureRecognizerStateEnded:
    case NSGestureRecognizerStateCancelled:
    case NSGestureRecognizerStateFailed: {
      [self.delegate draggedPatch:recognizer patch:self.patchID];
      _dragMode = DEPatchViewDragModeNone;
      break;
    }

    case NSGestureRecognizerStatePossible:
      break;
    default:
      break;
  }
}

- (BOOL)gestureRecognizer:(NSGestureRecognizer *)gestureRecognizer
  shouldRecognizeSimultaneouslyWithGestureRecognizer:(NSGestureRecognizer *)otherGestureRecognizer
{
  // mouseDown shouldn't override any other gestures we have such as double click, drag, or single click, allow them to occur simultaneously
  if (gestureRecognizer.action == @selector(mouseDownOnPatch:) ||
      otherGestureRecognizer.action == @selector(mouseDownOnPatch:)) {
    return YES;
  }
  return NO;
}

- (BOOL)gestureRecognizerShouldBegin:(NSGestureRecognizer *)gestureRecognizer
{
  // Double click gesture on patch begins only if not clicking a button in the patch
  // ex: do not enter a patch component if double clicking on a pulse button
  if ([gestureRecognizer isKindOfClass:[DEDoubleClickGestureRecognizer class]] &&
      gestureRecognizer.action == @selector(doubleClick:)) {
    const CGPoint clickPoint = [gestureRecognizer locationInView:self];
    NSView *clickedView = [self hitTest:clickPoint];
    if ([NSStringFromClass([clickedView class]) containsString:@"Button"]) {
      return NO;
    }
    return YES;
  }

  // We want to allow click events when we are being inserted so that
  // users can click on the patch to finish insertion
  if (gestureRecognizer.action == @selector(mouseDownOnPatch:)) {
    return self.isStillBeingInserted || ![self gestureHitsAControl:gestureRecognizer];
  }

  if (gestureRecognizer.action == @selector(dragOnPatch:)) {
    return ![self gestureHitsAControl:gestureRecognizer];
  }
  return YES;
}

- (BOOL)gestureHitsAControl:(NSGestureRecognizer *)gesture
{
  const CGPoint l = [gesture locationInView:self.superview];
  NSView *hit = [self hitTest:l];
  if ([hit isKindOfClass:[NSTextField class]]) {
    NSTextField *hitControl = (NSTextField *)hit;
    return hitControl.editable;
  } else if ([hit isKindOfClass:[NSText class]]) {
    return YES;
  } else if ([hit isKindOfClass:[NSControl class]] && ![hit isKindOfClass:[DEImageView class]]) {
    return YES;
  }
  return NO;
}

- (void)nativePatchPortView:(NSView *)patchPortView didSelectPortID:(DEIdentifier)portID isInput:(BOOL)isInput
{
  [self.delegate mouseDownOnPortDot:patchPortView port:portID patch:self.patchID isInput:isInput];
}

- (void)nativePatchPortView:(NSView *)patchPortView singleClickedPortID:(DEIdentifier)portID isInput:(BOOL)isInput
{
  [self.delegate singleClickedPortDot:patchPortView port:portID patch:self.patchID isInput:isInput];
}

- (void)nativePatchPortView:(NSView *)patchPortView doubleClickedPortID:(DEIdentifier)portID isInput:(BOOL)isInput
{
  [self.delegate doubleClickedPortDot:patchPortView port:portID patch:self.patchID isInput:isInput];
}

- (nullable NSMenu *)nativePatchPortView:(NSView *)patchPortView
                           menuForPortID:(DEIdentifier)portID
                                 isInput:(BOOL)isInput
{
  return [self.delegate menuForPortDot:portID patch:self.patchID isInput:isInput];
}

- (void)nativePatchPortView:(NSView *)patchPortView
  draggedPortDotWithRecognizer:(NSGestureRecognizer *)gesture
                   gestureTime:(QPLTimestamp)gestureTime
                          port:(DEIdentifier)port
                         point:(CGPoint)point
                       isInput:(BOOL)isInput
{
  [self.delegate draggedPortDot:gesture
                       withView:patchPortView
                    gestureTime:gestureTime
                           port:port
                          patch:self.patchID
                          point:point
                        isInput:isInput];
}

- (void)clickedOnPortValueViewController:(nullable DEPortValueViewController *)portValueViewController
                          componentIndex:(NSUInteger)componentIndex
                                 editing:(BOOL)editing
{
  [self.delegate showExtendedValue:portValueViewController componentIndex:componentIndex editing:editing force:YES];
}

- (void)hoveredOverPortValueViewController:(DEPortValueViewController *)portValueViewController
                            componentIndex:(NSUInteger)componentIndex
                                   editing:(BOOL)editing
{
  [self.delegate showExtendedValue:portValueViewController componentIndex:componentIndex editing:editing force:NO];
}

- (BOOL)shouldDismissExtendedPortViewUsingMouseLocation:(CGPoint)mouseLocationInWindow
{
  return [self.delegate shouldDismissExtendedPortViewUsingMouseLocation:mouseLocationInWindow];
}

- (BOOL)isDisplayingExtendedViewForPortController:(DEPortValueViewController *)portValueViewController
                                   editingSubport:(NSUInteger)editingSubport
{
  return [self.delegate isDisplayingExtendedViewForPortController:portValueViewController
                                                   editingSubport:editingSubport];
}

- (void)connectionDragEnteredFrame
{
}

- (void)connectionDragEventAtPoint:(CGPoint)point
{
}

- (void)connectionDragExitedFrame
{
}

- (void)connectionCompletedForTarget:(DEConnectionDraggingTarget *)target
{
}

- (BOOL)isEditingTitle
{
  return [self.focus editingPatchTitle:self.patchID] && self.focus.context == nil;
}

- (void)setInputPortAsConnectionCreationTarget:(DEIdentifier)portID
{
  // This should be overridden
}

- (BOOL)canEditCurrentContainer
{
  return [self.delegate canEditCurrentContainer];
}

#pragma mark - Observers

- (void)addObserver:(id<DEPatchObserver>)observer
{
  if (!_observers) {
    _observers = [NSHashTable weakObjectsHashTable];
  }
  [_observers addObject:observer];
}

- (void)removeObservers
{
  [_observers removeAllObjects];
}

@end
