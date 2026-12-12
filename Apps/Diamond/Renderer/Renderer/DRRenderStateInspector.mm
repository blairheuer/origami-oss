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

#import "DRRenderStateInspector.h"

#import <QuartzCore/QuartzCore.h>

#import <DEReportObjC/DEReportObjC.h>
#import <EngineTypeAdapter/CATransform3DFromFloatMat4.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DEPatchIndexPathModel.h>
#import <Renderer/DREditingLayerInfo.h>
#import <Utils/CGGeometry+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

using namespace diamond::engine;

@implementation DRRenderStateInspector {
  std::shared_ptr<RenderStateInspector> _renderStateInspector;

  // Storage to keep the references of the overridden rootLayers if needed.
  folly::F14FastMap<PatchIndexPath, RenderLayer> _rootLayers;
}

- (instancetype)initWithRenderStateInspector:(std::shared_ptr<RenderStateInspector>)renderStateInspector
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _renderStateInspector = renderStateInspector;
  return self;
}

- (NSString *)description
{
  if (_renderStateInspector == nullptr) {
    DEReportMustFix(@"missing render state inspector");
    return [NSString stringWithFormat:@"<%@ %p (no render state inspector)>", self.class, self];
  }
  const auto d = _renderStateInspector->description();
  return [NSString stringWithFormat:@"<%@ %p hierarchy:\n%s>", self.class, self, d.c_str()];
}

- (void)updateRenderStateInspector:(std::shared_ptr<diamond::engine::RenderStateInspector>)renderStateInspector
{
  _renderStateInspector = renderStateInspector;
}

- (instancetype)copyWithZone:(NSZone *)zone
{
  return [[self.class alloc] initWithRenderStateInspector:_renderStateInspector];
}

#pragma mark - Search

static diamond::engine::Size _computeOverriddenSize(const RenderLayer &l, const CGSize &size)
{
  return {
    diamond::math::FloatIsZero(size.width) ? l.size.width() : size.width,
    diamond::math::FloatIsZero(size.height) ? l.size.height() : size.height,
  };
}

- (const RenderLayer &)_rootRenderLayer:(DRIdentifier)rootIdentifier sizeOverride:(CGSize)sizeOverride
{
  if (CGSizeEqualToSize(sizeOverride, CGSizeZero)) {
    return _renderStateInspector->getRootLayer(rootIdentifier);
  }

  const auto &rootLayer = _renderStateInspector->getRootLayer(rootIdentifier);
  if (rootLayer.isValid()) {
    // The 'true' root layer from the render state does not contain the Editor specific size that might come from resizing the virtual space in canvas.
    // so we need to set the right size here.
    _rootLayers[rootLayer.layerPath] = rootLayer;
    _rootLayers[rootLayer.layerPath].size = _computeOverriddenSize(rootLayer, sizeOverride);
    return _rootLayers[rootLayer.layerPath];
  }

  return rootLayer;
}

- (DRIdentifier)findParentOfLayerWithIdentifier:(DRIdentifier)identifier
{
  if (_renderStateInspector == nullptr) {
    DEReportMustFix(@"missing render state inspector");
    return DIdentifierInvalid;
  }
  return static_cast<DRIdentifier>(_renderStateInspector->findParentOfLayerWithIdentifier(identifier));
}

- (const RenderLayer &)findRenderLayerMustCheckIfValid:(DRIdentifier)patch loopIndex:(NSUInteger)loopIndex
{
  if (_renderStateInspector == nullptr) {
    DEReportMustFix(@"missing render state inspector");
    return invalidRenderLayer();
  }
  return _renderStateInspector->getLayerMustCheckIfValid(patch, loopIndex);
}

- (const RenderLayer &)findRenderLayerMustCheckIfValid:(DRIdentifier)patch
                                             loopIndex:(NSUInteger)loopIndex
                                               enabled:(nullable BOOL *)enabled
{
  const auto &layer = [self findRenderLayerMustCheckIfValid:patch loopIndex:loopIndex];
  if (enabled) {
    *enabled = layer.isValid() && layer.enable;
  }

  return layer;
}

