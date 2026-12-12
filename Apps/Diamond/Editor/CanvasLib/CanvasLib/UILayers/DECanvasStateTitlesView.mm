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

#import "DECanvasStateTitlesView.h"

#import <objc/runtime.h>

#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYImageView.h>
#import <DYDesktop/DYTextField.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <EditorLib/DETextField.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>
#import <Utils/NSArray+DAdditions.h>
#import <folly/MapUtil.h>
#import <folly/container/F14Set.h>

#import "DECanvasComponentStyle.h"
#import "DECanvasResponder.h"
#import "DEPanGestureRecognizer.h"

NS_ASSUME_NONNULL_BEGIN

static const char *kAssociatedStateIDKey = "kAssociatedStateIDKey";

#pragma mark - DYStateTitleContainerView

/// Subclass to make it easy to not hit test the container.
@interface DYStateTitleContainerView : DYView
@end

@implementation DYStateTitleContainerView
@end

#pragma mark - DYStateTitleField

/// Extend DETextField to make it work with DYLayout
@interface DYStateTitleField : DETextField <DYAutoSizableView>
@property (nonatomic, assign) DEIdentifier stateID;
@end

@implementation DYStateTitleField
- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (self) {
    self.bezeled = NO;
    self.singleLineMode = YES;
  }
  return self;
}

- (CGSize)autoSize:(CGSize)availableSize
{
  return [self sizeThatFits:availableSize];
}

- (BOOL)hasFixedSize
{
  return NO;
}

@end

#pragma mark - Helpers

/// Struct to contain all the properties we need for each state.
struct _StateProps {
  DYContainer *titleContainer = nil;
  DYNode *titleNode = nil;
  DYStateTitleField *titleField = nil;
  DYNode *iconNode = nil;
};

inline bool operator==(const CGRect &a, const CGRect &b)
{
  return CGRectEqualToRect(a, b);
}

#pragma mark - DECanvasStateTitlesView

@interface DECanvasStateTitlesView () <NSGestureRecognizerDelegate, NSTextFieldDelegate>
@end

@implementation DECanvasStateTitlesView {
  DYContainer *_root;
  DYView *_rootView;

  NSArray<DECanvasStateModel *> *_canvasStates;
  folly::F14FastMap<DEIdentifier, CGRect> _canvasStateFrames;

  BOOL _stateTitlesNeedUpdate;
  folly::F14FastMap<DEIdentifier, _StateProps> _stateProps;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (self) {
    _rootView = [DYView new];
    _root = [DYContainer newWithView:_rootView];
    _root.origin = [DYPosition Zero];
    _root.size = [DYSize fromCGSize:frameRect.size];
    [self addSubview:_rootView];
  }
  return self;
}

- (nullable NSView *)hitTest:(NSPoint)aPoint
{
  // Ignore hits to this view itself, root view, or title containers, allow those to pass-through.
  NSView *const hit = [super hitTest:aPoint];
  if (hit == self || hit == _rootView || DESafeCastToClass(hit, DYStateTitleContainerView) != nil) {
    return nil;
  }
  return hit;
}

- (void)setFrame:(NSRect)frame
{
  [super setFrame:frame];
  _root.size = [DYSize fromCGSize:frame.size];
}

- (void)layout
{
  [super layout];

  if (_stateTitlesNeedUpdate) {
    [self _updateStateTitles];
    _stateTitlesNeedUpdate = NO;
  }
}

- (void)_setStateTitlesNeedUpdate
{
  if (!_stateTitlesNeedUpdate) {
    _stateTitlesNeedUpdate = YES;
    [self setNeedsLayout];
  }
}

