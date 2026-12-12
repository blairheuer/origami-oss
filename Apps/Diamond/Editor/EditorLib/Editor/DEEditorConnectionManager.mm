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

#import "DEEditorConnectionManager.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorAnalytics/DEAnalytics.h>
#import <EditorAnalytics/DEFalcoAnalytics.h>
#import <EditorLib/DEDraggingConnectionOverlay.h>
#import <EditorLib/DEEditorFocus+Helpers.h>
#import <EditorUtils/DEGestureUtils.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortBindingsState.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSEvent+DAdditions.h>

#import "DEConnectionsOverlaySurface.h"
#import "DEInsertionModel+BindingMutations.h"
#import "DELayout.h"
#import "DEPortValuesManager.h"

@interface DEEditorConnectionManager () <DEFloatingOverlayMouseResponder>
@end

@implementation DEEditorConnectionManager {
  NSHashTable<id<DEEditorConnectionSource>> *_dragSources;
  NSHashTable<id<DEEditorConnectionTarget>> *_dropTargets;
  NSHashTable<id<DEEditorConnectionDragCleanup>> *_allTargetsForCleanup;

  __weak DEDraggingConnectionOverlay *_currentConnectionDrag;
  __weak id<DEEditorConnectionTarget> _targetResponder;
  __weak id<DEEditorConnectionSource> _targetSource;

  DEPortValuesManager *_portValuesManager;

  CGPoint _localDragOrigin;
  CGPoint _currentDragOrigin;
  NSColor *_currentNormalColor;
  NSColor *_currentValidColor;
  BOOL _shiftDownWhenConnectionDropOccured;
}

- (instancetype)initWithPortValuesManager:(DEPortValuesManager *)portValuesManager
{
  self = [super init];
  if (!self) {
    return nil;
  }

  self->_dragSources = [NSHashTable weakObjectsHashTable];
  self->_dropTargets = [NSHashTable weakObjectsHashTable];
  self->_allTargetsForCleanup = [NSHashTable weakObjectsHashTable];
  self->_portValuesManager = portValuesManager;

  return self;
}

- (void)registerConnectionSource:(id<DEEditorConnectionSource>)controller
{
  [_dragSources addObject:controller];
  [_allTargetsForCleanup addObject:controller];
}

- (void)registerConnectionTarget:(id<DEEditorConnectionTarget>)controller
{
  [_dropTargets addObject:controller];
  [_allTargetsForCleanup addObject:controller];
}

#pragma mark - Connection Dragging

- (BOOL)isDraggingConnection
{
  return _currentConnectionDrag != nil;
}

- (void)beginConnectionDraggingFromSource:(id<DEEditorConnectionSource>)source
                              windowPoint:(CGPoint)windowPoint
                              normalColor:(NSColor *)normalColor
                         validTargetColor:(NSColor *)validColor
                               originType:(nullable DETypeInfo *)originType
{
  if (![source connectionManagerCanBegin:self]) {
    return;
  }
  if (_currentConnectionDrag) {
    [_currentConnectionDrag dismissOverlayItem];
    _currentConnectionDrag = nil;
  }

  // Keep track of this so if we have Shift pressed we can do multiple connections
  _currentDragOrigin = windowPoint;
  _currentNormalColor = normalColor;
  _currentValidColor = validColor;
  _targetSource = source;
  _currentConnectionDraggingOriginType = originType;

  _currentConnectionDrag = [_overlayConnectionsSurface
    beginDraggingConnectionWithPoint:[_overlayConnectionsSurface convertWindowPointToOverlay:windowPoint]
                           lineWidth:2
                               color:normalColor
                          validColor:validColor];
  // Keep track of an origin in local coordinates so we can reject the gesture of dragging to empty space
  _localDragOrigin = _overlayConnectionsSurface.currentMousePositionInOverlay;
}

- (void)updateConnectionStartPointWithWindowPoint:(CGPoint)windowPoint
{
  [_currentConnectionDrag updateWithStartPoint:[_overlayConnectionsSurface convertWindowPointToOverlay:windowPoint]];
}

