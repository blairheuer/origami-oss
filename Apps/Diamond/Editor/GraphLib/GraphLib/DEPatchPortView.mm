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

#import "DEPatchPortView.h"

#import <objc/runtime.h>

#import <QuartzCore/QuartzCore.h>

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEAutocompleteVectorValueViewController.h>
#import <EditorLib/DEExtendableTextField.h>
#import <EditorLib/DEPortValueComponentStylingAttributes.h>
#import <EditorLib/DEPortValueViewController.h>
#import <EditorLib/DEPortViewLayout.h>
#import <EditorLib/DETextField.h>
#import <EditorLib/DEVecValueViewController.h>
#import <Model/DEPortModel.h>
#import <OrigamiStyles/DEColor.h>
#import <Utils/DESafeAccess.h>
#import <ViewUtils/DEDoubleClickGestureRecognizer.h>
#import <ViewUtils/DELayerUtils.h>
#import <ViewUtils/DESimpleClickGestureRecognizer.h>
#import <ViewUtils/DESimpleMouseDownGestureRecognizer.h>
#import <ViewUtils/NSMenu+DelayedPopUp.h>
#import <ViewUtils/NSView+LightweightMouseEntered.h>

#import "DEConnectionDraggingGestureRecognizer.h"

static void updateLayerCircleRadius(CAShapeLayer *layer, CGFloat radius)
{
  CGRect r = CGRectMake(0, 0, radius * 2, radius * 2);
  CGPathRef path = CGPathCreateWithEllipseInRect(r, NULL);
  layer.path = path;
  CGPathRelease(path);
  layer.bounds = r;
};

static CAShapeLayer *makeCircleLayer(CGFloat circleRadius)
{
  CAShapeLayer *layer = [CAShapeLayer new];
  [layer de_disableActions];
  updateLayerCircleRadius(layer, circleRadius);
  return layer;
};

static NSColor *focusOutlineColor(DEPatchColor color)
{
  switch (color) {
    case DEPatchColorNormal:
      return [NSColor fbeFocusColor];
    case DEPatchColorConsumer:
    case DEPatchColorProducer:
    case DEPatchColorLoop:
    case DEPatchColorSearchResult:
    case DEPatchColorData:
    case DEPatchColorPatchBuilder:
      return [NSColor fbeForeground];
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEPatchColor, color);
  }
};

@interface DEPatchPortView () <NSGestureRecognizerDelegate, DEPortValueViewControllerDelegate>
@end

@implementation DEPatchPortView {
  CAShapeLayer *_innerDotLayer;
  CAShapeLayer *_dotSelectionLayer;
  DETextField *_nameView;
  CGRect _portDotRect;
  CGFloat _innerDotRadius;
  BOOL _hovered;
  NSView *_valueView;
  DEPortValueViewController *_portValueViewController;
  DEIdentifier _currentContainerID;
  __weak DEModelController *_modelController;
  DEComponentIndexPath *_path;
  DEResourceManager *_resourceManager;
  DEValueFormatter *_valueFormatter;
  NSView *_hoverHitView;
  BOOL _processingHover;
  DEPatchColor _patchColor;
  BOOL _editing;
  NSUInteger _editingSubport;
}

