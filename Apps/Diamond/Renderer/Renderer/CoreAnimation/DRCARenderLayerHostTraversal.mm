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

#import "DRCARenderLayerHostTraversal.h"

#import <EngineTypeAdapter/objc_interop.h>
#import <RendererBase/DRGradientLayer.h>
#import <Utils/DESafeAccess.h>

#import "DRAVPlayerLayer.h"
#import "DRArtLayer.h"
#import "DRCACompositingContinuityLayer.h"
#import "DRCAHostLayer.h"
#import "DRCALayer.h"
#import "DRCAWrapperLayer.h"
#import "DRCloneLayer.h"
#import "DRKeyframes1Layer.h"
#import "DRKeyframesLayer.h"
#import "DRLottieLayer.h"
#import "DRMapLayer.h"
#import "DRReflectiveContainerLayer.h"
#import "DRReflectiveLayer.h"
#import "DRShaderLayer.h"
#import "DRTextLayer.h"
#import "DRVideoLayer.h"

NS_ASSUME_NONNULL_BEGIN

namespace {
CALayer<DRCALayerStorageProtocol> *_Nullable typedStorageLayer(CALayer *layer)
{
  id<DRCALayerStorageProtocol> storageLayer = DESafeCastToProtocol(layer, DRCALayerStorageProtocol);
  if (storageLayer == nil) {
    return nil;
  }

  CALayer *typedLayer = DESafeCastToClass(storageLayer, CALayer);
  return static_cast<CALayer<DRCALayerStorageProtocol> *>(typedLayer);
}

BOOL isPrivateContentSupportLayer(CALayer<DRCALayerStorageProtocol> *candidate,
                                  CALayer<DRCALayerStorageProtocol> *contentLayer)
{
  if ([candidate isKindOfClass:DRCACompositingContinuityLayer.class]) {
    return YES;
  }

  if (candidate == contentLayer.dr_borderLayer) {
    return YES;
  }

  if (DRReflectiveContainerLayer *container = DESafeCastToClass(contentLayer, DRReflectiveContainerLayer)) {
    return [container.glassSublayers containsObject:candidate];
  }

  if (DRCAShapeLayer *shapeLayer = DESafeCastToClass(contentLayer, DRCAShapeLayer)) {
    return candidate == shapeLayer.dr_gradientLayer || candidate == shapeLayer.dr_strokeGradientLayer;
  }

  if (DRTextLayer *textLayer = DESafeCastToClass(contentLayer, DRTextLayer)) {
    return candidate == textLayer.dr_backgroundLayer || candidate == textLayer.dr_fillLayer ||
      candidate == textLayer.dr_strokeLayer;
  }

  if (DRCALayer *plainLayer = DESafeCastToClass(contentLayer, DRCALayer)) {
    return candidate == plainLayer.dr_gradientLayer;
  }

  return NO;
}

NSArray<CALayer<DRCALayerStorageProtocol> *> *
modelChildrenForContentLayer(CALayer<DRCALayerStorageProtocol> *contentLayer)
{
  if (DRCALayerHasOpaquePrivateSublayers(contentLayer)) {
    return @[];
  }

  if (DRShaderLayer *shaderLayer = DESafeCastToClass(contentLayer, DRShaderLayer)) {
    return shaderLayer.shaderChildLayers ?: @[];
  }

  NSMutableArray<CALayer<DRCALayerStorageProtocol> *> *children = [NSMutableArray array];
  for (CALayer *sublayer in contentLayer.sublayers ?: @[]) {
    CALayer<DRCALayerStorageProtocol> *typedSublayer = typedStorageLayer(sublayer);
    if (typedSublayer == nil || isPrivateContentSupportLayer(typedSublayer, contentLayer)) {
      continue;
    }
    [children addObject:typedSublayer];
  }

  return [children copy];
}

DRCAHostLayer *_Nullable hostLayerForWrapperLayer(DRCAWrapperLayer *wrapperLayer)
{
  if (wrapperLayer.dr_hostLayer != nil) {
    return wrapperLayer.dr_hostLayer;
  }

  for (CALayer *sublayer in wrapperLayer.sublayers ?: @[]) {
    if (DRCAHostLayer *hostLayer = DESafeCastToClass(sublayer, DRCAHostLayer)) {
      return hostLayer;
    }
  }

  return nil;
}

NSArray<CALayer<DRCALayerStorageProtocol> *> *modelChildrenForHostLayer(DRCAHostLayer *hostLayer)
{
  NSMutableArray<CALayer<DRCALayerStorageProtocol> *> *children = [NSMutableArray array];
  BOOL skippedContentLayer = NO;
  CALayer<DRCALayerStorageProtocol> *contentLayer = nil;

  for (CALayer *sublayer in hostLayer.sublayers ?: @[]) {
    CALayer<DRCALayerStorageProtocol> *typedSublayer = typedStorageLayer(sublayer);
    if (typedSublayer == nil) {
      continue;
    }

    if (!skippedContentLayer) {
      skippedContentLayer = YES;
      contentLayer = typedSublayer;
      continue;
    }

    if ([typedSublayer isKindOfClass:DRCACompositingContinuityLayer.class]) {
      continue;
    }

    if (typedSublayer == hostLayer.dr_borderLayer) {
      continue;
    }

    [children addObject:typedSublayer];
  }

  if (DRShaderLayer *shaderLayer = DESafeCastToClass(contentLayer, DRShaderLayer)) {
    return shaderLayer.shaderChildLayers ?: @[];
  }

  return [children copy];
}

CALayer<DRCALayerStorageProtocol> *_Nullable contentLayerForWrapperLayer(DRCAWrapperLayer *wrapperLayer)
{
  if (DRCAHostLayer *hostLayer = hostLayerForWrapperLayer(wrapperLayer)) {
    for (CALayer *sublayer in hostLayer.sublayers ?: @[]) {
      CALayer<DRCALayerStorageProtocol> *typedSublayer = typedStorageLayer(sublayer);
      if (typedSublayer != nil) {
        return typedSublayer;
      }
    }
    return nil;
  }

  for (CALayer *sublayer in wrapperLayer.sublayers ?: @[]) {
    CALayer<DRCALayerStorageProtocol> *typedSublayer = typedStorageLayer(sublayer);
    if (typedSublayer == nil || typedSublayer == wrapperLayer.dr_borderLayer) {
      continue;
    }
    return typedSublayer;
  }

  return nil;
}

BOOL findLayerByLegacyIdentifier(CALayer<DRCALayerStorageProtocol> *layer,
                                 DRIdentifier patchID,
                                 NSUInteger loopIndex,
                                 CALayer<DRCALayerStorageProtocol> *_Nullable *_Nullable parentOut,
                                 CALayer<DRCALayerStorageProtocol> *_Nullable *_Nullable foundOut)
{
  DRIdentifier identifier = layer.dr_patchIndexPath.legacyPatchID();
  NSUInteger identifierLoopIndex = layer.dr_patchIndexPath.legacyLoopIndex();
  if (identifier == patchID && identifierLoopIndex == loopIndex) {
    if (foundOut != nullptr) {
      *foundOut = layer;
    }
    return YES;
  }

  for (CALayer<DRCALayerStorageProtocol> *child in DRCASemanticSublayers(layer)) {
    if (findLayerByLegacyIdentifier(child, patchID, loopIndex, parentOut, foundOut)) {
      if (parentOut != nullptr && *parentOut == nil) {
        *parentOut = layer;
      }
      return YES;
    }
  }

  return NO;
}

BOOL findLayerByPatchIndexPath(CALayer<DRCALayerStorageProtocol> *layer,
                               const diamond::engine::PatchIndexPath &layerPath,
                               CALayer<DRCALayerStorageProtocol> *_Nullable *_Nullable parentOut,
                               CALayer<DRCALayerStorageProtocol> *_Nullable *_Nullable foundOut)
{
  if (layer.dr_patchIndexPath == layerPath) {
    if (foundOut != nullptr) {
      *foundOut = layer;
    }
    return YES;
  }

  for (CALayer<DRCALayerStorageProtocol> *child in DRCASemanticSublayers(layer)) {
    if (findLayerByPatchIndexPath(child, layerPath, parentOut, foundOut)) {
      if (parentOut != nullptr && *parentOut == nil) {
        *parentOut = layer;
      }
      return YES;
    }
  }

  return NO;
}
} // namespace

