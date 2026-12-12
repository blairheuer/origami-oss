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

#import "DECanvasLayerManipulationView.h"

#import <EditorUtils/DECanvasProperty.h>
#import <Model/DEPatchModel+Classifications.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DSetterDefines.h>
#import <Utils/NSArray+DAdditions.h>

#import "DECanvasEditingLayerInfo.h"
#import "DECanvasLayerModel.h"
#import "DECanvasResponder.h"
#import "DEGuidesView.h"
#import "DELayerHandlesView.h"

/// Returns a view to show a selection rectangle.
static DEView *rectView(NSColor *_Nullable backgroundColor, NSColor *_Nullable borderColor, CGFloat borderWidth)
{
  DEView *const view = [DEView new];
  view.backgroundColor = backgroundColor ?: [NSColor clearColor];
  view.userInteractionEnabled = NO;
  view.wantsLayer = YES;
  view.layer.borderColor = (borderColor ?: [NSColor clearColor]).CGColor;
  view.layer.borderWidth = borderWidth;
  return view;
};

@interface DECanvasLayerManipulationView () <DELayerHandlesViewDelegate>
@end

@implementation DECanvasLayerManipulationView {
  DEGuidesView *_guidesView;
  DEView *_focusedParentRectView;
  DEView *_dragSelectRectView;
  NSDictionary<NSNumber *, DELayerHandlesView *> *_layerHandlesViews;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (self) {
    _guidesView = [[DEGuidesView alloc] initWithFrame:frameRect];
    [self addSubview:_guidesView];

    _focusedParentRectView = rectView(nil, [NSColor fbeCanvasFocusedLayerBorderColor], 2);
    [self addSubview:_focusedParentRectView];

    _dragSelectRectView = rectView([NSColor fbeCanvasDragSelectionColor], nil, 0);
    [self addSubview:_dragSelectRectView];
  }
  return self;
}

- (void)layout
{
  [super layout];

  _guidesView.frame = self.bounds;
  _focusedParentRectView.frame = CGRectApplyAffineTransform(_focusedParentLayerFrame, _transformFromContent);
  _dragSelectRectView.frame = CGRectApplyAffineTransform(_dragSelectionRect, _transformFromContent);

  // Update layer handles.
  NSMutableDictionary<NSNumber *, DELayerHandlesView *> *layerHandlesViewsMutable = [NSMutableDictionary new];

  // We only want to draw drag handles on non-screen patches (as artboards get their own drag handles).
  NSArray<DECanvasLayerModel *> *filteredModels = [_selectedLayerModels filter:^BOOL(DECanvasLayerModel *obj) {
    return ![obj.patch isArtboard];
  }];

  // Handles for each selected layer
  for (DECanvasLayerModel *model : filteredModels) {
    NSNumber *idValue = @(model.identifier);

    // Get the size
    DECanvasProperty *sizeProp = model.sizeProperty;

    // Get our info model
    DECanvasEditingLayerInfo *info = _editingLayerInfo[idValue];

    // If we don't have a valid info model (maybe this layer is disabled?) then we don't need to draw the
    // manipulation handles
    if (info == nil) {
      continue;
    }

    // Grab existing or create handles view.
    DELayerHandlesView *handlesView = _layerHandlesViews[idValue];
    if (handlesView) {
      handlesView.frame = info.transformedBoundingRect;
    } else {
      handlesView = [[DELayerHandlesView alloc] initWithFrame:info.transformedBoundingRect useInteractionHandle:YES];
      handlesView.layerOrStateID = model.identifier;
      handlesView.delegate = self;
      handlesView.borderColor = [NSColor fbeCanvasLayerBorderColor];
      [self addSubview:handlesView];
    }

    // Update properties that can change.
    handlesView.boundingRectInfo = info;
    // If we are currently dragging/resizing this layer we hide certain handles
    handlesView.active = (_manipulatingLayerId == DEIdentifierInvalid || _manipulatingLayerId == model.identifier);
    handlesView.beingDragged = _draggingLayers || _scrubbing;
    handlesView.editingText = _editingText;
    handlesView.widthSizable = sizeProp && [sizeProp affectsAxis:DECanvasAxisHorizontal];
    handlesView.heightSizable = sizeProp && [sizeProp affectsAxis:DECanvasAxisVertical];

    // Store that this is an active handle view.
    layerHandlesViewsMutable[idValue] = handlesView;
  }

  // Remove any layer handles that are no longer in use.
  [_layerHandlesViews enumerateKeysAndObjectsUsingBlock:^(NSNumber *_Nonnull idValue,
                                                          DELayerHandlesView *_Nonnull layerHandlesView,
                                                          BOOL *_Nonnull stop) {
    if (layerHandlesViewsMutable[idValue] == nil) {
      [layerHandlesView removeFromSuperview];
    }
  }];

  // Keep track of the active layer handles
  _layerHandlesViews = [layerHandlesViewsMutable copy];
}