- (instancetype)initWithPort:(DEPortModel *)port
                       layout:(DEPortViewLayout *)layout
           currentContainerID:(DEIdentifier)currentContainerID
              modelController:(DEModelController *)modelController
                         path:(DEComponentIndexPath *)path
              resourceManager:(DEResourceManager *)resourceManager
               valueFormatter:(DEValueFormatter *)valueFormatter
                   patchColor:(DEPatchColor)patchColor
  extendedViewBackgroundColor:(NSColor *)extendedViewBackgroundColor
{
  self = [super initWithFrame:CGRectZero];

  if (self) {
    _port = port;
    _currentContainerID = currentContainerID;
    _modelController = modelController;
    _path = path;
    _resourceManager = resourceManager;
    _valueFormatter = valueFormatter;
    _patchColor = patchColor;
    _extendedViewBackgroundColor = extendedViewBackgroundColor;
    _editing = NO;
    _editingSubport = NSNotFound;
    _hovered = NO;

    self.portViewLayout = layout;

    _portValueViewController = [self _createValueViewController];
    _portValueViewController.extendedViewBackgroundColor = extendedViewBackgroundColor;
    _portValueViewController.portValueViewControllerDelegate = self;

    _portDotRect = self.portViewLayout.portDotFrame;

    _nameView = [[DETextField alloc] initWithFrame:NSZeroRect];
    _nameView.enabled = NO;
    _nameView.editable = NO;
    [_nameView setBezeled:NO];
    // A bit hacky to make this fit the same as it did with CATextLayer.
    _nameView.overrideEdgeInsets = NSEdgeInsetsMake(0, -2, 0, -2);
    [self addSubview:_nameView];

    if (_portValueViewController) {
      _valueView = self->_portValueViewController.view;
      _valueView.frame = self.portViewLayout.valueViewFrame;
    }

    self.layer.backgroundColor = [NSColor clearColor].CGColor;

    _innerDotLayer = makeCircleLayer([DEStyle patchPortDotRadius]);
    _dotSelectionLayer = makeCircleLayer(deColorEnabled() ? 3.5 : 4.5);

    [self.layer addSublayer:_innerDotLayer];
    [self.layer addSublayer:_dotSelectionLayer];
    if (_valueView != nil) {
      [self addSubview:_valueView];
    }

    const auto downRecognizer =
      [[DESimpleMouseDownGestureRecognizer alloc] initWithTarget:self action:@selector(mouseDownOnPortView:)];
    downRecognizer.delegate = self;
    [self addGestureRecognizer:downRecognizer];

    const auto dragRecognizer =
      [[DEConnectionDraggingGestureRecognizer alloc] initWithTarget:self action:@selector(mouseDragOnPortView:)];
    dragRecognizer.delegate = self;
    [self addGestureRecognizer:dragRecognizer];

    const auto simpleClickRecognizer =
      [[DESimpleClickGestureRecognizer alloc] initWithTarget:self action:@selector(singleClickOnPortView:)];
    simpleClickRecognizer.delegate = self;
    [self addGestureRecognizer:simpleClickRecognizer];

    const auto doubleClickRecognizer = [[DEDoubleClickGestureRecognizer alloc] initWithTarget:self
                                                                                       action:@selector(doubleClick:)];
    doubleClickRecognizer.delegate = self;
    [self addGestureRecognizer:doubleClickRecognizer];
  }
  return self;
}

- (void)setPortViewLayout:(DEPortViewLayout *)portViewLayout
{
  // We reuse port views that will change, so we don't want to miss updates with an early return
  _portViewLayout = portViewLayout;

  if (!NSEqualRects(_portDotRect, self.portViewLayout.portDotFrame)) {
    _portDotRect = self.portViewLayout.portDotFrame;
  }

  _nameView.frame = self.portViewLayout.nameFrame;
  _nameView.stringValue = self.portViewLayout.attributedName.string;
  if (_portValueViewController) {
    _valueView = _portValueViewController.view;
    // Update the origin and custom size
    [_portValueViewController updateViewOrigin:self.portViewLayout.valueViewFrame.origin];
    _portValueViewController.customSize = self.portViewLayout.customSize;
  }

  self.frame = self.portViewLayout.frame;
  [self setNeedsLayout];
}

- (BOOL)wantsUpdateLayer
{
  return YES;
}

- (void)updateLayer
{
  [super updateLayer];

  [self _updateInnerDotLayer];
  [self _updateDotSelectionLayer];
  [self _updateValueViewControllerStyling];
}

