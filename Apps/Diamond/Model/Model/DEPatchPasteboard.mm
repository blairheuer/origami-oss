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

#import "DEPatchPasteboard.h"

#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEResourceInfo.h>
#import <Model/DEValue.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchPasteboard

- (instancetype)initWithGraph:(nullable DEPatchGraph *)graph
                    hierarchy:(nullable DELayerHierarchy *)hierarchy
                       values:(nullable DIdentifierDictionary<DEValue *> *)values
                    resources:(nullable NSArray<DEResourceInfo *> *)resources
           resourcesCachePath:(nullable NSURL *)resourcesCachePath
           externalComponents:(nullable NSDictionary<NSString *, DEExternalComponent *> *)externalComponents
           documentComponents:(nullable NSDictionary<NSString *, DEComponentAndValues *> *)documentComponents
{
  self = [super init];
  if (self) {
    _graph = [graph copy];
    _hierarchy = [hierarchy copy];
    _values = [values copy];
    _resources = [resources copy];
    _resourcesCachePath = [resourcesCachePath copy];
    _externalComponents = [externalComponents copy];
    _documentComponents = [documentComponents copy];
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
  if (![object isKindOfClass:[DEPatchPasteboard class]]) {
    return NO;
  }
  DEPatchPasteboard *other = object;
  return DEModelObjectsEqual(_graph, other->_graph) && DEModelObjectsEqual(_hierarchy, other->_hierarchy) &&
    DEModelObjectsEqual(_values, other->_values) && DEModelObjectsEqual(_resources, other->_resources) &&
    DEModelObjectsEqual(_resourcesCachePath, other->_resourcesCachePath) &&
    DEModelObjectsEqual(_externalComponents, other->_externalComponents) &&
    DEModelObjectsEqual(_documentComponents, other->_documentComponents);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _graph.hash);
  hash = DEModelHashCombine(hash, _hierarchy.hash);
  hash = DEModelHashCombine(hash, _values.hash);
  hash = DEModelHashCombine(hash, _resources.hash);
  hash = DEModelHashCombine(hash, _resourcesCachePath.hash);
  hash = DEModelHashCombine(hash, _externalComponents.hash);
  return DEModelHashCombine(hash, _documentComponents.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t graph: %@; \n\t hierarchy: %@; \n\t values: %@; \n\t resources: %@; \n\t resourcesCachePath: %@; \n\t externalComponents: %@; \n\t documentComponents: %@; \n",
      [super description],
      _graph,
      _hierarchy,
      _values,
      _resources,
      _resourcesCachePath,
      _externalComponents,
      _documentComponents];
}

@end

NS_ASSUME_NONNULL_END
