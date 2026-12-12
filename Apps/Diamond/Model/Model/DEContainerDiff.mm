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

#import "DEContainerDiff.h"

#import <Model/DComponentReference+Mutations.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DEDiffResult.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DELayerHierarchyDiff.h>
#import <Model/DEPatchGraphDiff.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPortDiff.h>
#import <Model/DEPortModel.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEContainerDiff {
  NSArray<DELayerHierarchyEdit *> *_layerHierarchyEditScript; // lazily computed.
}

+ (nullable instancetype)diffChangesFromContainer:(DEPatchContainer *)oldContainer
                                      toContainer:(DEPatchContainer *)updatedContainer
{
  if (DEComponent *oldComponent = DESafeCastToClass(oldContainer, DEComponent)) {
    if (DEComponent *updatedComponent = DESafeCastToClass(updatedContainer, DEComponent)) {
      return [DEComponentDiff diffChangesFromComponent:oldComponent toComponent:updatedComponent];
    }
  }

  if (DERoot *oldRoot = DESafeCastToClass(oldContainer, DERoot)) {
    if (DERoot *updatedRoot = DESafeCastToClass(updatedContainer, DERoot)) {
      return [DERootDiff diffChangesFromRoot:oldRoot toRoot:updatedRoot];
    }
  }

  return nil;
}

- (nullable instancetype)initWithDiffChangesFromContainer:(DEPatchContainer *)oldContainer
                                              toContainer:(DEPatchContainer *)newContainer
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _patchGraphDiff = [DEPatchGraphDiff diffChangesFromPatch:oldContainer toPatch:newContainer];
  if (!_patchGraphDiff) {
    return nil;
  }

  _oldContainer = [oldContainer copy];

  // NOTE: THIS IS VERY IMPORTANT AND THIS IS WHAT UPDATES THE VERSION UUID ON COMPONENTS!
  //
  // If this is a component and we detected any changes, then we want to store the updated
  // container with a version bump. This is where the version gets bumped. It is the last
  // step before the component is stored in the model controller and engine.
  //
  // This is a little side-effect-y but this is the best spot that I could find to do this
  // that was not (1) doing it way too many times per change and (2) possibly missing some.
  if (self.didAnythingChange && DESafeCastToClass(newContainer, DEComponent)) {
    _updatedContainer = [newContainer modelWithComponentReferenceVersionBumped];
  } else {
    _updatedContainer = [newContainer copy];
  }

  return self;
}

- (DEIdentifier)identifier
{
  return _patchGraphDiff.updatedPatch.identifier;
}

- (BOOL)didAnythingChange
{
  return _patchGraphDiff.didAnythingChange;
}

- (NSArray<DELayerHierarchyEdit *> *)layerHierarchyEditScript
{
  if (!_layerHierarchyEditScript) {
    _layerHierarchyEditScript = [DELayerHierarchyDiff editScriptFrom:_patchGraphDiff.oldPatch.layerHierarchy.root
                                                                  to:_patchGraphDiff.updatedPatch.layerHierarchy.root];
  }
  return _layerHierarchyEditScript;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DEContainerDiff class]]) {
    return NO;
  }

  return [self isEqualToContainerDiff:object];
}

- (BOOL)isEqualToContainerDiff:(DEContainerDiff *)other
{
  return other && self.identifier == other.identifier &&
    (_patchGraphDiff == other->_patchGraphDiff || [_patchGraphDiff isEqual:other->_patchGraphDiff]);
}

- (NSUInteger)hash
{
  return self.identifier;
}

- (instancetype)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

@end

@implementation DERootDiff

@dynamic updatedContainer;
@dynamic oldContainer;

+ (nullable instancetype)diffChangesFromRoot:(DEPatchContainer *)oldRoot toRoot:(DEPatchContainer *)newRoot
{
  return [[DERootDiff alloc] initWithDiffChangesFromContainer:oldRoot toContainer:newRoot];
}

@end

@implementation DEComponentDiff

@dynamic updatedContainer;
@dynamic oldContainer;

- (nullable instancetype)initWithChangesFromComponent:(DEPatchContainer *)oldComponent
                                          toComponent:(DEPatchContainer *)newComponent
{
  self = [super initWithDiffChangesFromContainer:oldComponent toContainer:newComponent];
  if (!self) {
    return nil;
  }

  DEDiffResult<DEPortModel *> *inputPortDiff = [DEDiffResult
    diffResultForIdentifiableObjects:oldComponent.inputs
                          newObjects:newComponent.inputs
                  changedObjectBlock:^id _Nullable(DEPortModel *_Nonnull oldObj, DEPortModel *_Nonnull newObj) {
                    return [DEPortDiff diffChangesFromPort:oldObj toPort:newObj];
                  }];
  _addedInputs = inputPortDiff.added;
  _changedInputs = inputPortDiff.changed;
  _removedInputs = inputPortDiff.deleted;

  DEDiffResult<DEPortModel *> *outputPortDiff = [DEDiffResult
    diffResultForIdentifiableObjects:oldComponent.outputs
                          newObjects:newComponent.outputs
                  changedObjectBlock:^id _Nullable(DEPortModel *_Nonnull oldObj, DEPortModel *_Nonnull newObj) {
                    return [DEPortDiff diffChangesFromPort:oldObj toPort:newObj];
                  }];
  _addedOutputs = outputPortDiff.added;
  _changedOutputs = outputPortDiff.changed;
  _removedOutputs = outputPortDiff.deleted;

  return self;
}

+ (nullable instancetype)diffChangesFromComponent:(DEPatchContainer *)oldComponent
                                      toComponent:(DEPatchContainer *)newComponent
{
  return [[DEComponentDiff alloc] initWithChangesFromComponent:oldComponent toComponent:newComponent];
}

@end

NS_ASSUME_NONNULL_END
