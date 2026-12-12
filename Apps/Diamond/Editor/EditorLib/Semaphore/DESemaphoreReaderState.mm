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

#import "DESemaphoreReaderState.h"

#import <Model/DEValue.h>

@implementation DESemaphoreReaderState {
  DEValue *_parentSize;
}

- (instancetype)rootStateWithParentSize:(DEValue *)parentSize semaphoreSource:(DESemaphoreSource)source
{
  return [[self.class alloc] initWithPatches:[NSMutableArray new]
                                      values:[NSMutableDictionary new]
              insertedExternalComponentMains:[NSMutableDictionary new]
                         masksToMaskedLayers:[NSMutableDictionary new]
                                    warnings:[NSMutableArray new]
                                 connections:[NSMutableArray new]
                                  parentSize:parentSize
                                    inLayout:NO
                            sublayerStacking:diamond::engine::SublayerStacking::FirstOnTop
                             semaphoreSource:source];
}

- (instancetype)childStateWithParentSize:(DEValue *)parentSize
                                inLayout:(BOOL)inLayout
                        sublayerStacking:(diamond::engine::SublayerStacking)sublayerStacking
{
  return [[self.class alloc] initWithPatches:self.patches
                                      values:self.values
              insertedExternalComponentMains:self.insertedExternalComponentMains
                         masksToMaskedLayers:self.masksToMaskedLayers
                                    warnings:self.warnings
                                 connections:self.connections
                                  parentSize:parentSize
                                    inLayout:inLayout
                            sublayerStacking:sublayerStacking
                             semaphoreSource:self.semaphoreSource];
}

- (instancetype)initWithPatches:(NSMutableArray<DEPatchInstance *> *)patches
                          values:(NSMutableDictionary<NSNumber *, DEValue *> *)values
  insertedExternalComponentMains:
    (NSMutableDictionary<NSString *, DEExternalComponent *> *)insertedExternalComponentMains
             masksToMaskedLayers:(NSMutableDictionary<NSNumber *, NSMutableArray<NSNumber *> *> *)masksToMaskedLayers
                        warnings:(NSMutableArray<NSError *> *)warnings
                     connections:(NSMutableArray<DEConnectionModel *> *)connections
                      parentSize:(DEValue *)parentSize
                        inLayout:(BOOL)inLayout
                sublayerStacking:(diamond::engine::SublayerStacking)sublayerStacking
                 semaphoreSource:(DESemaphoreSource)source
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _patches = patches;
  _values = values;
  _insertedExternalComponentMains = insertedExternalComponentMains;
  _masksToMaskedLayers = masksToMaskedLayers;
  _warnings = warnings;
  _parentSize = parentSize;
  _inLayout = inLayout;
  _sublayerStacking = sublayerStacking;
  _semaphoreSource = source;
  _connections = connections;

  return self;
}

- (diamond::engine::Dimension)parentWidth
{
  return _parentSize.dimensionVec2Value.x;
}

- (diamond::engine::Dimension)parentHeight
{
  return _parentSize.dimensionVec2Value.y;
}

@end