- (void)layout
{
  [super layout];

  const DEPortValueComponentStylingAttributes styling = [self _valueViewControllerStyling];
  _nameView.font = styling.font;

  // Update the color for the name so that it matches color mode.
  _nameView.foregroundColor =
    deColorEnabled() ? deColorForPortText(_isPortLooped, _isPortConnected, _hovered) : NSColor.dePatchPortTextColor;
}

- (void)setIsEditing:(BOOL)isEditing withSubport:(NSUInteger)editingSubport
{
  if (!isEditing) {
    editingSubport = NSNotFound;
  }
  if (_valueView) {
    [_portValueViewController setEditing:isEditing withSubport:editingSubport];
  }
  if (_editing == isEditing && _editingSubport == editingSubport) {
    return;
  }
  _editing = isEditing;
  _editingSubport = editingSubport;
}

- (DEPortValueComponentStylingAttributes)_valueViewControllerStyling
{
  return getStyling({
    .patchColor = _patchColor,
    .looped = _isPortLooped,
    .bound = _isPortConnected,
  });
}

- (DEPortValueViewController *)_createValueViewController
{
  Class typeClass = [DEPortValueViewController valueTypeClass:_port];
  if (typeClass != nil) {
    return [[typeClass alloc] initWithPort:_port
                                identifier:_port.identifier
                                   isInput:_portViewLayout.isInput
                                  location:DEPortValueLocationPatch
                                customSize:_portViewLayout.customSize
                              bindingModel:nil
                                     style:[self _valueViewControllerStyling]
                                 component:NSNotFound
                                   editing:_editing
                            editingSubport:_editingSubport
                        currentContainerID:_currentContainerID
                           modelController:_modelController
                                      path:_path
                           resourceManager:_resourceManager
                            valueFormatter:_valueFormatter
                       overrideHiddenValue:NO
                       shouldOverrideValue:NO
                             overrideValue:nil];
  } else {
    return nil;
  }
}

- (void)mouseDownOnPortView:(DESimpleMouseDownGestureRecognizer *)recognizer
{
  if (recognizer.state == NSGestureRecognizerStateBegan) {
    // Control-click → right-click context menu (same pattern as DEPatchView.mouseDownOnPatch:)
    if (@available(macOS 26.0, *)) {
      if ((recognizer.modifierFlags & NSEventModifierFlagDeviceIndependentFlagsMask) == NSEventModifierFlagControl) {
        [self _showPortContextMenuFromRecognizer:recognizer];
        return;
      }
    } else {
      auto event = [NSApp currentEvent];
      if ((event.modifierFlags & NSEventModifierFlagDeviceIndependentFlagsMask) == NSEventModifierFlagControl) {
        [self _showPortContextMenuFromRecognizer:recognizer];
        return;
      }
    }
    [self.portViewDelegate nativePatchPortView:recognizer.view
                               didSelectPortID:_port.identifier
                                       isInput:_portViewLayout.isInput];
  }
}

- (nullable NSMenu *)menuForEvent:(NSEvent *)event
{
  CGPoint locationInSelf = [self convertPoint:event.locationInWindow fromView:nil];
  if (CGRectContainsPoint(_portDotRect, locationInSelf)) {
    return [self.portViewDelegate nativePatchPortView:self
                                        menuForPortID:_port.identifier
                                              isInput:_portViewLayout.isInput];
  }
  return [super menuForEvent:event];
}

- (void)_showPortContextMenuFromRecognizer:(NSGestureRecognizer *)recognizer
{
  NSMenu *menu = [self.portViewDelegate nativePatchPortView:self
                                              menuForPortID:_port.identifier
                                                    isInput:_portViewLayout.isInput];
  if (menu) {
    CGPoint popUpLocation = [recognizer locationInView:self];
    [menu de_popUpMenuPositioningItem:nil atLocation:popUpLocation inView:self];
  }
}