BOOL DRCALayerHasOpaquePrivateSublayers(CALayer *layer)
{
  return [layer isKindOfClass:DRAVPlayerLayer.class] || [layer isKindOfClass:DRGradientLayer.class] ||
    [layer isKindOfClass:DRKeyframes1Layer.class] || [layer isKindOfClass:DRKeyframesLayer.class] ||
    [layer isKindOfClass:DRLottieLayer.class] || [layer isKindOfClass:DRArtLayer.class] ||
    [layer isKindOfClass:DRCloneLayer.class] || [layer isKindOfClass:DRReflectiveLayer.class] ||
    [layer isKindOfClass:DRVideoLayer.class] || [layer isKindOfClass:DRMapLayer.class];
}

NSArray<CALayer<DRCALayerStorageProtocol> *> *DRCASemanticSublayers(CALayer<DRCALayerStorageProtocol> *layer)
{
  if (DRCALayerHasOpaquePrivateSublayers(layer)) {
    return @[];
  }

  if (DRCAWrapperLayer *wrapperLayer = DESafeCastToClass(layer, DRCAWrapperLayer)) {
    if (DRCAHostLayer *hostLayer = hostLayerForWrapperLayer(wrapperLayer)) {
      return modelChildrenForHostLayer(hostLayer);
    }

    CALayer<DRCALayerStorageProtocol> *contentLayer = contentLayerForWrapperLayer(wrapperLayer);
    if (contentLayer != nil) {
      return modelChildrenForContentLayer(contentLayer);
    }

    return @[];
  }

  if (DRCAHostLayer *hostLayer = DESafeCastToClass(layer, DRCAHostLayer)) {
    return modelChildrenForHostLayer(hostLayer);
  }

  return modelChildrenForContentLayer(layer);
}

