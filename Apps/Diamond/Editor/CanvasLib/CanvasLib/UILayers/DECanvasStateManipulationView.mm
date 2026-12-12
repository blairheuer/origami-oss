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

#import "DECanvasStateManipulationView.h"

#import <DEDevice/DEDeviceInfo.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>
#import <EditorLib/DEPortValuesManager.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DECommonPorts.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <Renderer/DREditingLayerInfo.h>
#import <Utils/DSetterDefines.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/types.h>
#import <diamond/utils/math.h>
#import <folly/MapUtil.h>

#import "DECanvasComponentStyle.h"
#import "DECanvasDeviceIconView.h"
#import "DECanvasEditingLayerInfo.h"
#import "DECanvasResizableGuidesView.h"
#import "DEContainerGuide.h"
#import "DELayerHandlesView.h"

#pragma mark - Operators/Helpers

inline bool operator==(const CGRect &a, const CGRect &b)
{
  return CGRectEqualToRect(a, b);
}

inline bool operator==(const CGSize &a, const CGSize &b)
{
  return CGSizeEqualToSize(a, b);
}

#pragma mark - DECanvasStateManipulationView

// We just shift this container to the left more than it will take to fill it and then
// align the items to the right.
static const CGFloat kDeviceContainerShift = 200;

@interface DECanvasStateManipulationView () <DELayerHandlesViewDelegate>
@end

@implementation DECanvasStateManipulationView {
  DYContainer *_root;
  DYView *_rootView;

  folly::F14FastMap<DEIdentifier, CGRect> _canvasStateFrames;
  folly::F14FastMap<DEIdentifier, CGSize> _naturalSizesOfArtboards;

  DELayerHandlesView *_stateHandlesView;
  DYNode *_stateHandlesNode;

  DECanvasResizableGuidesView *_stateGuide;
  DYNode *_stateGuideNode;

  DYContainer *_deviceContainer;
  DYLabel *_deviceLabel;
  DYNode *_deviceLabelNode;
  DECanvasDeviceIconView *_deviceIcon;
  DYNode *_deviceIconNode;

  DECanvasStateModel *_currentCanvasState;
  DEContainerGuide *_currentContainerGuide;
  DECanvasEditingLayerInfo *_currentBoundingRectInfo;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (self) {
    _zoomLevel = 1.; // Reasonable default to avoid division by zero.

    _rootView = [DYView new];
    _root = [DYContainer newWithView:_rootView];
    _root.origin = [DYPosition Zero];
    _root.size = [DYSize fromCGSize:frameRect.size];
    [self addSubview:_rootView];

    // Resizing handles
    _stateHandlesView = [[DELayerHandlesView alloc] initWithFrame:NSZeroRect];
    _stateHandlesView.widthSizable = YES;
    _stateHandlesView.heightSizable = YES;
    _stateHandlesView.active = YES;
    _stateHandlesView.hideOnDrag = YES;
    _stateHandlesView.delegate = self;
    _stateHandlesNode = [DYNode newWithView:_stateHandlesView];
    _stateHandlesNode.enable = NO;
    _stateHandlesNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
    [_root addChild:_stateHandlesNode];

    // State Guide
    _stateGuide = [[DECanvasResizableGuidesView alloc] initWithFrame:NSZeroRect];
    _stateGuide.color = [NSColor fbeCanvasGuideMainColor];
    _stateGuide.lineWidth = 1.;
    _stateGuideNode = [DYNode newWithView:_stateGuide];
    _stateGuideNode.enable = NO;
    [_root addChild:_stateGuideNode];

    // Device
    _deviceContainer = [DYContainer newWithView:[DYView new]];
    _deviceContainer.enable = NO;
    _deviceContainer.size = [DYSize W:[DYDimension Fixed:kDeviceContainerShift] H:DYDimension.Auto];
    _deviceContainer.direction = DYContainerDirectionHorizontal;
    _deviceContainer.alignment = DYAlignmentRight;
    [_root addChild:_deviceContainer];

    // Device Label
    _deviceLabel = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
    _deviceLabelNode = [DYNode newWithView:_deviceLabel];
    _deviceLabelNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
    [_deviceContainer addChild:_deviceLabelNode];

    // Device Icon
    _deviceIcon = [[DECanvasDeviceIconView alloc] initWithFrame:NSZeroRect];
    _deviceIcon.color = [NSColor fbeCanvasGuideMainColor];
    _deviceIconNode = [DYNode newWithView:_deviceIcon];
    _deviceIconNode.size = [DYSize W:[DYDimension Fixed:20] H:[DYDimension Fixed:20]];
    [_deviceContainer addChild:_deviceIconNode];
  }
  return self;
}

