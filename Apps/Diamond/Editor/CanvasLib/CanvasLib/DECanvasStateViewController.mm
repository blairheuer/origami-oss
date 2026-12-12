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

#import "DECanvasStateViewController.h"

#import <DEDevice/DEDeviceInfo.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DECanvasClickGestureRecognizer.h>
#import <EngineBridge/DEEngineBridge.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DEPatchIndexPathModel.h>
#import <Renderer/DRGlobalEvaluator.h>
#import <Renderer/DRRenderer.h>
#import <Renderer/DRRendererEngineBridge.h>
#import <Renderer/DRRendererFactory.h>
#import <Utils/DLeakDetector.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEDoubleClickGestureRecognizer.h>
#import <ViewUtils/DERightClickGestureRecognizer.h>
#import <ViewUtils/NSMenu+DelayedPopUp.h>

#import "DECanvasResponder.h"
#import "DEPanGestureRecognizer.h"
#import "NSView+DECanvasAdditions.h"


NS_ASSUME_NONNULL_BEGIN

inline bool operator==(const CGRect &a, const CGRect &b)
{
  return CGRectEqualToRect(a, b);
}

@interface DECanvasStateViewController () <DRRendererDelegate, NSGestureRecognizerDelegate> {
  DRGlobalEvaluator *_globalEvaluator;
  DEEngineBridge *_editorEngineBridge;
  DEIdentifier _evaluatorID;
  DEIdentifier _artboardID;

  // Needed as an ivar to update zoom.
  DEPanGestureRecognizer *_layerGestureRecognizer;

  __weak id<DECanvasResponder> _canvasResponder;
  DECanvasStateModel *_state;
  DEDeviceInfo *_device;
  NSColor *_borderColor;
  CGFloat _zoomScale;
  BOOL _isLiveZooming;
  CGFloat _contentsScale;
  CGRect _rendererFrame;
  NSArray<NSNumber *> *_calloutLayers;
  DEPatchIndexPathModel *_topObservedInstancePath;
}

@end

@implementation DECanvasStateViewController

@dynamic view;

- (instancetype)init
{
  return [super initWithNibName:nil bundle:nil];
}

- (void)dealloc
{
  [self _teardownEvaluator];
}

#pragma mark - View

- (void)loadView
{
  auto *const view = [[DECanvasScreenView alloc] initWithFrame:CGRectZero];
  view.stateIdentifier = _state.stateID;
  view.canvasResponder = _canvasResponder;
  self.view = view;
}

- (void)viewDidLoad
{
  [self _setupEvaluator];
}

- (void)viewWillLayout
{
  self.view.borderColor = _borderColor;
  self.view.borderWidth = ceil(2 / _zoomScale);

  [self _updateRenderer];
}

- (void)_setStateNeedsUpdate
{
  // Avoid calling self.view to avoid loading the view before everything set.
  // If the view is not yet loaded, it will have layout scheduled when loaded.
  if (self.viewLoaded) {
    [self.view setNeedsLayout];
  }
}

#pragma mark - Props

- (void)setCanvasResponder:(id<DECanvasResponder>)canvasResponder
{
  DSetterReturnIfEqualObjects(_canvasResponder, canvasResponder);
  _canvasResponder = canvasResponder;
  // Update on view if already loaded.
  if (self.viewLoaded) {
    self.view.canvasResponder = _canvasResponder;
  }
  [self _setStateNeedsUpdate];
}

- (void)setEngineBridge:(nullable DEEngineBridge *)engineBridge
{
  DSetterReturnIfEqualObjects(_editorEngineBridge, engineBridge);
  _editorEngineBridge = engineBridge;
  [self _setStateNeedsUpdate];
}

- (void)setZoomLevel:(CGFloat)zoomLevel
{
  DSetterReturnIfSameValue(_zoomScale, zoomLevel);
  _zoomScale = zoomLevel; // Stored in _zoomScale
  [self _updateContentsScale];
  [self _setStateNeedsUpdate];
}

- (void)setDevice:(DEDeviceInfo *)device
{
  DSetterReturnIfEqualObjects(_device, device);
  _device = device;
  [self _updateContentsScale];
  [self _setStateNeedsUpdate];
}