- (const RenderLayer &)findRenderLayerMustCheckIfValid:(const PatchIndexPath &)layerPath
{
  if (_renderStateInspector == nullptr) {
    DEReportMustFix(@"missing render state inspector");
    return invalidRenderLayer();
  }
  return _renderStateInspector->getLayerMustCheckIfValid(layerPath);
}

#pragma mark - Hit Testing

- (nullable NSArray<DEPatchIndexPathModel *> *)hitLayerAndInteractiveAncestorsForPoint:(CGPoint)point
{
  if (_renderStateInspector == nullptr) {
    DEReportMustFix(@"missing render state inspector");
    return nil;
  }
  auto layerPaths = _renderStateInspector->hitLayerAndInteractiveAncestorsAtPoint(diamond::fromCGPoint(point));
  if (layerPaths.empty()) {
    return nil; // Callers expect nil when no results
  }
  return diamond::NSArrayWriter(layerPaths, [](const PatchIndexPath &engineLayerPath) {
    return [DEPatchIndexPathModel modelWithEnginePatchIndexPath:engineLayerPath];
  });
}

- (nullable NSArray<DEPatchIndexPathModel *> *)hoveredLayerAndAncestorsForPoint:(CGPoint)point
{
  if (_renderStateInspector == nullptr) {
    DEReportMustFix(@"missing render state inspector");
    return nil;
  }
  auto layerPaths = _renderStateInspector->hoveredLayerAndAncestorsAtPoint(diamond::fromCGPoint(point));
  if (layerPaths.empty()) {
    return nil; // Callers expect nil when no results
  }
  return diamond::NSArrayWriter(layerPaths, [](const PatchIndexPath &engineLayerPath) {
    return [DEPatchIndexPathModel modelWithEnginePatchIndexPath:engineLayerPath];
  });
}

- (NSArray<DEPatchIndexPathModel *> *)
  hitTestLayerPatchAndAncestorsForEditing:(CGPoint)point
                              parentLayer:(DRIdentifier)parent
                                loopIndex:(NSUInteger)loopIndex
                           rootIdentifier:(DRIdentifier)rootIdentifier
                                 rootSize:(CGSize)rootSize
                              passingTest:(BOOL (^)(const diamond::engine::PatchIndexPath &path))filter
{
  if (_renderStateInspector == nullptr) {
    DEReportMustFix(@"missing render state inspector");
    return @[];
  }

  renderLayerFilterFn filterLambda;
  if (filter) {
    filterLambda = [filter](const PatchIndexPath &fPath) -> bool { return filter(fPath); };
  }

  const auto &rootLayer = [self _rootRenderLayer:rootIdentifier sizeOverride:rootSize];

  const auto &layer =
    (parent != DRIdentifierInvalid) ? [self findRenderLayerMustCheckIfValid:parent loopIndex:loopIndex] : rootLayer;

  if (!layer.isValid()) {
    return @[];
  }
  auto layerPaths = _renderStateInspector->hitTestLayerAndAncestorsForEditingAtPoint(
    diamond::fromCGPoint(point), layer, rootLayer, filterLambda, rootIdentifier);
  if (layerPaths.empty()) {
    return @[];
  }
  return diamond::NSArrayWriter(layerPaths, [](const PatchIndexPath &engineLayerPath) {
    return [DEPatchIndexPathModel modelWithEnginePatchIndexPath:engineLayerPath];
  });
}