- (NSView *)hitTest:(NSPoint)aPoint
{
  // Ignore hits to this view itself, allow those to pass-through.
  NSView *const hit = [super hitTest:aPoint];
  return hit != self ? hit : nil;
}

#pragma mark - Inputs

- (void)setEditingLayerInfo:(NSDictionary<NSNumber *, DECanvasEditingLayerInfo *> *)editingLayerInfo
{
  if ([_editingLayerInfo isEqual:editingLayerInfo]) {
    return;
  }
  _editingLayerInfo = [editingLayerInfo copy];
  [self setNeedsLayout];
}

- (void)setFocusedParentLayerFrame:(CGRect)focusedParentLayerFrame
{
  if (CGRectEqualToRect(_focusedParentLayerFrame, focusedParentLayerFrame)) {
    return;
  }
  _focusedParentLayerFrame = focusedParentLayerFrame;
  [self setNeedsLayout];
}

- (void)setVisibleGuides:(NSArray<DESnappingGuide *> *)visibleGuides
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_visibleGuides, visibleGuides);
  _visibleGuides = [visibleGuides copy];
  _guidesView.guides = _visibleGuides;
}

- (void)setDraggingLayers:(BOOL)draggingLayers
{
  DSetterReturnIfSameValue(_draggingLayers, draggingLayers);
  _draggingLayers = draggingLayers;
  [self setNeedsLayout];
}

- (void)setManipulatingLayerId:(DEIdentifier)manipulatingLayerId
{
  DSetterReturnIfSameValue(_manipulatingLayerId, manipulatingLayerId);
  _manipulatingLayerId = manipulatingLayerId;
  [self setNeedsLayout];
}

- (void)setEditingText:(BOOL)editingText
{
  DSetterReturnIfSameValue(_editingText, editingText);
  _editingText = editingText;
  [self setNeedsLayout];
}

- (void)setScrubbing:(BOOL)scrubbing
{
  DSetterReturnIfSameValue(_scrubbing, scrubbing);
  _scrubbing = scrubbing;
  [self setNeedsLayout];
}

- (void)setSelectedLayerModels:(NSArray<DECanvasLayerModel *> *)selectedLayerModels
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_selectedLayerModels,
                                                                                        selectedLayerModels);
  _selectedLayerModels = selectedLayerModels;
  [self setNeedsLayout];
}

- (void)setDragSelectionRect:(CGRect)dragSelectionRect
{
  if (CGRectEqualToRect(_dragSelectionRect, dragSelectionRect)) {
    return;
  }
  _dragSelectionRect = dragSelectionRect;
  [self setNeedsLayout];
}

- (void)setTransformFromContent:(CGAffineTransform)transformFromContent
{
  if (CGAffineTransformEqualToTransform(_transformFromContent, transformFromContent)) {
    return;
  }
  _transformFromContent = transformFromContent;
  _guidesView.coordinateTransform = _transformFromContent;
  [self setNeedsLayout];
}

#pragma mark - DELayerHandlesViewDelegate

- (void)handlesView:(DELayerHandlesView *)handlesView resize:(CGRect)rect gesture:(NSGestureRecognizer *)gesture
{
  [self.canvasResponder resizedLayer:handlesView.layerOrStateID
                            withRect:rect
                             gesture:gesture
                              handle:handlesView.interactiveHandle];
}

- (void)handlesView:(DELayerHandlesView *)handlesView rotate:(CGFloat)rotation gesture:(NSGestureRecognizer *)gesture
{
  [self.canvasResponder rotatedLayer:handlesView.layerOrStateID
                        withRotation:rotation
                             gesture:gesture
                              handle:handlesView.interactiveHandle];
}

- (void)handlesView:(DELayerHandlesView *)handlesView addInteractionClicked:(NSClickGestureRecognizer *)gesture
{
  [self.canvasResponder addInteractionClicked:handlesView.layerOrStateID
                                      gesture:gesture
                                       handle:handlesView.interactiveHandle];
}

- (BOOL)handlesView:(DELayerHandlesView *)handlesView shouldDisplayHandle:(DELayerHandle)handle
{
  return YES;
}

- (BOOL)handlesView:(DELayerHandlesView *)handlesView shouldEnableAction:(DELayerHandleAction)action
{
  return YES;
}

@end
