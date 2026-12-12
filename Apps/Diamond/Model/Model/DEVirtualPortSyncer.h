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

@class DEComponent;
@class DEComposition;
@class DEContainerDiff;
@class DEPatchContainer;
@class DEPatchInstance;

NS_ASSUME_NONNULL_BEGIN

/**
 This class is responsible for updating the root and components (containers) to ensure
 that layers have virtual ports properly noted and/or created.

 In particular, this syncs layers such that:

   - All ports handled by a virtual sublayer port have it specified.
   - All ports not handled by a virtual sublayer port do not have one specified.

 This handles the following cases:

   - Syncing an entire composition based on the virtual sublayers that are present in components.
   - Layer is moved into a component that has a virtual sublayer marks virtualPortID on ports.
   - Layer is moved out from a component that has a virtual sublayer clears virtualPortID on ports.
   - Virtual Sublayer ports changed, so we have to update all sublayers of all component instances.

 */
@interface DEVirtualPortSyncer : NSObject

/**
 Syncs the entire composition, making sure that all sublayers of components with virtual
 sublayers have their ports correctly set. Used to migrate compositions to have this data
 set properly and in tests to populate generated documents.
 */
+ (DEComposition *)syncComposition:(DEComposition *const)composition;

/**
 Syncs the document components in the composition returning an updated composition.
 Used when new components are added to make sure they are synced.
 */
+ (DEComposition *)syncComposition:(DEComposition *const)composition
  documentComponentsWithPrototypes:(NSArray<NSString *> *)documentComponentsWithPrototypes;

/**
 Syncs the instances inside the given patch container using the DEContainerDiff to know
 what changed. Use if you have a DEContainerDiff for efficiency.
 */
+ (__kindof DEPatchContainer *)syncPatchContainer:(__kindof DEPatchContainer *)container
                                    inComposition:(DEComposition *)composition
                               usingContainerDiff:(DEContainerDiff *)containerDiff;

/**
 Syncs all layers under all instances of a component in the given patch container.
 Use if the virtual sublayer has been updated and we want to make sure all existing
 sublayers are in sync with any changes to the virtual sublayer.
 */
+ (__kindof DEPatchContainer *)syncPatchContainer:(__kindof DEPatchContainer *)container
                          forComponentInstanceIDs:(NSArray<NSNumber *> *)componentInstanceIDs
                         usingVirtualSublayerMain:(DEComponent *)virtualSublayerMain;

/**
 Syncs a layer instance to the given virtual sublayer main. Should only be used to sync
 an instance to the virtual sublayer main of its parent layer's component.
 */
+ (DEPatchInstance *)syncLayerInstance:(DEPatchInstance *const)layerInstance
               withVirtualSublayerMain:(nullable DEComponent *)virtualSublayerMain;

@end

NS_ASSUME_NONNULL_END
