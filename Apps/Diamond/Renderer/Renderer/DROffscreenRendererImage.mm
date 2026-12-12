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

#import "DROffscreenRendererImage.h"

#import <Renderer/DREvaluator.h>
#import <Renderer/DREvaluatorRenderer.h>
#import <Renderer/DRRenderer.h>
#import <Renderer/DRRendererEngineBridge.h>
#import <Renderer/DRRendererFactory.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@interface DROffscreenRendererImage ()
- (instancetype)_initWithRenderer:(DRRenderer *)renderer
                            scale:(CGFloat)scale
                       completion:(void (^)(DRImage *_Nullable image))completion NS_DESIGNATED_INITIALIZER;
@end

@implementation DROffscreenRendererImage {
  DRRenderer *_source;
  CGFloat _scale;
  void (^_Nullable _completion)(DRImage *_Nullable image);
  DRRenderer *_Nullable _copy;
}

+ (void)imageOfRenderer:(DRRenderer *)renderer
                  scale:(CGFloat)scale
             completion:(void (^)(DRImage *_Nullable image))completion
{
  [[[self alloc] _initWithRenderer:renderer scale:scale completion:completion] _start];
}

- (instancetype)_initWithRenderer:(DRRenderer *)renderer
                            scale:(CGFloat)scale
                       completion:(void (^)(DRImage *_Nullable image))completion
{
  self = [super init];
  if (self) {
    _source = renderer;
    _scale = scale;
    _completion = [completion copy];
  }
  return self;
}

// The blocks below keep the capture alive until it finishes.
- (void)_start
{
  DREvaluator *const evaluator = _source.evaluator;
  if (!evaluator) {
    [self _finish:nil];
    return;
  }
  [DRRendererFactory createRendererOfClass:[_source class]
                             withEvaluator:evaluator
                                completion:^(DRRenderer *_Nullable copy) {
                                  [self _didCreateCopy:copy];
                                }];
}

- (void)_didCreateCopy:(nullable DRRenderer *)copy
{
  if (!copy) {
    [self _finish:nil];
    return;
  }
  copy.screenSize = _source.screenSize;
  copy.screenScale = _source.screenScale;
  copy.shouldHandleMediaPlaybackAndCapture = NO;
  copy.isPreview = YES;
  _copy = copy;
  // From frame 0 the engine answers with the whole tree of its current frame, without stepping it.
  [_source.evaluator.rendererEngineBridge
                       requestFromFrame:0
               layersResponseFromEngine:^(std::shared_ptr<const diamond::WireRendererResponse> response) {
                 [self _didReceiveFrame:response];
               }
    callCompletionOnEngineCallbackQueue:NO];
}

- (void)_didReceiveFrame:(std::shared_ptr<const diamond::WireRendererResponse>)response
{
  DRRenderer *const copy = _copy;
  if (!response || !copy) {
    [self _finish:nil];
    return;
  }
  const auto &layers = response->getLayersResponse;
  [copy updateWithLayersResponse:layers renderState:layers.getRenderState()];
  [copy showVideoFramesOfRenderer:_source];
  [copy showMapsOfRenderer:_source
                completion:^{
                  [self _didShowMaps];
                }];
}

- (void)_didShowMaps
{
  [self _finish:[_copy compositedImageWithScale:_scale]];
}

- (void)_finish:(nullable DRImage *)image
{
  _copy = nil;
  DESafeCallBlock(_completion, image);
  _completion = nil;
}

@end

NS_ASSUME_NONNULL_END
