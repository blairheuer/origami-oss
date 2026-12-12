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

#import "DRCARenderLayerHost.h"

#import <RendererBase/DRGradientLayer.h>
#import <Utils/DESafeAccess.h>

#import "DRReflectiveContainerLayer.h"
#import "DRTextLayer.h"

NS_ASSUME_NONNULL_BEGIN

namespace {
void setSublayersIfNeeded(CALayer *layer, NSArray<CALayer *> *sublayers)
{
  NSArray<CALayer *> *resolvedSublayers = sublayers;
  if (resolvedSublayers.count == 0) {
    resolvedSublayers = nil;
  }

  NSArray *existingSublayers = layer.sublayers;
  if (![existingSublayers isEqualToArray:resolvedSublayers]) {
    layer.sublayers = resolvedSublayers;
  }
}

NSArray<CALayer *> *privateContentSublayersForLayer(CALayer<DRCALayerStorageProtocol> *layer)
{
  NSMutableArray<CALayer *> *privateSublayers = [NSMutableArray array];

  if (DRReflectiveContainerLayer *container = DESafeCastToClass(layer, DRReflectiveContainerLayer)) {
    [privateSublayers addObjectsFromArray:container.glassSublayers];
  } else if (DRCAShapeLayer *shapeLayer = DESafeCastToClass(layer, DRCAShapeLayer)) {
    if (shapeLayer.dr_gradientLayer) {
      [privateSublayers addObject:shapeLayer.dr_gradientLayer];
    }
    if (shapeLayer.dr_strokeGradientLayer) {
      [privateSublayers addObject:shapeLayer.dr_strokeGradientLayer];
    }
  } else if (DRTextLayer *textLayer = DESafeCastToClass(layer, DRTextLayer)) {
    if (textLayer.gradientMode) {
      if (textLayer.dr_backgroundLayer) {
        [privateSublayers addObject:textLayer.dr_backgroundLayer];
      }
      if (textLayer.dr_fillLayer) {
        [privateSublayers addObject:textLayer.dr_fillLayer];
      }
      if (textLayer.dr_strokeLayer) {
        [privateSublayers addObject:textLayer.dr_strokeLayer];
      }
    }
  } else if (DRCALayer *plainLayer = DESafeCastToClass(layer, DRCALayer)) {
    if (plainLayer.dr_gradientLayer) {
      [privateSublayers addObject:plainLayer.dr_gradientLayer];
    }
  }

  return [privateSublayers copy];
}

NSArray<CALayer *> *hostSublayers(CALayer<DRCALayerStorageProtocol> *contentLayer,
                                  DRCAHostLayer *hostLayer,
                                  DRCACompositingContinuityLayer *_Nullable continuityLayer,
                                  NSArray<CALayer<DRCALayerStorageProtocol> *> *modelSublayers)
{
  NSMutableArray<CALayer *> *resolvedSublayers = [NSMutableArray arrayWithObject:contentLayer];

  if (continuityLayer) {
    [resolvedSublayers addObject:continuityLayer];
  }

  [resolvedSublayers addObjectsFromArray:modelSublayers];

  if (hostLayer.dr_borderLayer) {
    [resolvedSublayers addObject:hostLayer.dr_borderLayer];
  }

  return [resolvedSublayers copy];
}

NSArray<CALayer *> *hostSublayersPreservingExistingChildren(CALayer<DRCALayerStorageProtocol> *contentLayer,
                                                            DRCAHostLayer *hostLayer,
                                                            DRCACompositingContinuityLayer *_Nullable continuityLayer)
{
  NSMutableArray<CALayer<DRCALayerStorageProtocol> *> *modelSublayers = [NSMutableArray array];
  for (CALayer *sublayer in hostLayer.sublayers ?: @[]) {
    if (sublayer == contentLayer || sublayer == continuityLayer || sublayer == hostLayer.dr_borderLayer) {
      continue;
    }

    id<DRCALayerStorageProtocol> storageLayer = DESafeCastToProtocol(sublayer, DRCALayerStorageProtocol);
    CALayer *typedLayer = DESafeCastToClass(storageLayer, CALayer);
    if (typedLayer != nil) {
      [modelSublayers addObject:static_cast<CALayer<DRCALayerStorageProtocol> *>(typedLayer)];
    }
  }

  return hostSublayers(contentLayer, hostLayer, continuityLayer, modelSublayers);
}

void synchronizeContinuityLayerGeometry(DRCAHostLayer *hostLayer,
                                        DRCACompositingContinuityLayer *_Nullable continuityLayer)
{
  if (continuityLayer == nil) {
    return;
  }

  continuityLayer.frame = hostLayer.bounds;
}

NSArray<CALayer *> *nonWrappedSublayersForLayer(CALayer<DRCALayerStorageProtocol> *layer,
                                                DRCACompositingContinuityLayer *_Nullable continuityLayer,
                                                NSArray<CALayer<DRCALayerStorageProtocol> *> *modelSublayers)
{
  NSMutableArray<CALayer *> *resolvedSublayers = [NSMutableArray array];

  if (DRReflectiveContainerLayer *container = DESafeCastToClass(layer, DRReflectiveContainerLayer)) {
    // Glass backdrop at the bottom; model children get appended above it.
    [resolvedSublayers addObjectsFromArray:container.glassSublayers];
  } else if (DRCAShapeLayer *shapeLayer = DESafeCastToClass(layer, DRCAShapeLayer)) {
    if (shapeLayer.dr_gradientLayer) {
      [resolvedSublayers addObject:shapeLayer.dr_gradientLayer];
    }
    if (shapeLayer.dr_strokeGradientLayer) {
      [resolvedSublayers addObject:shapeLayer.dr_strokeGradientLayer];
    }
  } else if (DRTextLayer *textLayer = DESafeCastToClass(layer, DRTextLayer)) {
    if (textLayer.gradientMode) {
      if (textLayer.dr_backgroundLayer) {
        [resolvedSublayers addObject:textLayer.dr_backgroundLayer];
      }
      if (textLayer.dr_fillLayer) {
        [resolvedSublayers addObject:textLayer.dr_fillLayer];
      }
      if (textLayer.dr_strokeLayer) {
        [resolvedSublayers addObject:textLayer.dr_strokeLayer];
      }
    }
  } else if (DRCALayer *plainLayer = DESafeCastToClass(layer, DRCALayer)) {
    if (plainLayer.dr_gradientLayer) {
      [resolvedSublayers insertObject:plainLayer.dr_gradientLayer atIndex:0];
    }
  }

  if (continuityLayer) {
    [resolvedSublayers addObject:continuityLayer];
  }

  [resolvedSublayers addObjectsFromArray:modelSublayers];

  if (layer.dr_borderLayer) {
    [resolvedSublayers addObject:layer.dr_borderLayer];
  }

  return [resolvedSublayers copy];
}
} // namespace