- (void)_updateContentsScale
{
  const CGFloat contentsScale = MAX(_device.screenScale, _device.screenScale * _zoomScale);
  DSetterReturnIfSameValue(_contentsScale, contentsScale);
  _contentsScale = contentsScale;
  [self _setStateNeedsUpdate];
}

- (void)setBorderColor:(NSColor *)borderColor
{
  DSetterReturnIfEqualObjects(_borderColor, borderColor);
  _borderColor = borderColor;
  [self _setStateNeedsUpdate];
}

- (void)setCanvasState:(DECanvasStateModel *)canvasState
{
  DSetterReturnIfEqualObjects(_state, canvasState);
  _state = canvasState; // Stored in _state
  // Update on view if already loaded.
  if (self.viewLoaded) {
    self.view.stateIdentifier = _state.stateID;
  }
  [self _setStateNeedsUpdate];
}

- (void)setRendererFrame:(const CGRect &)rendererFrame
{
  DSetterReturnIfSameValue(_rendererFrame, rendererFrame);
  _rendererFrame = rendererFrame;
  [self _setStateNeedsUpdate];
}

- (void)setCalloutLayers:(nullable NSArray<NSNumber *> *)calloutLayers
{
  DSetterReturnIfEqualObjects(_calloutLayers, calloutLayers);
  _calloutLayers = calloutLayers;
  [self _setStateNeedsUpdate];
}

- (void)setTopObservedInstancePath:(nullable DEPatchIndexPathModel *)topObservedInstancePath
{
  DSetterReturnIfEqualObjects(_topObservedInstancePath, topObservedInstancePath);
  _topObservedInstancePath = topObservedInstancePath;
  [self _setStateNeedsUpdate];
}

- (void)setIsLiveZooming:(BOOL)isLiveZooming
{
  DSetterReturnIfSameValue(_isLiveZooming, isLiveZooming);
  _isLiveZooming = isLiveZooming;
  [self _setStateNeedsUpdate];
}

- (void)setPaused:(BOOL)paused
{
  _renderer.paused = paused;
}

- (BOOL)paused
{
  return _renderer.paused;
}

#pragma mark - Engine/Evaluator/Renderer Creation

- (void)_setupEvaluator
{
  // This logic is confusing, but seems related to actual states, which no longer exist.
  // Hopefully goes away as this gets cleaned up further.
  if (!_state.isComponent && _evaluatorID == DEIdentifierInvalid) {
    // Look up our upstream artboard so we can set the proper root for rendering
    _artboardID = _state.patchID;
  }

  _evaluatorID = _state.evaluatorID;

  auto __weak weakSelf = self;
  [_editorEngineBridge
    createEvaluatorWithID:_evaluatorID
               completion:^() {
                 dispatch_async(dispatch_get_main_queue(), ^{
                   if (auto strongSelf = weakSelf) {
                     if (strongSelf->_artboardID != DEIdentifierInvalid && !strongSelf->_state.isComponent) {
                       [strongSelf->_editorEngineBridge addArtboard:strongSelf->_artboardID];
                     }
                     [strongSelf _createRendererInView:strongSelf.view];
                     [strongSelf _updateRenderer];
                   }
                 });
               }];

  // Add gesture recognizers for this state
  // Click for selections
  const auto click = [[DECanvasClickGestureRecognizer alloc] initWithTarget:self action:@selector(stateMouseClicked:)];
  click.delegate = self;
  [self.view addGestureRecognizer:click];

  // Right click for contextual menus
  const auto rightClick = [[DERightClickGestureRecognizer alloc] initWithTarget:self
                                                                         action:@selector(stateRightClicked:)];
  rightClick.delegate = self;
  [self.view addGestureRecognizer:rightClick];

  // Dragging layers around
  _layerGestureRecognizer = [[DEPanGestureRecognizer alloc] initWithTarget:self action:@selector(stateMouseDragged:)];
  _layerGestureRecognizer.delegate = self;
  _layerGestureRecognizer.zoom = _renderer.zoomScale;
  [self.view addGestureRecognizer:_layerGestureRecognizer];

  // Double click gesture for entering groups
  const auto doubleClick = [[DEDoubleClickGestureRecognizer alloc] initWithTarget:self
                                                                           action:@selector(stateMouseDoubleClicked:)];
  doubleClick.delegate = self;
  [self.view addGestureRecognizer:doubleClick];
}

