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

#import "DEPatchAndValuesModel+Mutations.h"

#import <Model/DEComponentUpgradeResult.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEIdentifier.h>
#import <Model/DELayer+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>

@implementation DEPatchAndValuesModel (Mutations)

#pragma mark - Simple Mutations

- (instancetype)modelByAddingValues:(NSDictionary<NSNumber * /* portIdentifier */, DEValue *> *)additionalValues
{
  DIdentifierMutableDictionary<DEValue *> *newValues = [DIdentifierMutableDictionary mutableCopyOf:self.values];
  [newValues addEntriesFromNSDictionary:additionalValues];
  return [DEPatchAndValuesModel modelWithPatch:self.patch andValues:newValues.immutableCopy resources:self.resources];
}

- (instancetype)modelWithValues:(DIdentifierDictionary<DEValue *> *)values
{
  return [DEPatchAndValuesModel modelWithPatch:self.patch andValues:values resources:self.resources];
}

- (instancetype)modelWithPatch:(DEPatchContainer *)patch
{
  return [DEPatchAndValuesModel modelWithPatch:patch andValues:self.values resources:self.resources];
}

- (instancetype)modelWithResources:(NSArray<DEResourceInfo *> *)resources
{
  return [DEPatchAndValuesModel modelWithPatch:self.patch andValues:self.values resources:resources];
}

- (instancetype)modelAfterUpgrade:(DEComponentUpgradeResult *)upgrade
{
  DIdentifierMutableDictionary<DEValue *> *newValues = [DIdentifierMutableDictionary mutableCopyOf:self.values];
  [newValues addEntriesFrom:upgrade.portValuesToAdd];
  [newValues removeEntriesForIdentifiers:upgrade.portValuesToRemove];

  return [DEPatchAndValuesModel modelWithPatch:upgrade.upgradedRootPatch
                                     andValues:newValues.immutableCopy
                                     resources:self.resources];
}

@end