- (void)singleClickOnPortView:(DESimpleClickGestureRecognizer *)recognizer
{
  if (recognizer.state == NSGestureRecognizerStateRecognized) {
    [self.portViewDelegate nativePatchPortView:recognizer.view
                           singleClickedPortID:_port.identifier
                                       isInput:_portViewLayout.isInput];
  }
}

- (void)doubleClick:(DEDoubleClickGestureRecognizer *)recognizer
{
  if (recognizer.state == NSGestureRecognizerStateRecognized) {
    [self.portViewDelegate nativePatchPortView:recognizer.view
                           doubleClickedPortID:_port.identifier
                                       isInput:_portViewLayout.isInput];
  }
}

- (void)mouseDragOnPortView:(DEConnectionDraggingGestureRecognizer *)recognizer
{
  [self.portViewDelegate nativePatchPortView:recognizer.view
                draggedPortDotWithRecognizer:recognizer
                                 gestureTime:recognizer.currentFrameBeginTime
                                        port:_port.identifier
                                       point:[recognizer locationInView:self]
                                     isInput:_portViewLayout.isInput];
}

- (BOOL)gestureRecognizerShouldBegin:(NSGestureRecognizer *)gestureRecognizer
{
  if (gestureRecognizer.action == @selector(mouseDownOnPortView:) ||
      gestureRecognizer.action == @selector(mouseDragOnPortView:) ||
      gestureRecognizer.action == @selector(singleClickOnPortView:) ||
      gestureRecognizer.action == @selector(doubleClick:)) {
    // If this is the drag recognizer, then check that it started within the port dot, since
    // this will fire after it has moved slightly and can be outside the port dot now.
    // Otherwise, we need to check if it is happening within the port dot.
    auto *const dragRecognizer = DESafeCastToClass(gestureRecognizer, DEConnectionDraggingGestureRecognizer);
    const CGPoint clickPoint =
      dragRecognizer ? [dragRecognizer beginLocationInView:self] : [gestureRecognizer locationInView:self];
    return CGRectContainsPoint(_portDotRect, clickPoint);
  }
  return YES;
}

- (BOOL)gestureRecognizer:(NSGestureRecognizer *)gestureRecognizer
  shouldRecognizeSimultaneouslyWithGestureRecognizer:(NSGestureRecognizer *)otherGestureRecognizer
{
  // mouseDownOnPortView should always take precedence over mouseDownOnPatch to ensure port dot selection
  // and the focus target being set correctly.
  // Within port views, we allow the following gesture recognizers to occur simultaneously
  std::set<std::pair<SEL, SEL>> allowed {
    {@selector(mouseDownOnPortView:), @selector(mouseDragOnPortView:)},
    {@selector(mouseDownOnPortView:), @selector(singleClickOnPortView:)},
    {@selector(singleClickOnPortView:), @selector(doubleClick:)},
    {@selector(mouseDownOnPortView:), @selector(doubleClick:)},
  };
  // Allow to match in either direction.
  BOOL result = allowed.find({gestureRecognizer.action, otherGestureRecognizer.action}) != allowed.end() ||
    allowed.find({otherGestureRecognizer.action, gestureRecognizer.action}) != allowed.end();

  DELogGestureForView(
    self,
    [NSString stringWithFormat:@"shouldRecognizeSimultaneouslyWithGestureRecognizer (result: %@)", @(result)],
    @[ gestureRecognizer, otherGestureRecognizer ]);
  return result;
}

