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

#import "DRAbstractTouch.h"

#import <CoreGraphics/CoreGraphics.h>

#import <Model/DEPatchIndexPathModel.h>
#import <Renderer/DRRenderStateInspector.h>
#import <diamond/foundation/PatchIndexPath.h>

@implementation DRAbstractTouch {
  diamond::engine::PatchIndexPath _layerPath;
}

+ (instancetype)touchWithPoint:(CGPoint)point
                         force:(CGFloat)force
                        button:(diamond::engine::MouseButton)button
                    identifier:(DRIdentifier)identifier
                     layerPath:(diamond::engine::PatchIndexPath)layerPath
                 layerLocation:(CGPoint)layerPoint
               ancestorTouches:(NSDictionary<NSNumber *, DRAbstractTouch *> *)ancestorTouches
{
  DRAbstractTouch *t = [[self alloc] init];
  if (!t) {
    return nil;
  }

  t->_point = point;
  t->_force = force;
  t->_button = button;
  t->_identifier = identifier;
  t->_coords = DRAbstractTouchCoordinatesPixels;
  t->_layerPath = std::move(layerPath);
  t->_layerLocation = layerPoint;
  t->_ancestorTouches = [ancestorTouches copy];

  return t;
}

+ (instancetype)normalizedTouchWithPoint:(CGPoint)point
                                   force:(CGFloat)force
                                  button:(diamond::engine::MouseButton)button
                              identifier:(DRIdentifier)identifier
{
  DRAbstractTouch *t = [[self alloc] init];
  if (!t) {
    return nil;
  }

  t->_point = (CGPoint) {point.x, -point.y};
  t->_force = force;
  t->_button = button;
  t->_identifier = identifier;
  t->_coords = DRAbstractTouchCoordinatesNormalized;

  return t;
}

+ (instancetype)touchForHitLayers:(NSArray<DEPatchIndexPathModel *> *)layers
                          atPoint:(CGPoint)point
                        withForce:(CGFloat)force
                           button:(diamond::engine::MouseButton)button
                  touchIdentifier:(DRIdentifier)touchIdentifier
                rendererInspector:(DRRenderStateInspector *)rendererInspector
{
  // NOTE: This logic is mirrored in diamond::engine::generateVirtualTouch().

  DEPatchIndexPathModel *const layer = layers.firstObject;
  NSArray<DEPatchIndexPathModel *> *const ancestorLayers = [layers subarrayWithRange:NSMakeRange(1, layers.count - 1)];

  const CGPoint touchPoint = [rendererInspector convertPoint:point
                                                 toLayerPath:diamond::engine::emptyPatchIndexPath()
                                              rootIdentifier:DRIdentifierInvalid
                                                    rootSize:CGSizeZero];
  const auto &layerPatchIndexPath = layer ? layer.enginePatchIndexPath : diamond::engine::emptyPatchIndexPath();
  const CGPoint layerLocation = [rendererInspector convertPoint:point
                                                    toLayerPath:layerPatchIndexPath
                                                 rootIdentifier:DRIdentifierInvalid
                                                       rootSize:CGSizeZero];

  NSMutableDictionary<NSNumber *, DRAbstractTouch *> *ancestorTouches = nil;
  if (ancestorLayers.count) {
    ancestorTouches = [[NSMutableDictionary alloc] initWithCapacity:ancestorLayers.count];
    for (DEPatchIndexPathModel *hr in ancestorLayers) {
      const auto &ancestorLayerPath = hr ? hr.enginePatchIndexPath : diamond::engine::emptyPatchIndexPath();

      const CGPoint ancestorPoint = [rendererInspector convertPoint:point
                                                        toLayerPath:ancestorLayerPath
                                                     rootIdentifier:DRIdentifierInvalid
                                                           rootSize:CGSizeZero];

      ancestorTouches[@(ancestorLayerPath.legacyPatchID())] = [DRAbstractTouch touchWithPoint:touchPoint
                                                                                        force:force
                                                                                       button:button
                                                                                   identifier:touchIdentifier
                                                                                    layerPath:ancestorLayerPath
                                                                                layerLocation:ancestorPoint
                                                                              ancestorTouches:nil];
    }
  }

  const auto &layerPath = layer ? layer.enginePatchIndexPath : diamond::engine::emptyPatchIndexPath();
  return [DRAbstractTouch touchWithPoint:touchPoint
                                   force:force
                                  button:button
                              identifier:touchIdentifier
                               layerPath:layerPath
                           layerLocation:layerLocation
                         ancestorTouches:ancestorTouches];
}

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

- (const diamond::engine::PatchIndexPath &)layerPath
{
  return _layerPath;
}

@end