- (void)_teardownEvaluator
{
  [_renderer stopRunning];
  [_renderer.outputView removeFromSuperview];

  _renderer = nil;

  if (_globalEvaluator.evaluator != nil) {
    const bool cleanupTemporarySingleRendererEvaluator = _evaluatorID != DECanvasEvaluator;
    if (cleanupTemporarySingleRendererEvaluator) {
      // If this is a temporary Evaluator we created make sure the evaluator is released.
      [DLeakDetector monitor:_globalEvaluator.evaluator];
    }
    _globalEvaluator = nil;

    const DEIdentifier tmpArtboardIdentifier = _artboardID;
    const DEIdentifier tmpEvaluatorID = _evaluatorID;

    DEEngineBridge *tmpEditorEngineBridge = _editorEngineBridge;
    [_editorEngineBridge performOnEngineQueue:^{
      if (tmpArtboardIdentifier != DEIdentifierInvalid) {
        [tmpEditorEngineBridge removeArtboard:tmpArtboardIdentifier];
      }
      if (cleanupTemporarySingleRendererEvaluator) {
        [tmpEditorEngineBridge deleteEvaluatorWithID:tmpEvaluatorID];
      }
    }];
  }
}

- (void)_createRenderBridge
{
  DEReportMustFixIfNotNil(_globalEvaluator, @"Tried to create an evaluator when one already exists!");
  _globalEvaluator = [DRGlobalEvaluator globalEvaluatorForEngine:_editorEngineBridge
                                                     evaluatorID:_evaluatorID
                                                analyticsManager:nullptr];
  _globalEvaluator.evaluator.rendererEngineBridge.renderDisabledArtboards = YES;
}

- (void)_configureRenderer:(NSView *)view
{
  _renderer.shouldHandleMediaPlaybackAndCapture = NO; // Never in canvas!
  _renderer.delegate = self;
  _renderer.screenSize = _device.screenSize;
  _renderer.screenScale = _contentsScale;
  _renderer.outputView.frame = _rendererFrame;
  _renderer.shouldRasterize = NO;
  _renderer.isPreview = YES;

  // We can always set this because it will default to DEIdentifierInvalid which will just render the whole tree
  _renderer.renderRootIdentifier = _state.renderRootIdentifier;
  _renderer.rootIdentifier = _state.renderRootIdentifier != DEIdentifierInvalid ? _artboardID : DEIdentifierInvalid;

  [_renderer startRunning];


  [view addSubview:_renderer.outputView];
}

- (void)_createRendererInView:(NSView *)view
{
  [_renderer stopRunning];
  [self _createRenderBridge];

  auto __weak weakSelf = self;
  [DRRendererFactory createRendererOfClass:[DRRendererFactory preferredRendererClass]
                             withEvaluator:_globalEvaluator.evaluator
                                completion:^(DRRenderer *_Nullable renderer) {
                                  if (renderer) {
                                    if (auto strongSelf = weakSelf) {
                                      strongSelf->_renderer = renderer;
                                      [strongSelf _configureRenderer:view];
                                    }
                                  }
                                }];
}