- (BOOL)gestureRecognizer:(NSGestureRecognizer *)gestureRecognizer
  shouldBeRequiredToFailByGestureRecognizer:(nonnull NSGestureRecognizer *)otherGestureRecognizer
{
  BOOL result = NO;
  // Unless it is explicitly allowed to recognize simultaneously, no other clicks should recognize if the user clicks on a port
  if (![self gestureRecognizer:gestureRecognizer
        shouldRecognizeSimultaneouslyWithGestureRecognizer:otherGestureRecognizer] &&
      gestureRecognizer.action == @selector(mouseDownOnPortView:)) {
    result = YES;
  }

  // Debug logging to understand gesture recognizer interactions
  if (result) {
    DELogGestureForView(
      self,
      [NSString stringWithFormat:@"shouldBeRequiredToFailByGestureRecognizer (result: %@)", @(result)],
      @[ gestureRecognizer, otherGestureRecognizer ]);
  }
  return result;
}

- (void)setIsPortSelected:(BOOL)isPortSelected
{
  DSetterReturnIfSameValue(_isPortSelected, isPortSelected);
  _isPortSelected = isPortSelected;
  [self setNeedsDisplay];
  [self setNeedsLayout];
}

- (void)setIsPortConnected:(BOOL)isPortConnected
{
  DSetterReturnIfSameValue(_isPortConnected, isPortConnected);
  _isPortConnected = isPortConnected;
  [self setNeedsDisplay];
  [self setNeedsLayout];
}

- (void)setIsPortLooped:(BOOL)isPortLooped
{
  DSetterReturnIfSameValue(_isPortLooped, isPortLooped);
  _isPortLooped = isPortLooped;
  [self setNeedsDisplay];
  [self setNeedsLayout];
}

- (void)setPortViewDelegate:(nullable id<DEPatchPortViewDelegate>)portViewDelegate
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_portViewDelegate,
                                                                                        portViewDelegate);
  _portViewDelegate = portViewDelegate;
}

- (void)updateHoveredForPortViewEvent:(nullable NSEvent *)event
                           isTopPatch:(BOOL)isTopPatch
                 isDraggingConnection:(BOOL)isDraggingConnection
{
  if (event) {
    [self _processHoverWithEvent:event isTopPatch:isTopPatch isDraggingConnection:isDraggingConnection];
    const CGPoint mouseLocation = [self convertPoint:[event locationInWindow] fromView:nil];
    self.hovered =
      CGRectContainsPoint(_portDotRect, mouseLocation) && isTopPatch && event.type != NSEventTypeMouseExited;
  } else {
    self.hovered = NO;
  }
}

- (void)setHovered:(BOOL)hovered
{
  DSetterReturnIfSameValue(_hovered, hovered);
  _hovered = hovered;
  [self setNeedsDisplay];
  [self setNeedsLayout];
}

- (void)setPatchColor:(DEPatchColor)patchColor
{
  DSetterReturnIfSameValue(_patchColor, patchColor);
  _patchColor = patchColor;
  [self setNeedsDisplay];
  [self setNeedsLayout];
}

- (void)_updateValueViewControllerStyling
{
  const DEPortValueComponentStylingAttributes styling = [self _valueViewControllerStyling];
  [_portValueViewController updateStyle:styling];
  _portValueViewController.extendedViewBackgroundColor = styling.parentBackground;
}

- (void)_updateDotSelectionLayer
{
  _dotSelectionLayer.lineWidth = deColorEnabled() ? 1 : 2;
  _dotSelectionLayer.fillColor = [NSColor clearColor].CGColor;
  _dotSelectionLayer.position = {CGRectGetMidX(_portDotRect), CGRectGetMidY(_portDotRect)};

  _dotSelectionLayer.hidden = (!_hovered && !_isPortSelected);
  if (_dotSelectionLayer.hidden == YES) {
    return;
  }

  if (deColorEnabled()) {
    _dotSelectionLayer.strokeColor = deColorForPortContent(_isPortLooped, _isPortConnected, _hovered).CGColor;
  } else {
    NSColor *const portSelectionColor =
      _isPortSelected ? focusOutlineColor(_patchColor) : [NSColor fbeNodePortValueTextColor];
    _dotSelectionLayer.strokeColor = portSelectionColor.CGColor;
  }
}

