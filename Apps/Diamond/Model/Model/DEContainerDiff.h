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
#import <Model/DEPatchModel.h>
#import <Utils/DDefines.h>

@class DELayerHierarchyEdit;
@class DEPatchGraphDiff;
@class DEPortDiff;
@class DEPortModel;

NS_ASSUME_NONNULL_BEGIN

@interface DEContainerDiff : NSObject <NSCopying>

@property (nonatomic, readonly, copy) DEPatchGraphDiff *patchGraphDiff;
@property (nonatomic, readonly, copy) NSArray<DELayerHierarchyEdit *> *layerHierarchyEditScript;
@property (nonatomic, readonly, assign) DEIdentifier identifier;
@property (nonatomic, readonly, assign) BOOL didAnythingChange;
@property (nonatomic, readonly, copy) DEPatchContainer *updatedContainer;
@property (nonatomic, readonly, copy) DEPatchContainer *oldContainer;

D_INIT_AND_NEW_UNAVAILABLE

+ (nullable instancetype)diffChangesFromContainer:(DEPatchContainer *)oldContainer
                                      toContainer:(DEPatchContainer *)updatedContainer;

@end

// This is just exactly the same as the container diff, but a more explicit type only for Root.
@interface DERootDiff : DEContainerDiff

D_INIT_AND_NEW_UNAVAILABLE

+ (nullable instancetype)diffChangesFromRoot:(DEPatchContainer *)oldRoot toRoot:(DEPatchContainer *)newRoot;

@property (nonatomic, readonly, copy) DERoot *updatedContainer;
@property (nonatomic, readonly, copy) DERoot *oldContainer;

@end

// Main component diff can also have changes in the input/output ports.
@interface DEComponentDiff : DEContainerDiff

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, readonly) NSSet<DEPortModel *> *addedInputs;
@property (nonatomic, readonly) NSArray<DEPortDiff *> *changedInputs;
@property (nonatomic, readonly) NSSet<DEPortModel *> *removedInputs;

@property (nonatomic, readonly) NSSet<DEPortModel *> *addedOutputs;
@property (nonatomic, readonly) NSArray<DEPortDiff *> *changedOutputs;
@property (nonatomic, readonly) NSSet<DEPortModel *> *removedOutputs;

+ (nullable instancetype)diffChangesFromComponent:(DEPatchContainer *)oldComponent
                                      toComponent:(DEPatchContainer *)newComponent;

@property (nonatomic, readonly, copy) DEComponent *updatedContainer;
@property (nonatomic, readonly, copy) DEComponent *oldContainer;

@end

NS_ASSUME_NONNULL_END
