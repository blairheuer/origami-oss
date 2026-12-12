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

#import <optional>

#import <Foundation/Foundation.h>

#import <Model/DELayerToPatchesState.h>

static const DEIdentifier kInvalidLayerID = UINT64_MAX;

@interface DELayerToPatchesState (Utils)

- (NSSet<NSNumber *> *)associatedPatchIdsForLayerId:(DEIdentifier)layerId;

- (NSSet<NSNumber *> *)associatedPatchIdsForInvalidLayer;

- (NSSet<NSNumber *> *)layerIdsWithAssociatedPatches;

- (NSArray<NSNumber *> *)associatedPatchIdsWithFilterCategories:(NSArray<NSNumber *> *)filterCategories
                                                        layerId:(std::optional<DEIdentifier>)layerId;
@end
