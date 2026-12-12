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

#import <Foundation/Foundation.h>

@class DELayer;
@class DEPatchContainer;
@class DEPatchInstance;

@protocol DEPortValueReader;
@protocol DEMainLookup;

NS_ASSUME_NONNULL_BEGIN

struct DELayerLayoutContextQueryResult {
  DELayer *_Nullable parentHierarchy = nil;
  DEPatchInstance *_Nullable parentLayerPatch = nil;
  BOOL layoutEnabledOnParent = NO;
  BOOL isAbsolutelyPositionedInLayoutSystem = NO;
  BOOL onRootLayerInComponent = NO;
};

/// Returns a struct with layout information of a layer
/// mostly it's used to determine if layer is inside a layout system.
/// @param layerPatch the layer we need the information.
/// @param container must be the parent of layerPatch.
/// @param portValuesReader this methdod needs access to both dynamic and static values.
/// @param mainLookup the means to find the mains of all the instances in container
DELayerLayoutContextQueryResult layoutInfoForLayer(DEPatchInstance *const layerPatch,
                                                   DEPatchContainer *const container,
                                                   id<DEPortValueReader> portValuesReader,
                                                   id<DEMainLookup> mainLookup);

NS_ASSUME_NONNULL_END