- (void)_updateRenderer
{
  // Note: We currently always show the device in the default interface orientation, with the
  // corresponding device orientation.
  diamond::engine::InterfaceOrientation interfaceOrientation = _device.defaultInterfaceOrientation;
  diamond::engine::DeviceOrientation deviceOrientation =
    diamond::engine::deviceOrientationForInterfaceOrientation(interfaceOrientation);

  const CGRect rendererFrame = _rendererFrame;
  _renderer.outputView.frame = rendererFrame;

  const CGSize rendererViewFrameSize = rendererFrame.size;
  CGPoint rendererViewOffset = (CGPoint) {rendererViewFrameSize.width / 2, rendererViewFrameSize.height / 2};

  // Normally we would set the anchor point to the middle and rotate around that, but that messes up
  // the coordinates from gestures and such and makes interactions harder, so instead we will shift,
  // rotate, and shift back.
  CATransform3D t = CATransform3DIdentity;

  // For some reason we need to have a scale that is different to 1.0, for CALayer to kick in some of the magic on antialiasing.
  // any value either bigger or smaller works.
  // Otherwise, I think there must be some sort of validation that if equals to 1.0 not to do anything. But on 1x displays text and icons look terrible.
  t = CATransform3DMakeScale(1.0, 1.0, 1.00001);
  t = CATransform3DTranslate(t, -rendererViewOffset.x, -rendererViewOffset.y, 0.0);
  CGFloat rotation = rotationInRadians(deviceOrientation, interfaceOrientation);
  t = CATransform3DRotate(t, rotation, 0.0, 0.0, 1.0);
  t = CATransform3DTranslate(t, rendererViewOffset.x, rendererViewOffset.y, 0.0);
  _renderer.outputView.layer.transform = t;

  _renderer.screenSize = rendererViewFrameSize;
  _renderer.forceScreenSizeOnRootLayer = YES;
  _renderer.zoomScale = _zoomScale;

  if (!_isLiveZooming) {
    _renderer.screenScale = _contentsScale;
  }

  [_renderer setCalloutLayers:_calloutLayers];
  [_renderer setTopObservedInstancePath:_topObservedInstancePath];
  _renderer.calloutType = DRCalloutTypeSelection;

  [_globalEvaluator.evaluator threadSafeAccessUserInput:^(id<DRRendererUserInput> input) {
    input.deviceOrientation = deviceOrientation;
    input.interfaceOrientation = interfaceOrientation;
  }];

  // If our artboard doesn't match our cached artboard identifier then we need to update our current artboard
  const DEIdentifier causeForArtboard = _state.patchID;
  if (causeForArtboard != _artboardID) {
    const DEIdentifier oldArtboardID = _artboardID;
    _artboardID = causeForArtboard;
    DEEngineBridge *tmpEditorEngineBridge = _editorEngineBridge;
    auto __weak weakSelf = self;
    [_editorEngineBridge performOnEngineQueue:^{
      if (auto strongSelf = weakSelf) {
        if (oldArtboardID != DEIdentifierInvalid) {
          [tmpEditorEngineBridge removeArtboard:oldArtboardID];
        }

        if (strongSelf->_artboardID != DEIdentifierInvalid) {
          [tmpEditorEngineBridge addArtboard:strongSelf->_artboardID];
        }
      }
    }];
  }

  // Update the scale for the layer pan gesture recognizer.
  _layerGestureRecognizer.zoom = _renderer.zoomScale;

  // Update our render root identifier in case this has changed.
  _renderer.renderRootIdentifier = _state.renderRootIdentifier;
}

- (void)stopRunning
{
  [_renderer stopRunning];
}

#pragma mark - DRRendererDelegate

- (void)renderer:(DRRenderer *)renderer didRenderFrameNumber:(int64_t)frameNumber
{
  // Bail early if we don't have a state object anymore
  if (!_state) {
    return;
  }

  [_canvasResponder canvasUpdatedRenderer:_renderer frameNumber:frameNumber forState:_state.stateID];
}

- (void)renderer:(DRRenderer *)renderer updatedInfo:(DRRendererInfo *)info
{
}

- (void)renderer:(DRRenderer *)renderer updatedDeviceOrientation:(diamond::engine::DeviceOrientation)deviceOrientation
{
}

- (void)renderer:(DRRenderer *)renderer
  updatedInterfaceOrientation:(diamond::engine::InterfaceOrientation)interfaceOrientation
{
}

- (void)renderer:(DRRenderer *)renderer
  updatedSupportedDeviceOrientations:(diamond::engine::DeviceOrientationMask)supportedDeviceOrientations
{
}

- (void)renderer:(DRRenderer *)renderer
  updatedSupportedInterfaceOrientations:(diamond::engine::InterfaceOrientationMask)supportedInterfaceOrientations
{
}

- (void)renderer:(DRRenderer *)renderer
  updatedDefaultInterfaceOrientation:(diamond::engine::InterfaceOrientation)defaultInterfaceOrientation
{
}

#pragma mark - Gestures

- (void)stateMouseClicked:(DECanvasClickGestureRecognizer *)gr
{
  CGPoint renderPoint = [gr locationInView:_renderer.outputView];
  [_canvasResponder mouseClickedInState:_state.stateID renderer:_renderer withPoint:renderPoint gesture:gr];
}

