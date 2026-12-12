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

#import "DEInspectorSelection.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

typedef NS_ENUM(NSUInteger, DEInspectorSelectionSubtype) {
  DEInspectorSelectionSubtypeInstances,
  DEInspectorSelectionSubtypeContainer,
};

NS_ASSUME_NONNULL_BEGIN

@interface DEInspectorSelection ()

- (instancetype)initWithSubtype:(DEInspectorSelectionSubtype)subtype
                         layers:(nullable NSArray<DEPatchInstance *> *)layers
                      component:(nullable DEPatchContainer *)component;

@end

@implementation DEInspectorSelection {
  DEInspectorSelectionSubtype _subtype;
  NSArray<DEPatchInstance *> *_Nullable _instances_layers;
  DEPatchContainer *_Nullable _container_component;
}

+ (instancetype)containerWithComponent:(DEPatchContainer *)component
{
  DEReportMustFixIfNil(component, @"Expected `component` to be non-nil");
  return [[self alloc] initWithSubtype:DEInspectorSelectionSubtypeContainer layers:nil component:component];
}

+ (instancetype)instancesWithLayers:(NSArray<DEPatchInstance *> *)layers
{
  DEReportMustFixIfNil(layers, @"Expected `layers` to be non-nil");
  return [[self alloc] initWithSubtype:DEInspectorSelectionSubtypeInstances layers:layers component:nil];
}

- (instancetype)initWithSubtype:(DEInspectorSelectionSubtype)subtype
                         layers:(nullable NSArray<DEPatchInstance *> *)layers
                      component:(nullable DEPatchContainer *)component
{
  self = [super init];
  if (self) {
    _subtype = subtype;
    _instances_layers = [layers copy];
    _container_component = [component copy];
  }
  return self;
}

- (id)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DEInspectorSelection class]]) {
    return NO;
  }
  DEInspectorSelection *other = object;
  return _subtype == other->_subtype && DEModelObjectsEqual(_instances_layers, other->_instances_layers) &&
    DEModelObjectsEqual(_container_component, other->_container_component);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _subtype);
  hash = DEModelHashCombine(hash, _instances_layers.hash);
  return DEModelHashCombine(hash, _container_component.hash);
}

- (NSString *)description
{
  switch (_subtype) {
    case DEInspectorSelectionSubtypeInstances:
      return [NSString stringWithFormat:@"%@ - instances \n\t layers: %@; \n", [super description], _instances_layers];
    case DEInspectorSelectionSubtypeContainer:
      return
        [NSString stringWithFormat:@"%@ - container \n\t component: %@; \n", [super description], _container_component];
    default:
      DEReportMustFix(@"Unknown DEInspectorSelection subtype: %tu", _subtype);
      return [super description];
  }
}

- (void)matchInstances:(nullable NS_NOESCAPE DEInspectorSelectionInstancesMatchHandler)instancesMatchHandler
             container:(nullable NS_NOESCAPE DEInspectorSelectionContainerMatchHandler)containerMatchHandler
{
  switch (_subtype) {
    case DEInspectorSelectionSubtypeInstances:
      if (instancesMatchHandler) {
        instancesMatchHandler(_instances_layers);
      }
      return;
    case DEInspectorSelectionSubtypeContainer:
      if (containerMatchHandler) {
        containerMatchHandler(_container_component);
      }
      return;
    default:
      DEReportMustFix(@"Unknown DEInspectorSelection subtype: %tu", _subtype);
      return;
  }
}

@end

NS_ASSUME_NONNULL_END