- (void)updateConnectionDragging
{
  // Update the end position
  CGPoint overlayPosition = _overlayConnectionsSurface.currentMousePositionInOverlay;
  // Work out what we've hit
  const auto lastTarget = _currentConnectionDraggingTarget;
  _currentConnectionDraggingTarget = nil;
  DEConnectionDragTargetResult localResult = {};
  CGPoint windowLocation = [_overlayConnectionsSurface convertOverlayPointToWindow:overlayPosition];
  for (id<DEEditorConnectionTarget> target in _dropTargets) {
    localResult = [target connectionManager:self
          draggingTargetForLocationInWindow:windowLocation
                           lastTargetResult:lastTarget];
    if (localResult.target) {
      _currentConnectionDraggingTarget = localResult.target;
      _targetResponder = target;
      break;
    }
  }
  // If we've snapped we need to adjust our point otherwise just set it
  const BOOL snapped = localResult.target && !CGPointEqualToPoint(localResult.snappedWindowPoint, CGPointZero);
  if (snapped) {
    [_currentConnectionDrag
      updateWithEndPoint:[_overlayConnectionsSurface convertWindowPointToOverlay:localResult.snappedWindowPoint]];
  } else {
    [_currentConnectionDrag updateWithEndPoint:overlayPosition];
  }

  // See what cursor icon we should render for this case
  const DEEditorConnectionDragIcon icon = [_targetSource connectionManager:self
                                  dragIconToShowForCurrentConnectionTarget:_currentConnectionDraggingTarget];
  // Set our cursor to reflect the icon choice
  if (icon == DEEditorConnectionDragIconAdd) {
    [[NSCursor dragCopyCursor] set];
  } else {
    // Default
    [[NSCursor arrowCursor] set];
  }

  // Update our connection based on if we are over a valid destination
  _currentConnectionDrag.isValid = _currentConnectionDraggingTarget != nil;
}

- (BOOL)finishConnectionDragging
{
  return [self _finishConnectionDraggingWithEvent:NSApp.currentEvent];
}

- (void)cancelConnectionDragging
{
  [self _endDraggingUI];
  [self _cleanupDragState];
}

- (BOOL)_finishConnectionDraggingWithEvent:(NSEvent *)event
{
  // If Shift is down then we will automatically invoke a new connection drag after this one has completed
  // If we click in an empty space even with shift down we should cancel this event
  _shiftDownWhenConnectionDropOccured = _currentConnectionDraggingTarget && event.shiftIsDown;

  // Did we get a valid target?
  if (!_currentConnectionDraggingTarget) {
    [self _endConnectionDraggingAndContinue:_shiftDownWhenConnectionDropOccured];
  } else {
    // Ok, so we got a valid target - let's give the drop target a chance to mutate it again (in case some additional UI/processing needs to occur)
    // Don't cleanup yet as we are still part of a valid connection drag event cycle
    [_targetResponder connectionManager:self
      didCompleteConnectionDragGestureWithTarget:_currentConnectionDraggingTarget];
  }

  // Return YES or NO based on if more connection events will come after this
  return _shiftDownWhenConnectionDropOccured;
}

- (void)resolveConnectionDropWithTarget:(DEConnectionDraggingTarget *)target
{
  if (target) {
    // Notify the drag initiator and give them a chance to create the connections before continuing
    [_targetSource connectionManager:self didResolveConnectionDropWithTarget:target];
  }
  [self _endConnectionDraggingAndContinue:_shiftDownWhenConnectionDropOccured];
}

- (void)_endConnectionDraggingAndContinue:(BOOL)continueDragging
{
  const BOOL wasEmptyArea = _currentConnectionDraggingTarget == nil;
  const CGPoint endPosition = _overlayConnectionsSurface.currentMousePositionInOverlay;
  _shiftDownWhenConnectionDropOccured = NO;
  [self _endDraggingUI];

  // Create a new connection from the same origin if Shift is down
  if (continueDragging) {
    // We need to now get mouse events from the overlay window as the gesture may have ended that was updating our state
    [self _beginReceivingOverlayMouseEvents];

    // Restart our connection drag
    [self beginConnectionDraggingFromSource:_targetSource
                                windowPoint:_currentDragOrigin
                                normalColor:_currentNormalColor
                           validTargetColor:_currentValidColor
                                 originType:_currentConnectionDraggingOriginType];
    [self updateConnectionDragging];
  } else {
    // See if we dragged a connection to an empty area
    if (wasEmptyArea) {
      // Check that we have moved past a certain amount as this can trigger when trying
      // to double click a port, and we want to be confident of intent.
      if (CGPointDistance(endPosition, _localDragOrigin) > allowedMovementForValidGesture()) {
        for (id<DEEditorConnectionDragCleanup> controller in _allTargetsForCleanup) {
          [controller connectionManagerEndedDraggingWithoutTarget:self];
        }
      }
    }
    // Notify everyone that we finished dragging
    for (id<DEEditorConnectionDragCleanup> controller in _allTargetsForCleanup) {
      [controller connectionManagerEndedConnectionDragging:self];
    }

    // No more connection dragging, so cleanup additional state
    [self _cleanupDragState];
  }
}