- (void)stateRightClicked:(DERightClickGestureRecognizer *)gr
{
  CGPoint renderPoint = [gr locationInView:_renderer.outputView];
  NSMenu *menu = [_canvasResponder contextualMenuInState:_state.stateID
                                                renderer:_renderer
                                               withPoint:renderPoint
                                                 gesture:gr];
  if (!menu) {
    return;
  }

  const CGPoint popupLocation = [gr locationInView:gr.view];
  NSView *const view = gr.view;
  // A control-click is recognized during its mouse up, which can still dismiss the menu after one deferral.
  if (NSApp.currentEvent.type == NSEventTypeLeftMouseUp) {
    dispatch_async(dispatch_get_main_queue(), ^{
      [menu de_popUpMenuPositioningItem:nil atLocation:popupLocation inView:view];
    });
  } else {
    [menu de_popUpMenuPositioningItem:nil atLocation:popupLocation inView:view];
  }
}

- (void)stateMouseDoubleClicked:(DEDoubleClickGestureRecognizer *)gr
{
  CGPoint renderPoint = [gr locationInView:_renderer.outputView];
  [_canvasResponder mouseDoubleClickedInState:_state.stateID renderer:_renderer withPoint:renderPoint gesture:gr];
}

- (void)stateMouseDragged:(DEPanGestureRecognizer *)gr
{
  [_canvasResponder draggingUpdatedInState:_state.stateID
                                 withPoint:[gr locationInView:gr.view]
                                  renderer:_renderer
                                   gesture:gr];
}

- (BOOL)gestureRecognizer:(NSGestureRecognizer *)gestureRecognizer
  shouldRecognizeSimultaneouslyWithGestureRecognizer:(NSGestureRecognizer *)otherGestureRecognizer
{
  std::set<std::pair<SEL, SEL>> allowed {{@selector(stateMouseClicked:), @selector(stateMouseDragged:)},
                                         {@selector(stateMouseDoubleClicked:), @selector(stateMouseClicked:)}};

  return allowed.find({gestureRecognizer.action, otherGestureRecognizer.action}) != allowed.end();
}

- (BOOL)gestureRecognizer:(NSGestureRecognizer *)gestureRecognizer
  shouldRequireFailureOfGestureRecognizer:(NSGestureRecognizer *)otherGestureRecognizer
{
  if ([gestureRecognizer isKindOfClass:[DERightClickGestureRecognizer class]]) {
    // Right click gestures should only work if neither of the pan gestures are valid
    if ([otherGestureRecognizer isKindOfClass:[NSPanGestureRecognizer class]]) {
      return YES;
    }
  }
  if ([gestureRecognizer isKindOfClass:[DECanvasClickGestureRecognizer class]] &&
      [otherGestureRecognizer isKindOfClass:[DEDoubleClickGestureRecognizer class]]) {
    if ([(DEDoubleClickGestureRecognizer *)otherGestureRecognizer readyToRecognizeOnMouseUp]) {
      // Prevent the click recognizer from firing for a second time when a double-click occurs
      return YES;
    }
  }

  // The pan gesture is the one with the least priority. This is so that double clicking on a text layer for editing
  // gets priority over moving the layer
  if ([gestureRecognizer isKindOfClass:[DEPanGestureRecognizer class]] &&
      ([otherGestureRecognizer isKindOfClass:[DEDoubleClickGestureRecognizer class]] ||
       [otherGestureRecognizer isKindOfClass:[DECanvasClickGestureRecognizer class]])) {
    return YES;
  }

  return NO;
}

- (BOOL)gestureRecognizerShouldBegin:(NSGestureRecognizer *)gestureRecognizer
{
  return ![_canvasResponder canvasIsPanningOrZoomingToSelection];
}

- (BOOL)gestureRecognizer:(NSGestureRecognizer *)gestureRecognizer shouldAttemptToRecognizeWithEvent:(NSEvent *)event
{
  const std::set<SEL> selectorsToPrevent = {
    @selector(stateMouseClicked:),
    @selector(stateMouseDoubleClicked:),
    @selector(stateMouseDragged:),
  };
  if (selectorsToPrevent.find(gestureRecognizer.action) != selectorsToPrevent.end()) {
    return [self.view canvasGestureIsValidForEvent:event];
  }
  return YES;
}

@end

NS_ASSUME_NONNULL_END