- (NSView *)hitTest:(NSPoint)aPoint
{
  // Ignore hits to this view itself or root view, allow those to pass-through.
  NSView *const hit = [super hitTest:aPoint];
  return (hit != self && hit != _rootView) ? hit : nil;
}

- (void)setFrame:(NSRect)frame
{
  [super setFrame:frame];
  _root.size = [DYSize fromCGSize:frame.size];
}

- (void)setComposition:(DEComposition *)composition
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_composition, composition);
  _composition = [composition copy];
  [self setNeedsLayout];
}

- (void)setPortValuesManager:(nullable DEPortValuesManager *)portValuesManager
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_portValuesManager,
                                                                                        portValuesManager);
  _portValuesManager = portValuesManager;
  [self setNeedsLayout];
}

- (void)setZoomLevel:(CGFloat)zoomLevel
{
  DSetterReturnIfSameValue(_zoomLevel, zoomLevel);
  _zoomLevel = zoomLevel;
  [self setNeedsLayout];
}

- (void)setStateIsBeingResized:(BOOL)stateIsBeingResized
{
  DSetterReturnIfSameValue(_stateIsBeingResized, stateIsBeingResized);
  _stateIsBeingResized = stateIsBeingResized;
  _stateHandlesView.beingDragged = _stateIsBeingResized;
  [self setNeedsLayout];
}

- (void)setStyle:(DECanvasComponentStyle *)style
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_style, style);
  _style = style;
  [self setNeedsLayout];
}

- (void)setDevice:(DEDeviceInfo *)device
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_device, device);
  _device = device;
  [self setNeedsLayout];
}

- (void)setCanvasStateFrames:(const folly::F14FastMap<DEIdentifier, CGRect> &)canvasStateFrames
{
  DSetterReturnIfSameValue(_canvasStateFrames, canvasStateFrames);
  _canvasStateFrames = canvasStateFrames;
  [self setNeedsLayout];
}

- (void)setNaturalSizesOfArtboards:(const folly::F14FastMap<DEIdentifier, CGSize> &)naturalSizesOfArtboards
{
  DSetterReturnIfSameValue(_naturalSizesOfArtboards, naturalSizesOfArtboards);
  _naturalSizesOfArtboards = naturalSizesOfArtboards;
  [self setNeedsLayout];
}

- (CGRect)_stateFrameForState:(DECanvasStateModel *)state
{
  CGRect stateFrame = _canvasStateFrames.at(state.stateID);

  if (diamond::math::FloatIsZero(state.resizableSize.width)) {
    stateFrame.size.width = stateFrame.size.width / _zoomLevel;
  } else {
    stateFrame.size.width = state.resizableSize.width;
  }

  if (diamond::math::FloatIsZero(state.resizableSize.height)) {
    stateFrame.size.height = stateFrame.size.height / _zoomLevel;
  } else {
    stateFrame.size.height = state.resizableSize.height;
  }

  return stateFrame;
}

- (CGSize)_componentSizeForState:(DECanvasStateModel *)state
{
  CGSize componentSize = folly::get_default(_naturalSizesOfArtboards, state.stateID, CGSizeZero);

  DEPatchContainer *const component = [_composition findContainer:state.patchID];
  DEPatchInstance *const mainComponentLayerInstance = [component findPatchWithIdentifier:state.renderRootIdentifier];
  DEPortModel *const sizePort = [mainComponentLayerInstance findInputPortWithTag:DELayerPortTag::Size];
  DEValue *const sizeVal = self.portValuesManager.portValues[@(sizePort.identifier)];

  if (sizeVal) {
    diamond::engine::DimensionVec2 initialDimensionVec2 = sizeVal.dimensionVec2Value;
    if (initialDimensionVec2.x.type == diamond::engine::DimensionType::GROW) {
      componentSize.width = 0.0;
    }

    if (initialDimensionVec2.y.type == diamond::engine::DimensionType::GROW) {
      componentSize.height = 0.0;
    }
  }

  return componentSize;
}