- (void)_endDraggingUI
{
  [_currentConnectionDrag dismissOverlayItem];
  _currentConnectionDrag = nil;
  _currentConnectionDraggingTarget = nil;
  // Reset our cursor
  [[NSCursor arrowCursor] set];
}

- (void)_cleanupDragState
{
  [self _endReceivingMouseEvents];
  _targetResponder = nil;
  _targetSource = nil;
  _currentNormalColor = nil;
  _currentValidColor = nil;
  _currentDragOrigin = CGPointZero;
  _currentConnectionDraggingOriginType = nil;
}

#pragma mark - Overlay Mouse Events

- (void)_beginReceivingOverlayMouseEvents
{
  [_overlayConnectionsSurface addMouseResponder:self];
}

- (void)_endReceivingMouseEvents
{
  [_overlayConnectionsSurface removeMouseResponder:self];
}

- (void)mouseMoved:(NSEvent *)event
{
  [self updateConnectionDragging];
}

- (void)mouseClicked:(NSEvent *)event
{
  [self _finishConnectionDraggingWithEvent:event];
}

#pragma mark - Connection Actions

- (DEInsertionModel *)removeConnections:(NSArray<DEConnectionModel *> *)connections
                  currentInsertionModel:(DEInsertionModel *)current
{
  [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.ConnectionDestroyed];

  DEPatchContainer *patch = current.patch;
  for (DEConnectionModel *connection in connections) {
    [[DEFalcoAnalytics sharedAnalytics] logConnectionDestroyedFromPatch:connection.fromPatch
                                                                toPatch:connection.toPatch];
    patch = [patch modelByDeletingConnection:connection];
  }
  return [current insertionModelWithPatch:patch];
}

- (DEInsertionModel *)createBindingWithIntent:(DEEditorCreateBindingIntent *)intent
                                     position:(CGPoint)position
                                 patchLibrary:(DEPatchLibrary *)patchLibrary
{
  DEReportMustFixIf(intent.bindingAlreadyExists, @"Should not create a binding for a binding that already exists!");

  DEValue *portValue =
    [_portValuesManager readValueForPort:intent.portModel
                                 ofPatch:intent.patch
                               component:NSNotFound /* Here we want the full port value, all the time */];

  DEInsertionModel *current = intent.currentInsertionModel;
  DEEditorFocus *focus = current.focus;

  DEIdentifier portToConnect = intent.connectToPort;
  DEIdentifier patchToConnect = intent.connectToPatch;
  BOOL specifiedPort = portToConnect != DEIdentifierInvalid && patchToConnect != DEIdentifierInvalid;
  // Use the focus if no port is specified explicitely
  if (!specifiedPort && focus.target == DEEditorFocusTargetOutputPortDot) {
    portToConnect = focus.selectedPort;
    patchToConnect = focus.selectedPatch;
  }

  if (intent.component == NSNotFound) {
    // Whole port binding
    current = [current addBindingForLayerPort:intent.portModel
                                   layerPatch:intent.patch
                               insertionPoint:position
                                    portValue:portValue
                                 patchLibrary:patchLibrary
                                 bindingModel:intent.bindingModel
                         connectBindingToPort:portToConnect
                                        patch:patchToConnect
                                  canvasState:intent.canvasState
                            focusBindingPatch:YES];
  } else {
    // Component binding

    const auto type = intent.portModel.typeInfo.type;
    if (!(type == DEValueType::VEC2 || type == DEValueType::VEC3 || type == DEValueType::VEC4 ||
          type == DEValueType::DIMENSION_VEC2 || type == DEValueType::SPACING_VEC2)) {
      DEReportMustFix(
        @"Error: Trying to create a 'component' binding on a non-vector type:(%hhu) component %@, port:%@, patch:%@",
        type,
        @(intent.component),
        intent.portModel,
        intent.patch);
    }

    DEValue *componentValue = [portValue valueForComponentIndex:intent.component];
    current = [current addVecBindingForLayerPort:intent.portModel
                                       component:intent.component
                                      layerPatch:intent.patch
                                  insertionPoint:position
                                  componentValue:componentValue
                                       portValue:portValue
                                    patchLibrary:patchLibrary
                                    bindingModel:intent.bindingModel
                            connectBindingToPort:portToConnect
                                           patch:patchToConnect
                                     canvasState:intent.canvasState
                               focusBindingPatch:YES];
  }
  return current;
}

@end
