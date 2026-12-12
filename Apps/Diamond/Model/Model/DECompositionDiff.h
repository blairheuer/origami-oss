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

#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

@class DEComponent;
@class DEComposition;
@class DEContainerDiff;
@class DEExternalComponent;
@class DELayerHierarchyEdit;
@class DERootDiff;

/**
 A Composition Diff is a diff between two versions of the document.
 It contains diffs for the root and components.

 This does not directly return diffs for changed component instances
 (only the main component diffs). The patch graph diff of each
 changed container can be recursed to find the diff of a component
 instance.

 */
NS_ASSUME_NONNULL_BEGIN

@interface DECompositionDiff : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/**
 NOTE: This has the side effect of changing the the DComponentReference of document components when
 generating the diff of the DEComposition. It does the following:

 - For new document components, the MainUUID and VersionUUID will be generated.
 - For updated document components, the VersionUUID will be bumped.

 It is done at this level because it is always the last moment before we store the composition in
 the model controller and the engine.
 */
+ (nullable instancetype)diffChangesFromComposition:(DEComposition *)oldComposition
                                      toComposition:(DEComposition *)newComposition;

- (instancetype)initWithUpdatedComposition:(DEComposition *)updatedComposition
                         changedContainers:(NSArray<__kindof DEContainerDiff *> *)changedContainers
                        insertedComponents:(NSDictionary<NSString *, DEComponent *> *)insertedComponents
                         deletedComponents:(NSDictionary<NSString *, DEComponent *> *)deletedComponents
                 updatedExternalComponents:(NSDictionary<NSString *, DEExternalComponent *> *)updatedExternalComponents
                insertedExternalComponents:(NSDictionary<NSString *, DEExternalComponent *> *)insertedExternalComponents
                 deletedExternalComponents:(NSDictionary<NSString *, DEExternalComponent *> *)deletedExternalComponents;

@property (nonatomic, readonly) DEComposition *updatedComposition;

/**
 Contains the patchID for every changed component or root.
 */
@property (nonatomic, readonly) NSSet<NSNumber *> *changedContainers;

@property (nonatomic, readonly) NSDictionary<NSString *, DEComponent *> *updatedComponents;
@property (nonatomic, readonly) NSDictionary<NSString *, DEComponent *> *insertedComponents;
@property (nonatomic, readonly) NSDictionary<NSString *, DEComponent *> *deletedComponents;

@property (nonatomic, readonly) NSDictionary<NSString *, DEExternalComponent *> *updatedExternalComponents;
@property (nonatomic, readonly) NSDictionary<NSString *, DEExternalComponent *> *insertedExternalComponents;
@property (nonatomic, readonly) NSDictionary<NSString *, DEExternalComponent *> *deletedExternalComponents;

/**
 This will return a patch diff for the root or component. It will be non-nil for any container in
 changedContainers.

 This will return nil in the following cases:
 - The container is unchanged
 - The component is newly inserted
 - The component was deleted
 - The ID is not for a container in this composition
 */
- (nullable __kindof DEContainerDiff *)diffForChangedContainer:(DEIdentifier)rootOrComponentId;

/**
 This is a convenience method to call diffForChangedContainer: with the root ID.
 */
- (nullable DERootDiff *)diffForRoot;

/**
 Returns the edit script of the Layer Hierarchies between the old and updated version of the patch
 wih the given id. The edit script is computed lazily.

 It will return nil in the same scenarios as -diffForContainer.

 @param rootOrComponentId the id of the root or component to diff
 @return the edit script between the old and updated Layer Hierchies of the given patch. nil if this is
 not the ID of the root or a main component.
 */
- (nullable NSArray<DELayerHierarchyEdit *> *)layerHierarchyEditScriptFor:(DEIdentifier)rootOrComponentId;

@end

NS_ASSUME_NONNULL_END
