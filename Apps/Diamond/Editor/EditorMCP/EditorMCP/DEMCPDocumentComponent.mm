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

#import "DEMCPDocumentComponent.h"

#import <Model/DEComposition.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <Model/DETraverseContainerOptions.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPDocumentComponent

- (instancetype)initWithComponent:(DEComponent *)component external:(BOOL)external
{
  self = [super init];
  if (self) {
    _component = component;
    _external = external;
  }
  return self;
}

+ (NSArray<DEMCPDocumentComponent *> *)componentsOfComposition:(DEComposition *)composition
{
  NSOrderedSet<NSString *> *const ordering =
    composition.root.editorData.documentComponentOrdering ?: [NSOrderedSet orderedSet];
  NSArray<DEComponent *> *const documentComponents = [composition.documentComponents.allObjects
    sortedArrayUsingComparator:^NSComparisonResult(DEComponent *a, DEComponent *b) {
      const NSUInteger indexA = [ordering indexOfObject:a.prototype];
      const NSUInteger indexB = [ordering indexOfObject:b.prototype];
      if (indexA != indexB) {
        return indexA < indexB ? NSOrderedAscending : NSOrderedDescending;
      }
      return [a.name localizedStandardCompare:b.name];
    }];
  NSArray<DEExternalComponent *> *const externalComponents = [composition.externalComponents.allObjects
    sortedArrayUsingComparator:^NSComparisonResult(DEExternalComponent *a, DEExternalComponent *b) {
      return [a.component.name localizedStandardCompare:b.component.name];
    }];

  NSArray<DEMCPDocumentComponent *> *const documentEntries = [[documentComponents filter:^BOOL(DEComponent *component) {
    return !component.isVirtualLayerComponent;
  }] map:^id(DEComponent *component) {
    return [[DEMCPDocumentComponent alloc] initWithComponent:component external:NO];
  }];
  NSArray<DEMCPDocumentComponent *> *const externalEntries =
    [[externalComponents filter:^BOOL(DEExternalComponent *external) {
      return !external.component.isVirtualLayerComponent;
    }] map:^id(DEExternalComponent *external) {
      return [[DEMCPDocumentComponent alloc] initWithComponent:external.component external:YES];
    }];
  return [documentEntries arrayByAddingObjectsFromArray:externalEntries];
}

/// The external component itself or one of its direct or transitive dependencies, when its prototype matches.
static DEComponent *_Nullable _componentWithPrototypeInExternalComponent(DEExternalComponent *external,
                                                                         NSString *prototype)
{
  if ([external.component.prototype isEqualToString:prototype]) {
    return external.component;
  }
  for (DEExternalComponent *dependency in external.directDependencies.allValues) {
    if (DEComponent *const component = _componentWithPrototypeInExternalComponent(dependency, prototype)) {
      return component;
    }
  }
  return nil;
}

+ (nullable DEMCPDocumentComponent *)componentWithPrototype:(NSString *)prototype
                                                composition:(DEComposition *)composition
{
  if (DEComponent *const component = [composition documentComponentWithPrototype:prototype]) {
    return [[DEMCPDocumentComponent alloc] initWithComponent:component external:NO];
  }
  for (DEExternalComponent *external in composition.externalComponents) {
    if (DEComponent *const component = _componentWithPrototypeInExternalComponent(external, prototype)) {
      return [[DEMCPDocumentComponent alloc] initWithComponent:component external:YES];
    }
  }
  return nil;
}

+ (NSCountedSet<NSString *> *)instanceCountsOfComposition:(DEComposition *)composition
{
  NSCountedSet<NSString *> *const instanceCounts = [NSCountedSet set];
  [composition
    traverseAllInstances:DETraverseContainerAll
           traverseBlock:^(DEPatchContainer *container, DEPatchInstance *instance, DEContainerType containerType) {
             [instanceCounts addObject:instance.prototype];
           }];
  return instanceCounts;
}

@end

NS_ASSUME_NONNULL_END