- (NSArray<NSArray<DEPatchIndexPathModel *> *> *)
  hitTestLayerPatchAndAncestorsForEditingInRect:(CGRect)rect
                                    parentLayer:(DRIdentifier)parent
                                      loopIndex:(NSUInteger)loopIndex
                                 rootIdentifier:(DRIdentifier)rootIdentifier
                                       rootSize:(CGSize)rootSize
                                    passingTest:(BOOL (^)(const diamond::engine::PatchIndexPath &path))filter
{
  if (_renderStateInspector == nullptr) {
    DEReportMustFix(@"missing render state inspector");
    return @[];
  }

  renderLayerFilterFn filterLambda;
  if (filter) {
    filterLambda = [filter](const PatchIndexPath &fPath) -> bool { return filter(fPath); };
  }

  const auto &rootLayer = [self _rootRenderLayer:rootIdentifier sizeOverride:rootSize];

  const auto &layer =
    (parent != DRIdentifierInvalid) ? [self findRenderLayerMustCheckIfValid:parent loopIndex:loopIndex] : rootLayer;

  if (!layer.isValid()) {
    return @[];
  }

  const auto results = _renderStateInspector->hitTestLayerAndAncestorsForEditingAtRect(
    diamond::fromCGRect(rect), layer, rootLayer, filterLambda);

  NSMutableArray<NSArray<DEPatchIndexPathModel *> *> *res = [NSMutableArray array];
  for (const auto &layerHits : results) {
    [res addObject:diamond::NSArrayWriter(layerHits, [](const PatchIndexPath &engineLayerPath) {
           return [DEPatchIndexPathModel modelWithEnginePatchIndexPath:engineLayerPath];
         })];
  }

  return res;
}

#pragma mark - Geometry

- (CGPoint)convertPointToRoot:(CGPoint)point rootIdentifier:(DRIdentifier)rootIdentifier rootSize:(CGSize)rootSize
{
  return [self convertPoint:point
                toLayerPath:diamond::engine::emptyPatchIndexPath()
                 relativeTo:kCenterAnchorPoint
             rootIdentifier:rootIdentifier
                   rootSize:rootSize];
}

- (CGPoint)convertPoint:(CGPoint)point
            toLayerPath:(const PatchIndexPath &)layerPath
         rootIdentifier:(DRIdentifier)rootIdentifier
               rootSize:(CGSize)rootSize
{
  return [self convertPoint:point
                toLayerPath:layerPath
                 relativeTo:kCenterAnchorPoint
             rootIdentifier:rootIdentifier
                   rootSize:rootSize];
}

- (CGPoint)convertPoint:(CGPoint)point
            toLayerPath:(const PatchIndexPath &)layerPath
             relativeTo:(const diamond::engine::Point &)relativeTo
         rootIdentifier:(DRIdentifier)rootIdentifier
               rootSize:(CGSize)rootSize
{
  if (_renderStateInspector == nullptr) {
    DEReportMustFix(@"missing render state inspector");
    return point;
  }

  const auto &rootLayer = [self _rootRenderLayer:rootIdentifier sizeOverride:rootSize];
  if (!rootLayer.isValid()) {
    return point;
  }

  if (layerPath.empty()) {
    // If no layer, just convert using the anchor point.
    return {
      point.x - (relativeTo.x * rootLayer.size.width()),
      point.y - (relativeTo.y * rootLayer.size.height()),
    };
  }

  const auto &layer = [self findRenderLayerMustCheckIfValid:layerPath];
  if (!layer.isValid()) {
    return point;
  }

  const auto convertedPoint =
    _renderStateInspector->convertPointToLayer(diamond::fromCGPoint(point), layer, relativeTo, rootIdentifier);
  return diamond::toCGPoint(convertedPoint);
}

