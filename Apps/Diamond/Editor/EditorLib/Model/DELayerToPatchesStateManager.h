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

#import <Model/DEIdentifier.h>
#import <Model/DELayerToPatchesState.h>
#import <Model/DELayerToPatchesState+Utils.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEInstanceDiff;
@class DEPatchContainer;
@class DEPatchInstance;
@class DEPortValuesManager;

@protocol DELayerToPatchesStateManagerDelegate <NSObject>

- (void)layerToPatchesStateHasChangedByPortValueChange;

@end

/**
 Stores a mapping of a layer patch ID to all associated patch models referencing it in the current container.
 (e.g. blue binding patch, interaction patch, layer info patch, loop builder with type layer, etc.)
 */
@interface DELayerToPatchesStateManager : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/**
 Creates a new layer to patches state info model. We only create a new state model when entering a new DEModelContainer.
 Changes in the current container will only cause updates in the current existing state model.

 @param currentContainer The current container to construct the layer to patches state
 @param portValuesManager The pointer to DEPortValuesManager
 @return A new layerToPatches state model
 */
- (instancetype)initWithCurrentContainer:(DEPatchContainer *)currentContainer
                       portValuesManager:(DEPortValuesManager *)portValuesManager NS_DESIGNATED_INITIALIZER;

- (BOOL)updateWithInsertedPatches:(NSSet<DEPatchInstance *> *)insertedPatches;

- (BOOL)updateWithDeletedPatches:(NSSet<DEPatchInstance *> *)deletedPatches;

- (BOOL)updateWithChangedPatches:(NSArray<DEInstanceDiff *> *)changedPatches;

- (void)setCurrentContainer:(DEPatchContainer *)currentContainer;

@property (nonatomic, readonly, copy) DELayerToPatchesState *layerToPatchesState;

@property (nonatomic, weak) id<DELayerToPatchesStateManagerDelegate> delegate;

@end

NS_ASSUME_NONNULL_END