- (void)_updateInnerDotLayer
{
  _innerDotLayer.position = {CGRectGetMidX(_portDotRect), CGRectGetMidY(_portDotRect)};
  if (deColorEnabled()) {
    _innerDotLayer.fillColor = deColorForPortContent(_isPortLooped, _isPortConnected, _hovered).CGColor;
  } else {
    _innerDotLayer.fillColor = innerDotLayerColor(_isPortLooped, _isPortConnected);
    _innerDotLayer.strokeColor = _isPortLooped ? [NSColor whiteColor].CGColor : nil;
    const CGFloat radius = _isPortLooped ? [DEStyle patchLoopedPortDotRadius] : [DEStyle patchPortDotRadius];
    if (_innerDotRadius != radius) {
      updateLayerCircleRadius(_innerDotLayer, radius);
      _innerDotRadius = radius;
    }
  }
}

static NSColor *deColorForPortContent(bool isPortLooped, bool isPortConnected, bool isHovered)
{
  if (isPortLooped) {
    return [DEColor iconGreen];
  } else if (isPortConnected) {
    return [DEColor iconBlue];
  } else {
    return [[NSColor tertiaryLabelColor] colorWithAlphaComponent:(isHovered ? 1. : .5)];
  }
}

static NSColor *deColorForPortText(bool isPortLooped, bool isPortConnected, bool isHovered)
{
  return [[NSColor labelColor] colorWithAlphaComponent:(isHovered ? 1. : .5)];
}

static CGColor *innerDotLayerColor(bool isPortLooped, bool isPortConnected)
{
  return [NSColor fbeForegroundDimmed].CGColor;
}

// return the selectablePortPaths, used to find next port value during tabbing
- (NSArray<DEComponentIndexPath *> *)selectablePortPaths
{
  if (_valueView) {
    return [self->_portValueViewController selectablePortPaths];
  }
  return [NSArray new];
}

#pragma mark - ComponentKit Hovering Bridge

#if DEBUG
static BOOL DESubclassOverridesSelector(Class superclass, Class subclass, SEL selector)
{
  Method superclassMethod = class_getInstanceMethod(superclass, selector);
  Method subclassMethod = class_getInstanceMethod(subclass, selector);
  IMP superclassIMP = superclassMethod ? method_getImplementation(superclassMethod) : NULL;
  IMP subclassIMP = subclassMethod ? method_getImplementation(subclassMethod) : NULL;
  return (superclassIMP != subclassIMP);
}

#endif

- (NSHashTable *)_ancestorSet:(NSView *)view
{
  NSHashTable *set = [NSHashTable hashTableWithOptions:NSHashTableStrongMemory | NSHashTableObjectPointerPersonality];

  while (view) {
    if (view.wantsLightweightMouseEnteredExitedEvents) {
#if DEBUG
      // We only want to do these checks in DEBUG as they are expensive.
      DEReportMustFixIfNot(
        DESubclassOverridesSelector(view.superclass, view.class, @selector(mouseEntered:)),
        @"%@ must override mouseEntered: if it wants simple mouse events to avoid event bubbling back up.",
        NSStringFromClass(view.class));
      DEReportMustFixIfNot(
        DESubclassOverridesSelector(view.superclass, view.class, @selector(mouseExited:)),
        @"%@ must override mouseExited: if it wants simple mouse events to avoid event bubbling back up.",
        NSStringFromClass(view.class));
#endif
      [set addObject:view];
    }

    // Stop at this host view, so we do not muck with views potentially owned by another host view.
    if (view == self) {
      break;
    }

    view = view.superview;
  }

  return set;
}