- (CGRect)convertRect:(CGRect)rect
         toLayerPatch:(DRIdentifier)patch
            loopIndex:(NSUInteger)loopIndex
       rootIdentifier:(DRIdentifier)rootIdentifier
             rootSize:(CGSize)rootSize
{
  if (_renderStateInspector == nullptr) {
    DEReportMustFix(@"missing render state inspector");
    return rect;
  }

  const auto &rootLayer = [self _rootRenderLayer:rootIdentifier sizeOverride:rootSize];
  if (!rootLayer.isValid()) {
    return rect;
  }

  if (patch == DRIdentifierInvalid) {
    return (CGRect) {.origin.x = rect.origin.x,
                     .origin.y = rect.origin.y,
                     .size.width = rootLayer.size.width(),
                     .size.height = rootLayer.size.height()};
  }

  const auto &layer = [self findRenderLayerMustCheckIfValid:patch loopIndex:loopIndex];
  if (!layer.isValid()) {
    DEReportMustFix(@"Couldn't find patch %llu for conversion.", patch);
    return CGRectZero;
  }

  const auto convertedRect =
    _renderStateInspector->convertRectToLayer(diamond::fromCGRect(rect), layer, rootIdentifier);

  return diamond::toCGRect(convertedRect);
}

- (CGRect)boundingRectForLayerPatch:(DRIdentifier)patch
                          loopIndex:(NSUInteger)loopIndex
                     rootIdentifier:(DRIdentifier)rootIdentifier
                           rootSize:(CGSize)rootSize
{
  if (_renderStateInspector == nullptr) {
    DEReportMustFix(@"missing render state inspector");
    return CGRectZero;
  }

  const auto &rootLayer = [self _rootRenderLayer:rootIdentifier sizeOverride:rootSize];
  if (!rootLayer.isValid()) {
    return CGRectZero;
  }
  if (patch == DRIdentifierInvalid) {
    return CGRectMake(0, 0, rootLayer.size.width(), rootLayer.size.height());
  }

  const auto &layer = [self findRenderLayerMustCheckIfValid:patch loopIndex:loopIndex];
  if (!layer.isValid()) {
    return CGRectZero;
  }

  const auto bounds = _renderStateInspector->boundingRectForLayer(layer, rootIdentifier);
  return diamond::toCGRect(bounds);
}

- (CGRect)boundingRectForLayerPath:(const PatchIndexPath &)layerPath
                    rootIdentifier:(DRIdentifier)rootIdentifier
                          rootSize:(CGSize)rootSize
{
  if (_renderStateInspector == nullptr) {
    DEReportMustFix(@"missing render state inspector");
    return CGRectZero;
  }

  const auto &rootLayer = [self _rootRenderLayer:rootIdentifier sizeOverride:rootSize];
  if (!rootLayer.isValid()) {
    return CGRectZero;
  }
  if (layerPath.empty()) {
    return CGRectMake(0, 0, rootLayer.size.width(), rootLayer.size.height());
  }

  const auto &layer = [self findRenderLayerMustCheckIfValid:layerPath];
  if (!layer.isValid()) {
    return CGRectZero;
  }

  const auto bounds = _renderStateInspector->boundingRectForLayer(layer, rootIdentifier);
  return diamond::toCGRect(bounds);
}

- (CGRect)boundingRectOfLayerParent:(DRIdentifier)patch
                          loopIndex:(NSUInteger)loopIndex
                     rootIdentifier:(DRIdentifier)rootIdentifier
                           rootSize:(CGSize)rootSize
{
  if (_renderStateInspector == nullptr) {
    DEReportMustFix(@"missing render state inspector");
    return CGRectZero;
  }

  const auto &rootLayer = [self _rootRenderLayer:rootIdentifier sizeOverride:rootSize];
  if (!rootLayer.isValid()) {
    return CGRectZero;
  }

  if (patch == DRIdentifierInvalid) {
    return CGRectMake(0, 0, rootLayer.size.width(), rootLayer.size.height());
  }

  const auto &child = [self findRenderLayerMustCheckIfValid:patch loopIndex:loopIndex];
  if (!child.isValid()) {
    DEReportMustFix(@"Couldn't find patch %llu for parent bounding rect.", patch);
    return CGRectZero;
  }

  const auto bounds = _renderStateInspector->boundingRectOfLayerParent(child, rootIdentifier);
  return diamond::toCGRect(bounds);
}