- (void)_updateStateTitles
{
  // Track which are referenced so we know which need to be removed.
  folly::F14FastSet<DEIdentifier> referencedCanvasStateIDs;

  for (DECanvasStateModel *const canvasState in _canvasStates) {
    const DEIdentifier canvasStateID = canvasState.stateID;
    referencedCanvasStateIDs.emplace(canvasStateID);

    auto &stateProps = [self _getOrCreateStateProps:canvasState];

    const CGRect stateFrame = folly::get_default(_canvasStateFrames, canvasStateID, CGRectNull);
    const BOOL stateFrameFound = !CGRectIsNull(stateFrame);

    auto *const titleContainer = stateProps.titleContainer;
    titleContainer.enable = stateFrameFound;

    // Update title if we have a state frame for it.
    if (stateFrameFound) {
      const BOOL editing = [_style titleFocusedInState:canvasState];

      // Width is the size of the state or at least 100 to avoid becoming too small.
      const CGFloat width = fmax(round(NSWidth(stateFrame)), 100.);
      titleContainer.size = [DYSize W:[DYDimension Fixed:width] H:DYDimension.Auto];
      // Position above the state. Note that we do not position from bottom and allow
      // to grow upwards but hardcode some offsets to avoid a visual shift in the titles
      // when the divider between canvas and the patch graph is moved.
      const CGPoint titleOffset = [_style stateTitleOriginOffset];
      titleContainer.origin = [DYPosition X:(NSMinX(stateFrame) + titleOffset.x)
                                          Y:(NSMinY(stateFrame) + titleOffset.y)];

      // Icon
      if (auto *const iconNode = stateProps.iconNode) {
        iconNode.enable = _style.zoomLevel >= 0.5;
      }

      // Title
      auto *const titleNode = stateProps.titleNode;
      titleNode.size = [DYSize W:(editing ? DYDimension.Grow : DYDimension.Auto) H:DYDimension.Auto];

      auto *const titleField = stateProps.titleField;
      titleField.stringValue = canvasState.name;
      titleField.font = [_style stateTitleLabelFont];
      titleField.foregroundColor = [_style foregroundColorForState:canvasState];
      titleField.backgroundColor = [_style backgroundColorForState:canvasState];

      const BOOL wasEditing = titleField.editable;
      titleField.editable = editing;
      titleField.selectable = editing;
      if (!wasEditing && editing) {
        [titleField becomeFirstResponder];
      }
    }
  }

  // Remove anything related to no longer referenced canvas states.
  for (auto it = _stateProps.begin(); it != _stateProps.end();) {
    if (referencedCanvasStateIDs.contains(it->first)) {
      // Was referenced so leave alone.
      ++it;
    } else {
      // Not referenced so remove it.
      [_root removeChild:it->second.titleContainer];
      it = _stateProps.erase(it);
    }
  }

  [_root layoutIfNeeded];
}

- (_StateProps &)_getOrCreateStateProps:(DECanvasStateModel *)canvasState
{
  const auto canvasStateID = canvasState.stateID;

  // Will get or create the item in the map.
  auto &stateProps = _stateProps[canvasStateID];

  // Setup a new one if not found.
  if (stateProps.titleContainer == nil) {
    // Container
    auto *const titleContainer = [DYContainer newWithView:[DYStateTitleContainerView new]];
    stateProps.titleContainer = titleContainer;
    titleContainer.direction = DYContainerDirectionHorizontal;
    titleContainer.horizontalSpacing = [DYSpacing Fixed:1];
    [_root addChild:titleContainer];

    // Icon - only components
    if (canvasState.isComponent) {
      auto *const iconView = [DYImageView new];
      iconView.image = [[NSImage imageNamed:@"Icon-Gear-Artboard"] tintWithColor:[NSColor fbeLocalComponentIconColor]];
      [self _addGestureRecognizers:iconView stateID:canvasStateID];
      auto *const iconNode = [DYNode newWithView:iconView];
      stateProps.iconNode = iconNode;
      iconNode.size = [DYSize W:[DYDimension Fixed:16] H:[DYDimension Fixed:16]];
      iconNode.margins = [DYEdgeInsets Same:2];
      [titleContainer addChild:iconNode];
    }

    // Title
    auto *const titleField = [[DYStateTitleField alloc] initWithFrame:NSZeroRect];
    stateProps.titleField = titleField;
    titleField.delegate = self;
    titleField.stateID = canvasStateID;
    [self _addGestureRecognizers:titleField stateID:canvasStateID];

    DYNode *const titleNode = [DYNode newWithView:titleField];
    stateProps.titleNode = titleNode;
    [titleContainer addChild:titleNode];
  }

  return stateProps;
}

#pragma mark - Setters

- (void)setStyle:(DECanvasComponentStyle *)style
{
  DSetterReturnIfEqualObjects(_style, style);
  _style = style;
  [self _setStateTitlesNeedUpdate];
}

- (void)setCanvasStates:(NSArray<DECanvasStateModel *> *)canvasStates
{
  DSetterReturnIfEqualObjects(_canvasStates, canvasStates);
  _canvasStates = canvasStates;
  [self _setStateTitlesNeedUpdate];
}

