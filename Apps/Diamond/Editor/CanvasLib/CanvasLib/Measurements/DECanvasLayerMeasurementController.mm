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

#import "DECanvasLayerMeasurementController.h"

#import <DiamondPreferences/DEPreferences.h>
#import <Renderer/DRRenderer.h>
#import <Utils/NSEvent+DAdditions.h>

#import "DECanvasMeasuringView.h"

@implementation DECanvasLayerMeasurementController {
  DECanvasMeasuringView *_view;
  DRRenderer *_renderer;
  CGFloat _zoomScale;
  NSUInteger _loopIndex;
}

+ (BOOL)shouldShowMeasurementsWithEvent:(NSEvent *)event
{
  // Check if option is being held
  return event.optionIsDown;
}

- (instancetype)initWithRenderer:(DRRenderer *)renderer
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _renderer = renderer;

  return self;
}

- (void)beginMeasuringWithCapHeightBaseline:(BOOL)capHeightBaseline
{
  _view = [[DECanvasMeasuringView alloc] initWithRenderer:_renderer];
  _view.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  _view.useCapHeightBaseline = capHeightBaseline;
  [self _addViewToRenderer:_renderer];
}

- (void)endMeasuring
{
  [_view removeFromSuperview];
  _view = nil;
}

- (void)_addViewToRenderer:(DRRenderer *)renderer
{
  _view.frame = renderer.outputView.bounds;
  [renderer.outputView addSubview:_view];
}

// Main update method which should be called as the hover/zoom changes
- (void)updateMeasuringWithRenderer:(DRRenderer *)renderer
                selectedLayerModels:(NSArray<DECanvasLayerModel *> *)selectedLayers
                 focusedParentLayer:(DEIdentifier)focusedParentLayer
                       hoveredLayer:(DEIdentifier)hoveredLayer
                          zoomScale:(CGFloat)zoomScale
                          loopIndex:(NSUInteger)loopIndex
{
  if (renderer != _view.renderer) {
    [_view removeFromSuperview];
    [self _addViewToRenderer:renderer];
  }

  _view.renderer = renderer;
  _view.selectedLayers = selectedLayers;
  _view.focusedParentLayer = focusedParentLayer;
  _view.hoveredLayer = hoveredLayer;
  _view.zoomScale = zoomScale;
  _view.loopIndex = loopIndex;
}

- (void)forceUpdate
{
  [_view setNeedsDisplay];
}

- (void)updateMeasuringAfterFocusChange:(NSArray<DECanvasLayerModel *> *)selectedLayers
{
  _view.selectedLayers = selectedLayers;
  _view.hoveredLayer = DEIdentifierInvalid;
}

@end