- (CGRect)boundingRectForLayerPatches:(NSArray<NSNumber *> *)patches
                       rootIdentifier:(DRIdentifier)rootIdentifier
                             rootSize:(CGSize)rootSize
{
  if (_renderStateInspector == nullptr) {
    DEReportMustFix(@"missing render state inspector");
    return CGRectZero;
  }

  CGRect unionRect = CGRectZero;

  BOOL setRectInitially = NO;
  for (NSNumber *identifier in patches) {
    // TODO: should we make a version of this that lets you pick the loop index?
    const auto &layer = [self findRenderLayerMustCheckIfValid:identifier.drIdentifierValue loopIndex:0];
    if (layer.isValid()) {
      if (!setRectInitially) {
        unionRect = diamond::toCGRect(_renderStateInspector->boundingRectForLayer(layer, rootIdentifier));
        setRectInitially = YES;
      } else {
        unionRect =
          CGRectUnion(unionRect, diamond::toCGRect(_renderStateInspector->boundingRectForLayer(layer, rootIdentifier)));
      }
    }
  }

  return unionRect;
}

- (FloatVec3)_convertRenderLayerPosition:(const RenderLayer &)layer
                          fromParentRect:(CGRect)parentRect
                          rootIdentifier:(DRIdentifier)rootIdentifier
                                rootSize:(CGSize)rootSize
{
  DREditingLayerInfo *editingLayerInfo = [self _layerInfoForEditingForRenderLayer:layer
                                                                   rootIdentifier:rootIdentifier
                                                                         rootSize:rootSize];
  diamond::engine::Point anchorPoint = editingLayerInfo.anchorPoint;
  CGRect currentRect = editingLayerInfo.boundingRectInRoot;
  CGFloat transformedX =
    ((parentRect.size.width * anchorPoint.x - currentRect.origin.x - currentRect.size.width * anchorPoint.x) * -1.) -
    parentRect.origin.x;
  CGFloat transformedY =
    ((parentRect.size.height * anchorPoint.y - currentRect.origin.y - currentRect.size.height * anchorPoint.y) * -1.) -
    parentRect.origin.y;
  return {transformedX, transformedY, editingLayerInfo.position.z};
}

- (FloatVec3)convertLayerPathPosition:(const PatchIndexPath &)layerPath
                       fromParentRect:(CGRect)parentRect
                       rootIdentifier:(DRIdentifier)rootIdentifier
                             rootSize:(CGSize)rootSize
{
  const auto &layer = [self findRenderLayerMustCheckIfValid:layerPath];
  if (!layer.isValid()) {
    return FloatVec3Zero;
  }

  return [self _convertRenderLayerPosition:layer
                            fromParentRect:parentRect
                            rootIdentifier:rootIdentifier
                                  rootSize:rootSize];
}

- (FloatVec3)convertLayerIDPosition:(DRIdentifier)patch
                     fromParentRect:(CGRect)parentRect
                          loopIndex:(NSUInteger)loopIndex
                     rootIdentifier:(DRIdentifier)rootIdentifier
                           rootSize:(CGSize)rootSize
{
  const auto &layer = [self findRenderLayerMustCheckIfValid:patch loopIndex:loopIndex];
  if (!layer.isValid()) {
    return FloatVec3Zero;
  }

  return [self _convertRenderLayerPosition:layer
                            fromParentRect:parentRect
                            rootIdentifier:rootIdentifier
                                  rootSize:rootSize];
}