CALayer<DRCALayerStorageProtocol> *_Nullable DRCASemanticFindLayerByLegacyIdentifier(
  CALayer<DRCALayerStorageProtocol> *root, DRIdentifier patchID, NSUInteger loopIndex)
{
  if (patchID == 0) {
    return nil;
  }

  CALayer<DRCALayerStorageProtocol> *foundLayer = nil;
  findLayerByLegacyIdentifier(root, patchID, loopIndex, nullptr, &foundLayer);
  return foundLayer;
}

CALayer<DRCALayerStorageProtocol> *_Nullable DRCASemanticFindLayerByPatchIndexPath(
  CALayer<DRCALayerStorageProtocol> *root, const diamond::engine::PatchIndexPath &layerPath)
{
  if (layerPath.empty()) {
    return nil;
  }

  CALayer<DRCALayerStorageProtocol> *foundLayer = nil;
  findLayerByPatchIndexPath(root, layerPath, nullptr, &foundLayer);
  return foundLayer;
}

NSArray<CALayer<DRCALayerStorageProtocol> *> *
DRCASemanticFindLoopedLayersOf(CALayer<DRCALayerStorageProtocol> *root,
                               const diamond::engine::PatchIndexPath &layerPath)
{
  if (layerPath.empty()) {
    return @[];
  }

  CALayer<DRCALayerStorageProtocol> *parentLayer = nil;
  CALayer<DRCALayerStorageProtocol> *foundLayer = nil;
  if (!findLayerByPatchIndexPath(root, layerPath, &parentLayer, &foundLayer) || parentLayer == nil ||
      foundLayer == nil) {
    return @[];
  }

  NSMutableArray<CALayer<DRCALayerStorageProtocol> *> *loopedLayers = [NSMutableArray array];
  for (CALayer<DRCALayerStorageProtocol> *siblingLayer in DRCASemanticSublayers(parentLayer)) {
    if (siblingLayer.dr_patchIndexPath.legacyPatchID() == layerPath.legacyPatchID()) {
      [loopedLayers addObject:siblingLayer];
    }
  }

  return [loopedLayers copy];
}

void DRCASemanticAppendLayerDescription(CALayer<DRCALayerStorageProtocol> *layer,
                                        NSUInteger indentation,
                                        NSMutableString *str)
{
  NSString *identifier = diamond::toNSString(to_string(layer.dr_patchIndexPath));
  NSUInteger loopIndex = layer.dr_patchIndexPath.legacyLoopIndex();
  NSString *indentationString = [@"" stringByPaddingToLength:indentation withString:@"-" startingAtIndex:0];

  [str appendFormat:@"%@ %@:%lu\n", indentationString, identifier, (unsigned long)loopIndex];

  for (CALayer<DRCALayerStorageProtocol> *child in DRCASemanticSublayers(layer)) {
    DRCASemanticAppendLayerDescription(child, indentation + 1, str);
  }
}

NS_ASSUME_NONNULL_END
