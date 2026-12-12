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

#import "DRCARenderLayerHostCoordinator.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/DESafeAccess.h>

#import "DRCACompositingContinuityLayer.h"
#import "DRCAHostLayer.h"
#import "DRCALayer.h"
#import "DRCALayerPropertyState.h"
#import "DRCAWrapperLayer.h"

NS_ASSUME_NONNULL_BEGIN

namespace {
BOOL shouldUseHostLayerForContinuity(CALayer<DRCALayerStorageProtocol> *contentLayer)
{
  return ![contentLayer isKindOfClass:DRCATransformLayer.class];
}

DRCAHostLayer *_Nullable existingHostLayer(CALayer<DRCALayerStorageProtocol> *contentLayer,
                                           DRCAWrapperLayer *_Nullable wrapperLayer,
                                           BOOL needsHostLayerForContinuity)
{
  if (wrapperLayer.dr_hostLayer != nil) {
    return wrapperLayer.dr_hostLayer;
  }

  if (needsHostLayerForContinuity) {
    if (DRCAHostLayer *superlayerHost = DESafeCastToClass(contentLayer.superlayer, DRCAHostLayer)) {
      if (superlayerHost.dr_patchIndexPath == contentLayer.dr_patchIndexPath) {
        return superlayerHost;
      }
    }
  }

  if (wrapperLayer != nil) {
    for (CALayer *sublayer in wrapperLayer.sublayers ?: @[]) {
      if (DRCAHostLayer *hostLayer = DESafeCastToClass(sublayer, DRCAHostLayer)) {
        return hostLayer;
      }
    }
  }

  return nil;
}

DRCACompositingContinuityLayer *_Nullable existingContinuityLayer(CALayer *_Nullable continuityParentLayer)
{
  for (CALayer *sublayer in continuityParentLayer.sublayers ?: @[]) {
    if (DRCACompositingContinuityLayer *continuityLayer = DESafeCastToClass(sublayer, DRCACompositingContinuityLayer)) {
      return continuityLayer;
    }
  }

  return nil;
}

void initializeStorageStateIfNeeded(CALayer<DRCALayerStorageProtocol> *layer)
{
  if (layer.dr_propertyState == nil) {
    layer.dr_propertyState = [DRCALayerPropertyState new];
  }
}
} // namespace

@implementation DRCARenderLayerHostCoordinator

+ (DRCARenderLayerHost *)hostForContentLayer:(CALayer<DRCALayerStorageProtocol> *)contentLayer
                        needsContinuityLayer:(BOOL)needsContinuityLayer
                                wrapperLayer:(nullable CALayer<DRCALayerStorageProtocol> *)wrapperLayer
{
  const BOOL needsHostLayerForContinuity = needsContinuityLayer && shouldUseHostLayerForContinuity(contentLayer);
  DRCAWrapperLayer *typedWrapperLayer = nil;

  if (wrapperLayer != nil) {
    typedWrapperLayer = DESafeCastToClass(wrapperLayer, DRCAWrapperLayer);
    DEReportMustFixIfNil(typedWrapperLayer, @"Expected wrapper layers to use DRCAWrapperLayer");
  }

  DRCAHostLayer *hostLayer = existingHostLayer(contentLayer, typedWrapperLayer, needsHostLayerForContinuity);
  if (needsHostLayerForContinuity && hostLayer == nil) {
    hostLayer = [DRCAHostLayer new];
  }
  if (hostLayer != nil) {
    initializeStorageStateIfNeeded(hostLayer);
  }

  DRCACompositingContinuityLayer *continuityLayer = nil;
  if (needsContinuityLayer) {
    CALayer *continuityParentLayer = hostLayer ?: contentLayer;
    continuityLayer = existingContinuityLayer(continuityParentLayer);
    if (needsContinuityLayer && continuityLayer == nil) {
      continuityLayer = [[DRCACompositingContinuityLayer alloc] init];
    }
    if (continuityLayer != nil) {
      initializeStorageStateIfNeeded(continuityLayer);
    }
  }

  return [[DRCARenderLayerHost alloc] initWithContentLayer:contentLayer
                                                 hostLayer:hostLayer
                                           continuityLayer:continuityLayer
                                              wrapperLayer:typedWrapperLayer];
}

@end

NS_ASSUME_NONNULL_END