- (void)_processHoverWithEvent:(NSEvent *)event
                    isTopPatch:(BOOL)isTopPatch
          isDraggingConnection:(BOOL)isDraggingConnection
{
  CGPoint locationInSuperview = [self.superview convertPoint:event.locationInWindow fromView:nil];
  NSView *hit = isTopPatch && event.type != NSEventTypeMouseExited ? [self hitTest:locationInSuperview] : nil;

  BOOL shouldDismissExtendedPortView =
    [self.portViewDelegate shouldDismissExtendedPortViewUsingMouseLocation:event.locationInWindow];
  if (shouldDismissExtendedPortView) {
    [self closeExtendedValueView];
  }

  // If hovering over a portValueViewController, send delegate method
  BOOL allowNewAncestors = YES;
  // Only show extended port value view if the view we're hovering over is contained within
  // and extendable port view controller
  // Or for view controllers with nested view hierarchies (like the DEVecValueViewController),
  // check if the view we're hovering over is a DEExtendableTextField
  BOOL hitViewIsSubviewOfAnExtendableController =
    (_portValueViewController.view == hit || hit.superview == _portValueViewController.view);
  BOOL hitViewIsAnExtendableView = ([hit class] == [DEExtendableTextField class]);
  BOOL shouldShowExtendedPortView = ([_portValueViewController isExtendable] &&
                                     (hitViewIsSubviewOfAnExtendableController || hitViewIsAnExtendableView)) &&
    !isDraggingConnection;

  if (shouldShowExtendedPortView) {
    DEPortValueViewController *controller = _portValueViewController;
    NSUInteger componentIndex = NSNotFound;

    if ([_portValueViewController class] == [DEVecValueViewController class] ||
        [_portValueViewController class] == [DEAutocompleteVectorValueViewController class]) {
      // check the superview of the DEExtendableTextField and only call delegate function if its part of a vector controller
      NSView *containingView = hit.superview;
      componentIndex = [_portValueViewController componentIndexOfComponentView:containingView];
      controller = [_portValueViewController getPortValueViewControllerForComponentIndex:componentIndex];
    }
    if (controller) {
      [self.portViewDelegate hoveredOverPortValueViewController:controller componentIndex:componentIndex editing:NO];
    }
    allowNewAncestors = NO;
  }

  // If the hit view is the same, make sure that the corresponding component is the same, since the
  // view could be reused for a new component, leaving us in a weird state.
  if (const BOOL hitsAreSame = _hoverHitView == hit) {
    // If the view was reused, we should just mouseExited everything that we were in to make sure
    // that nothing is left in a hovered state.
    NSHashTable *oldAncestors = [self _ancestorSet:_hoverHitView];
    for (NSView *n in oldAncestors) {
      [n mouseExited:event];
    }

    // Reset state so that we will mouseEntered: into everything currently hovered.
    _hoverHitView = nil;
  }

  // Compute which views should receive mouseEntered: and mouseExited: when the hit view changes.
  if (_hoverHitView != hit) {
    _processingHover = YES;

    NSHashTable *newAncestors = allowNewAncestors ? [self _ancestorSet:hit] : nil;
    NSHashTable *oldAncestors = [self _ancestorSet:_hoverHitView];

    NSHashTable *entered = ({
      NSHashTable *t = [newAncestors copy];
      [t minusHashTable:oldAncestors];
      t;
    });
    NSHashTable *exited = ({
      NSHashTable *t = [oldAncestors copy];
      [t minusHashTable:newAncestors];
      t;
    });

    for (NSView *n in exited) {
      [n mouseExited:event];
    }
    for (NSView *n in entered) {
      [n mouseEntered:event];
    }

    if (hit != self) {
      _hoverHitView = hit;
    }

    _processingHover = NO;
  }
}

#pragma mark - DEPortValueViewControllerDelegate

- (void)closeExtendedValueView
{
  [self.portViewDelegate hoveredOverPortValueViewController:nil componentIndex:NSNotFound editing:NO];
}

- (BOOL)canEditCurrentContainer
{
  return (!self.portViewDelegate) || (self.portViewDelegate && [self.portViewDelegate canEditCurrentContainer]);
}

@end
