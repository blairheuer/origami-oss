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

#import <EditorModel/DEInsertionModel.h>
#import <Model/DEIdentifier.h>
#import <Model/DEIdentifierMap.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <Utils/DDefines.h>

@class DEPatchInstance;
@class DEPatchLibrary;
@class DEPatchUpgradeResult;
@class DEStyledSystemInfo;

NS_ASSUME_NONNULL_BEGIN

/**
 This is the base class for a patch upgrade operation. Operations should subclass this and apply
 mutations to the patch graph if needed
 */
@interface DEPatchUpgradeOperation : NSObject

/**
 This allows certain operations to get filtered by things like prototype

 @param patch The patch that's going to be passed into this upgrade operation
 @param parentPatch The direct parent of the patch passed into the operation
 @return YES or NO depending on if this operation wants a chance to process this patch for upgrade. Returning NO will skip this operation
 */
+ (BOOL)operationValidForPatch:(DEPatchInstance *)patch parentContainer:(DEPatchContainer *)parentContainer;

/**
 The main upgrade operation. This should be implemented in the subclass

 @param patch The current version of the patch being upgraded. This may have already had upgrades applied
 @param identifierMap This map should be used when upgrading the patch so that all upgrade operations for this patch can make the same identifier mapping
 @param original The patch before ANY upgrade operations have occurred
 @param container The direct parent of the patch passed into the operation
 @param currentContainerInsertionModel The current insertion model. This can be mutated with patch changes as well as value/resource changes
 @param libraryPatchesByPrototype A dictionary of the DEPatchAndValuesModel from the library by its prototype
 @return Returns an object that has the entire insertion model + upgrades, as well as the patch that was JUST upgraded. The outputs will be chained as input into subsequent operations
 */
+ (DEPatchUpgradeResult *)performUpgradeOnPatch:(DEPatchInstance *)patch
                                  identifierMap:(DEIdentifierMap)identifierMap
                                  originalPatch:(DEPatchInstance *)original
                                      container:(nullable DEPatchContainer *)parentPatch
                 currentContainerInsertionModel:(DEInsertionModel *)currentContainerInsertionModel
                           baseStaticPortValues:(DIdentifierDictionary<DEValue *> *)baseStaticPortValues
                                   patchLibrary:(DEPatchLibrary *)patchLibrary
                                 upgradedStyles:(NSDictionary<NSString *, DEStyledSystemInfo *> *)styles;

@end

NS_ASSUME_NONNULL_END