- (void)layout
{
  [super layout];

  _currentCanvasState = [_composition.canvasStates
    de_firstObjectPassingTest:^BOOL(DECanvasStateModel *_Nonnull candidateState, NSUInteger idx, BOOL *_Nonnull stop) {
      return [_style stateFocused:candidateState] && [_style stateSelected:candidateState];
    }];

  const BOOL hasCurrentCanvasState = _currentCanvasState != nil;

  _stateHandlesNode.enable = hasCurrentCanvasState;

  if (!hasCurrentCanvasState) {
    _currentContainerGuide = nil;
    _currentBoundingRectInfo = nil;
    return;
  }

  const CGRect stateFrame = [self _stateFrameForState:_currentCanvasState];
  _stateHandlesNode.origin = [DYPosition fromCGPoint:stateFrame.origin];

  BOOL guidesAvailable = YES;
  if (_currentCanvasState.isComponent) {
    const CGSize componentSize = [self _componentSizeForState:_currentCanvasState];
    _currentContainerGuide = [DEContainerGuide containerGuide:_currentCanvasState.name
                                                         size:componentSize
                                                     withType:kDEContainerGuideTypeComponent];
    // Components only have guides if neither dimension is 0/auto.
    guidesAvailable =
      !diamond::math::FloatIsZero(componentSize.width) && !diamond::math::FloatIsZero(componentSize.height);
  } else {
    _currentContainerGuide = [DEContainerGuide containerGuideFromDevice:_device];
  }

  // Most of the properties are not relevant for this case, so we're just filling it with default values.
  DREditingLayerInfo *const info = [DREditingLayerInfo infoWithBoundingRectInRoot:stateFrame
                                                  untransformedBoundingRectInRoot:stateFrame
                                                         parentBoundingRectInRoot:stateFrame
                                                           textBoundingRectInRoot:stateFrame
                                                               transformsFromRoot:CATransform3DIdentity
                                                                         position:diamond::engine::FloatVec3Zero
                                                                      anchorPoint:diamond::engine::FloatVec2Zero
                                                                       pivotPoint:diamond::engine::FloatVec3Zero
                                                                         rotation:diamond::engine::FloatVec3Zero
                                                                            scale:diamond::engine::FloatVec3Ones];

  _currentBoundingRectInfo = [DECanvasEditingLayerInfo infoWithRendererBoundingRectInfo:info
                                                                   transformFromContent:CGAffineTransformIdentity];
  _stateHandlesView.boundingRectInfo = _currentBoundingRectInfo;
  _stateHandlesView.zoomLevel = _zoomLevel;
  _stateHandlesView.layerOrStateID = _currentCanvasState.stateID;

  const BOOL showGuides = _stateIsBeingResized && guidesAvailable;
  _stateGuideNode.enable = showGuides;
  if (showGuides) {
    _stateGuideNode.origin = [DYPosition fromCGPoint:stateFrame.origin];
    _stateGuideNode.size = [DYSize W:[DYDimension Fixed:(_currentContainerGuide.size.width * _zoomLevel)]
                                   H:[DYDimension Fixed:(_currentContainerGuide.size.height * _zoomLevel)]];
  }

  const BOOL showDevice = showGuides && _currentContainerGuide.type != kDEContainerGuideTypeComponent;
  _deviceContainer.enable = showDevice;
  if (showDevice) {
    NSFont *const deviceFont = [NSFont fbeCanvasGuideFont];
    _deviceContainer.origin =
      [DYPosition X:(stateFrame.origin.x - kDeviceContainerShift)
                  Y:(stateFrame.origin.y + (_currentContainerGuide.size.height * _zoomLevel) - 10)];
    _deviceIcon.deviceType = _currentContainerGuide.type;
    [_deviceLabel setAttributedString:[[NSAttributedString alloc]
                                        initWithString:_currentContainerGuide.name
                                            attributes:@{
                                              NSFontAttributeName : deviceFont,
                                              NSForegroundColorAttributeName : [NSColor fbeCanvasGuideMainColor],
                                            }]];
  }

  [_root layoutIfNeeded];
}