@implementation DRCARenderLayerHost

- (instancetype)initWithContentLayer:(CALayer<DRCALayerStorageProtocol> *)contentLayer
                           hostLayer:(nullable DRCAHostLayer *)hostLayer
                     continuityLayer:(nullable DRCACompositingContinuityLayer *)continuityLayer
                        wrapperLayer:(nullable DRCAWrapperLayer *)wrapperLayer
{
  if ((self = [super init])) {
    _contentLayer = contentLayer;
    _hostLayer = hostLayer;
    _continuityLayer = continuityLayer;
    _wrapperLayer = wrapperLayer;
    _wrapperLayer.dr_hostLayer = hostLayer;
    _layerToInsert = wrapperLayer ?: hostLayer ?: contentLayer;
    _effectsLayer = wrapperLayer ?: hostLayer ?: contentLayer;
    _contentChildrenLayer = hostLayer ?: contentLayer;
  }

  return self;
}

- (void)applyEffectTopology
{
  if (!self.wrapperLayer && !self.hostLayer) {
    return;
  }

  if (self.hostLayer) {
    synchronizeContinuityLayerGeometry(self.hostLayer, self.continuityLayer);
    setSublayersIfNeeded(self.contentLayer, privateContentSublayersForLayer(self.contentLayer));
    setSublayersIfNeeded(
      self.hostLayer, hostSublayersPreservingExistingChildren(self.contentLayer, self.hostLayer, self.continuityLayer));

    if (self.wrapperLayer) {
      NSMutableArray<CALayer *> *wrapperSublayers = [NSMutableArray arrayWithObject:self.hostLayer];
      if (self.wrapperLayer.dr_borderLayer) {
        [wrapperSublayers addObject:self.wrapperLayer.dr_borderLayer];
      }
      setSublayersIfNeeded(self.wrapperLayer, wrapperSublayers);
    }
    return;
  }

  NSMutableArray<CALayer *> *wrapperSublayers = [NSMutableArray arrayWithObject:self.contentLayer];
  if (self.wrapperLayer.dr_borderLayer) {
    [wrapperSublayers addObject:self.wrapperLayer.dr_borderLayer];
  }
  setSublayersIfNeeded(self.wrapperLayer, wrapperSublayers);
}

- (void)applyModelSublayers:(NSArray<CALayer<DRCALayerStorageProtocol> *> *)modelSublayers
{
  if (self.hostLayer) {
    synchronizeContinuityLayerGeometry(self.hostLayer, self.continuityLayer);
    setSublayersIfNeeded(self.contentLayer, privateContentSublayersForLayer(self.contentLayer));

    setSublayersIfNeeded(self.hostLayer,
                         hostSublayers(self.contentLayer, self.hostLayer, self.continuityLayer, modelSublayers));

    if (self.wrapperLayer) {
      NSMutableArray<CALayer *> *wrapperSublayers = [NSMutableArray arrayWithObject:self.hostLayer];
      if (self.wrapperLayer.dr_borderLayer) {
        [wrapperSublayers addObject:self.wrapperLayer.dr_borderLayer];
      }
      setSublayersIfNeeded(self.wrapperLayer, wrapperSublayers);
    }
    return;
  }

  if (self.wrapperLayer) {
    setSublayersIfNeeded(self.contentLayer,
                         nonWrappedSublayersForLayer(self.contentLayer, self.continuityLayer, modelSublayers));

    NSMutableArray<CALayer *> *wrapperSublayers = [NSMutableArray arrayWithObject:self.contentLayer];
    if (self.wrapperLayer.dr_borderLayer) {
      [wrapperSublayers addObject:self.wrapperLayer.dr_borderLayer];
    }
    setSublayersIfNeeded(self.wrapperLayer, wrapperSublayers);
    return;
  }

  setSublayersIfNeeded(self.contentLayer,
                       nonWrappedSublayersForLayer(self.contentLayer, self.continuityLayer, modelSublayers));
}

@end

NS_ASSUME_NONNULL_END
