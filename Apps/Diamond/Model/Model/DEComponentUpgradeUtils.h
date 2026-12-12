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

#import <Model/DEBuiltinMainLookup.h>
#import <Model/DEIdentifier.h>
#import <Model/DEVectorPatchLookup.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <Utils/DDefines.h>
#import <Utils/DPair.h>

@class DEComponent;
@class DEComponentUpgradeResult;
@class DEContainerDiff;
@class DEPatchContainer;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

/**
 This searches in rootPatch for any instances of updatedMainComponent. If found, each instance will be upgraded.
 The returned PatchAndValuesModel will be a new rootPatch along with the new values required by the updated instances.

 @param rootPatch The container which might contain instances to be upgraded.
 @param prototypeOfInstances The prototype of the instances to update. For most edits, this is updatedMainComponent.prototype
 @param diff The diff that originated the upgrade (if any, this could be nil).
 @param vectorPatchLookup This is needed to possible instantiate new patches in this method, this can be nil too, as it only needed when diff is passed too.
 @param changedContainerPortValues The values for the container which have been changed so far (for example, from an insertionModel). These will be read first.
 @param baseUnchangedContainerPortValues The values for the container before changes. This is read from if the port isn't in changedContainerPortValues
 @param updatedMainComponent This is the main component which is used as a template for the instances.
 @param mainPortValuesToRemove These are values which have been deleted from the main component. These IDs will be translated so that the corresponding ports within the instances will also be deleted. This is for bookkeeping, if values are missing from this set then there will be orphaned port values which isn't so bad.
 */
D_EXTERN DEComponentUpgradeResult *_Nullable upgradeAllInstancesOfComponentIfRequiredIn(
  DEPatchContainer *rootPatch,
  NSString *prototypeOfInstances,
  __kindof DEContainerDiff *_Nullable diff,
  id<DEVectorPatchLookup> _Nullable vectorPatchLookup,
  NSDictionary<NSNumber *, DEValue *> *_Nullable changedContainerPortValues,
  NSDictionary<NSNumber *, DEValue *> *baseUnchangedContainerPortValues,
  DEComponent *updatedMainComponent,
  DIdentifierDictionary<DEValue *> *mainComponentValues,
  NSSet<NSNumber *> *_Nullable mainPortValuesToRemove,
  NSDictionary<NSString *, DPair<DEComponent *, NSNumber *> *> *_Nullable virtualSublayerMains,
  BOOL needsGlobalVariableSync = NO);

/**
 This is the same as upgradeAllInstancesOfComponentIfRequiredIn, but instead of finding all instances they can be passed in explicitly.
 */
DEComponentUpgradeResult *upgradeInstancesOfComponentIn(
  DEPatchContainer *rootPatch,
  NSArray<DEPatchInstance *> *instancesToUpgrade,
  __kindof DEContainerDiff *_Nullable diff,
  id<DEVectorPatchLookup> _Nullable vectorPatchLookup,
  NSDictionary<NSNumber *, DEValue *> *_Nullable changedContainerPortValues,
  NSDictionary<NSNumber *, DEValue *> *baseUnchangedContainerPortValues,
  DEComponent *updatedMainComponent,
  DIdentifierDictionary<DEValue *> *mainComponentValues,
  NSSet<NSNumber *> *_Nullable portValuesToRemove,
  NSDictionary<NSString *, DPair<DEComponent *, NSNumber *> *> *_Nullable virtualSublayerMains,
  BOOL needsGlobalVariableSync = NO);

NS_ASSUME_NONNULL_END