- (void)setCanvasStateFrames:(const folly::F14FastMap<DEIdentifier, CGRect> &)canvasStateFrames
{
  DSetterReturnIfSameValue(_canvasStateFrames, canvasStateFrames);
  _canvasStateFrames = canvasStateFrames;
  [self _setStateTitlesNeedUpdate];
}

#pragma mark - Gestures

- (void)_addGestureRecognizers:(NSView *)view stateID:(DEIdentifier)stateID
{
  auto *const singleClick = [[NSClickGestureRecognizer alloc] initWithTarget:self
                                                                      action:@selector(mouseDownOnStateTitle:)];
  singleClick.delegate = self;
  objc_setAssociatedObject(singleClick, kAssociatedStateIDKey, @(stateID), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  [view addGestureRecognizer:singleClick];

  auto *const doubleClick = [[NSClickGestureRecognizer alloc] initWithTarget:self
                                                                      action:@selector(doubleClickedStateTitle:)];
  doubleClick.numberOfClicksRequired = 2;
  doubleClick.delegate = self;
  objc_setAssociatedObject(doubleClick, kAssociatedStateIDKey, @(stateID), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  [view addGestureRecognizer:doubleClick];

  auto *const pan = [[DEPanGestureRecognizer alloc] initWithTarget:self action:@selector(mouseDraggedStateTitle:)];
  pan.delegate = self;
  objc_setAssociatedObject(pan, kAssociatedStateIDKey, @(stateID), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  [view addGestureRecognizer:pan];
}

- (void)_setStateID:(DEIdentifier)stateID forGestureRecognizer:(NSGestureRecognizer *)gestureRecognizer
{
  objc_setAssociatedObject(gestureRecognizer, kAssociatedStateIDKey, @(stateID), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (DEIdentifier)_getStateIDForGestureRecognizer:(NSGestureRecognizer *)gestureRecognizer
{
  const id stateID = objc_getAssociatedObject(gestureRecognizer, kAssociatedStateIDKey);
  return [DESafeNumber(stateID) deIdentifierValue];
}

- (BOOL)gestureRecognizerShouldBegin:(NSGestureRecognizer *)gestureRecognizer
{
  // Do not allow the drag gesture to start if we are panning all of canvas!
  if ([gestureRecognizer isKindOfClass:[DEPanGestureRecognizer class]]) {
    return ![self.canvasResponder canvasIsPanningOrZoomingToSelection];
  }
  return YES;
}

- (void)mouseDownOnStateTitle:(NSClickGestureRecognizer *)gesture
{
  const auto stateID = [self _getStateIDForGestureRecognizer:gesture];
  if (!stateID) {
    DEReportMustFix(@"Unable to determine stateID for state title gesture recognizer.");
    return;
  }

  // Ignore if not found or currently editing.
  if (const auto it = _stateProps.find(stateID); it == _stateProps.end() || it->second.titleField.editable) {
    return;
  }

  [self.canvasResponder selectCanvasState:stateID];
}

- (void)doubleClickedStateTitle:(NSClickGestureRecognizer *)gesture
{
  const auto stateID = [self _getStateIDForGestureRecognizer:gesture];
  if (!stateID) {
    DEReportMustFix(@"Unable to determine stateID for state title gesture recognizer.");
    return;
  }

  // Ignore if not found or currently editing.
  if (const auto it = _stateProps.find(stateID); it == _stateProps.end() || it->second.titleField.editable) {
    return;
  }

  [self.canvasResponder canvasBeginRenamingState:stateID];
}

- (void)mouseDraggedStateTitle:(DEPanGestureRecognizer *)gesture
{
  const auto stateID = [self _getStateIDForGestureRecognizer:gesture];
  if (!stateID) {
    DEReportMustFix(@"Unable to determine stateID for state title gesture recognizer.");
    return;
  }

  // Ignore if not found or currently editing.
  if (const auto it = _stateProps.find(stateID); it == _stateProps.end() || it->second.titleField.editable) {
    return;
  }

  if (gesture.state == NSGestureRecognizerStateBegan) {
    [self.canvasResponder selectCanvasState:stateID];
  }
  [self.canvasResponder movedCanvasState:stateID withTranslation:[gesture translationInView:self] gesture:gesture];
}

#pragma mark - NSTextFieldDelegate

- (void)controlTextDidEndEditing:(NSNotification *)obj
{
  auto *const titleField = DESafeCastToClass(obj.object, DYStateTitleField);
  if (!titleField) {
    return;
  }

  [self.canvasResponder canvasChangedName:titleField.stringValue forState:titleField.stateID];
}

@end

NS_ASSUME_NONNULL_END
