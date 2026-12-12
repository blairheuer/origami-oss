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

#import "DEPatchAndValuesModel.h"

#import <Model/DEComposition.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPatchPasteboard.h>
#import <Model/DEPortModel.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>
#import <diamond/foundation/builtins_generated.h>

#import "DEModelUpgradeUtils.h"
#import "DEPatchModel.h"
#import "DEValue.h"

@implementation DEPatchAndValuesModel

+ (instancetype)modelWithPatch:(DEPatchContainer *)model andValues:(nullable DIdentifierDictionary<DEValue *> *)values
{
  return [self modelWithPatch:model andValues:values resources:nil];
}

+ (instancetype)modelWithPatch:(DEPatchContainer *)model
                     andValues:(nullable DIdentifierDictionary<DEValue *> *)values
                     resources:(nullable NSArray<DEResourceInfo *> *)resources
{
  DEPatchAndValuesModel *m = [[self alloc] init];
  if (!m) {
    return nil;
  }

  m->_patch = [model copy];
  m->_values = [values copy] ?: [DIdentifierDictionary new];
  m->_resources = [resources copy] ?: @[];

  return m;
}

- (instancetype)copyByChangingAllIdentifiersRecursively
{
  return [self copyByChangingAllIdentifiersRecursivelyWithMap:DEIdentifierMapForReshufflingNotForLocalComponents()];
}

- (instancetype)copyByChangingAllIdentifiersRecursivelyWithMap:(DEIdentifierMap)changedIdentifiers
{
  DEPatchContainer *prototype = [_patch copyByApplyingIdentifierMap:changedIdentifiers];
  DIdentifierDictionary<DEValue *> *remappedValues = remapPortValuesWithPreviousPatchGraph(
    self.values,
    _patch.patchGraph,
    changedIdentifiers,
    _patch.identifier, // Since we are updating the patch identifier here, make sure that we remap the old one...
    prototype.identifier // to the new one in any layer identifier values.
  );
  return [DEPatchAndValuesModel modelWithPatch:prototype andValues:remappedValues resources:_resources];
}

#pragma mark -

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

- (NSUInteger)hash
{
  return _patch.hash ^ _values.hash ^ _resources.hash;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }

  return [object isKindOfClass:self.class] && [self isEqualToPatchAndValues:object];
}

- (BOOL)isEqualToPatchAndValues:(nullable DEPatchAndValuesModel *)other
{
  if (self == other) {
    return YES;
  }

  return other && (_patch == other->_patch || [_patch isEqual:other->_patch]) &&
    (_values == other->_values || [_values isEqualToDictionary:other->_values]) &&
    (_resources == other->_resources || [_resources isEqualToArray:other->_resources]);
}

@end