#pragma mark - DELayerHandlesViewDelegate

inline CGSize floorSize(const CGSize &size, const CGFloat fraction)
{
  return CGSizeMake(floor(size.width * fraction) / fraction, floor(size.height * fraction) / fraction);
}

inline bool snappingSizeWithFeedback(CGSize &size, const CGFloat tolerance, DEContainerGuide *const containerGuide)
{
  bool feedback = false;
  // round down by half point.
  size = floorSize(size, 1.0);

  // We check if the current size lies within the range of the device size based on the tolerance.
  // also, checking that the container guide has a size.
  if (diamond::math::FloatsEqualWithTolerance(size.width, containerGuide.size.width, tolerance) &&
      !diamond::math::FloatIsZero(containerGuide.size.width)) {
    // If the current value is within 1pt we're most likely already snapped, no need to alert the haptic engine
    feedback = !diamond::math::FloatsEqualWithTolerance(size.width, containerGuide.size.width, 1.0) || feedback;
    size.width = containerGuide.size.width;
  }

  if (diamond::math::FloatsEqualWithTolerance(size.height, containerGuide.size.height, tolerance) &&
      !diamond::math::FloatIsZero(containerGuide.size.height)) {
    feedback = !diamond::math::FloatsEqualWithTolerance(size.height, containerGuide.size.height, 1.0) || feedback;
    size.height = containerGuide.size.height;
  }

  return feedback;
}

inline void sendHapticFeedback(const bool shouldProvideHapticFeedback)
{
  static bool isHapticFeedbackNotRepeated = true;

  if (shouldProvideHapticFeedback && isHapticFeedbackNotRepeated) {
    isHapticFeedbackNotRepeated = false;
    [[NSHapticFeedbackManager defaultPerformer] performFeedbackPattern:NSHapticFeedbackPatternAlignment
                                                       performanceTime:NSHapticFeedbackPerformanceTimeDefault];
  }

  isHapticFeedbackNotRepeated = !shouldProvideHapticFeedback;
}

- (void)handlesView:(DELayerHandlesView *)handlesView resize:(CGRect)rect gesture:(NSGestureRecognizer *)gesture
{
  CGSize newSize = rect.size;

  const CGFloat snapTolerance = 8.;
  bool shouldProvideHapticFeedback = snappingSizeWithFeedback(newSize, snapTolerance, _currentContainerGuide);
  sendHapticFeedback(shouldProvideHapticFeedback);

  if (diamond::math::FloatsEqual(_currentContainerGuide.size.width, newSize.width) &&
      !diamond::math::FloatIsZero(_currentContainerGuide.size.width)) {
    newSize.width = 0;
  }

  if (diamond::math::FloatsEqual(_currentContainerGuide.size.height, newSize.height) &&
      !diamond::math::FloatIsZero(_currentContainerGuide.size.height)) {
    newSize.height = 0;
  }

  [self.canvasResponder resizedCanvasState:handlesView.layerOrStateID withSize:newSize gesture:gesture];
}

- (void)handlesView:(DELayerHandlesView *)handlesView rotate:(CGFloat)rotation gesture:(NSGestureRecognizer *)gesture
{
}

- (void)handlesView:(DELayerHandlesView *)handlesView addInteractionClicked:(NSClickGestureRecognizer *)gesture
{
}

- (BOOL)handlesView:(DELayerHandlesView *)handlesView shouldDisplayHandle:(DELayerHandle)handle
{
  // Only let you drag right or down (or both).
  return handle == DELayerHandleMidRight || handle == DELayerHandleBottomCenter || handle == DELayerHandleBottomRight;
}

- (BOOL)handlesView:(DELayerHandlesView *)handlesView shouldEnableAction:(DELayerHandleAction)action
{
  return NO;
}

@end