- (nullable DREditingLayerInfo *)_layerInfoForEditingForRenderLayer:(const RenderLayer &)layer
                                                     rootIdentifier:(DRIdentifier)rootIdentifier
                                                           rootSize:(CGSize)rootSize
{
  if (_renderStateInspector == nullptr) {
    DEReportMustFix(@"missing render state inspector");
    return nil;
  }

  if (!layer.enable) {
    return nil;
  }

  DREditingLayerInfo *info;

  CGRect textBoundingRectInRoot = diamond::toCGRect(_renderStateInspector->boundingRectForLayer(layer, rootIdentifier));
  CGRect boundsInRoot =
    diamond::toCGRect(_renderStateInspector->boundingRectForLayerWithoutInsets(layer, rootIdentifier));

  // The parent bounds are used for positioning, based on our layers anchor so it's useful
  // to have this as part of the editing layer info
  CGRect parentBoundsInRoot =
    diamond::toCGRect(_renderStateInspector->boundingRectOfLayerParent(layer, rootIdentifier));

  const auto &rootLayer = _renderStateInspector->getRootLayer(rootIdentifier);
  if (!rootLayer.isValid()) {
    return info;
  }

  CATransform3D transformsFromRoot = diamond::renderer::CATransform3DFromFloatMat4(
    transformsFromLayerToRoot(layer, rootLayer.size.width(), *_renderStateInspector));

  if (
    CATransform3DIsFinite(
      transformsFromRoot)) { // Don't return anything if this contains garbage. It can be garbage if a layer's size is 0
    // Calculate normal bounds from position and size
    CGPoint positionOfCoreAnimationAnchorPointInRoot = CGPointZero;
    const auto &parent = _renderStateInspector->getLayerMustCheckIfValid(layer.parentLayerPath);
    if (parent.isValid()) {
      const auto convertedPoint = convertPoint({layer.origin.x, layer.origin.y, 0.},
                                               parent,
                                               rootLayer,
                                               rootLayer.size.width(),
                                               kTopLeftAnchorPoint,
                                               kTopLeftAnchorPoint,
                                               *_renderStateInspector);

      if (convertedPoint.has_value()) {
        positionOfCoreAnimationAnchorPointInRoot = {convertedPoint->x, convertedPoint->y};
      }
    }

    CGSize size = diamond::toCGSize(layer.size);
    CGPoint origin = CGPointMake(positionOfCoreAnimationAnchorPointInRoot.x - (size.width * layer.pivot.x),
                                 positionOfCoreAnimationAnchorPointInRoot.y - (size.height * layer.pivot.y));
    CGRect untransformedBoundingRectInRoot = CGRectMake(origin.x, origin.y, size.width, size.height);

    info = [DREditingLayerInfo infoWithBoundingRectInRoot:boundsInRoot
                          untransformedBoundingRectInRoot:untransformedBoundingRectInRoot
                                 parentBoundingRectInRoot:parentBoundsInRoot
                                   textBoundingRectInRoot:textBoundingRectInRoot
                                       transformsFromRoot:transformsFromRoot
                                                 position:layer.position
                                              anchorPoint:layer.relativeTo
                                               pivotPoint:layer.pivot
                                                 rotation:layer.rotation
                                                    scale:layer.scale];
  }

  return info;
}

- (nullable DREditingLayerInfo *)layerInfoForEditingForLayerPatch:(DRIdentifier)patch
                                                        loopIndex:(NSUInteger)loopIndex
                                                   rootIdentifier:(DRIdentifier)rootIdentifier
                                                         rootSize:(CGSize)rootSize
{
  if (patch == DRIdentifierInvalid) {
    // Doesn't make sense for the root
    return nil;
  }

  const auto &layer = [self findRenderLayerMustCheckIfValid:patch loopIndex:loopIndex];
  if (!layer.isValid()) {
    return nil;
  }

  return [self _layerInfoForEditingForRenderLayer:layer rootIdentifier:rootIdentifier rootSize:rootSize];
}

- (nullable DREditingLayerInfo *)layerInfoForEditingForLayerPath:(const PatchIndexPath &)layerPath
                                                  rootIdentifier:(DRIdentifier)rootIdentifier
                                                        rootSize:(CGSize)rootSize
{
  if (layerPath.empty()) {
    // Doesn't make sense for the root
    return nil;
  }

  const auto &layer = [self findRenderLayerMustCheckIfValid:layerPath];
  if (!layer.isValid()) {
    return nil;
  }

  return [self _layerInfoForEditingForRenderLayer:layer rootIdentifier:rootIdentifier rootSize:rootSize];
}

@end

NS_ASSUME_NONNULL_END
