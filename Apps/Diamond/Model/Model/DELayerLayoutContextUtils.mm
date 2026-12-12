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

#import "DELayerLayoutContextUtils.h"

#import <Model/DELayer+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortValueReader.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEPatchContainer (PrivateLayoutContext)

- (BOOL)shouldLayoutBeEnabledForTopLevelLayers;

@end

@implementation DEPatchContainer (PrivateLayoutContext)

- (BOOL)shouldLayoutBeEnabledForTopLevelLayers
{
  NSAssert(0, @"should be overridden");
  return NO;
}

@end

@implementation DERoot (PrivateLayoutContext)

- (BOOL)shouldLayoutBeEnabledForTopLevelLayers
{
  return NO;
}

@end

@implementation DEComponent (PrivateLayoutContext)

- (BOOL)shouldLayoutBeEnabledForTopLevelLayers
{
  return YES;
}

@end

DELayerLayoutContextQueryResult layoutInfoForLayer(DEPatchInstance *const layerPatch,
                                                   DEPatchContainer *const container,
                                                   id<DEPortValueReader> portValuesReader,
                                                   id<DEMainLookup> mainLookup)
{
  auto result = DELayerLayoutContextQueryResult();

  result.parentHierarchy = [container.layerHierarchy findParentOfLayerWithIdentifier:layerPatch.identifier];
  if (!result.parentHierarchy) {
    return result;
  }

  // If the parent hierarchy is the same as the container, and the container is a main component
  // layerPatch is then the main layer on the component, and for main components we enable layout in all of them.
  if (result.parentHierarchy.identifier == container.identifier && container.shouldLayoutBeEnabledForTopLevelLayers) {
    result.layoutEnabledOnParent = YES;
    return result;
  }

  result.parentLayerPatch = [container findPatchWithIdentifier:result.parentHierarchy.identifier];
  if (!result.parentLayerPatch) {
    result.onRootLayerInComponent = !container.isRoot;
    return result;
  }

  if (![result.parentLayerPatch isLayoutSystemContainer:mainLookup]) {
    return result;
  }
  result.layoutEnabledOnParent = [result.parentLayerPatch layoutIsEnabledForContainerWithPortReader:portValuesReader
                                                                                         mainLookup:mainLookup];

  if (result.layoutEnabledOnParent) {
    result.isAbsolutelyPositionedInLayoutSystem = [layerPatch layoutPositionIsAbsoluteWithPortReader:portValuesReader];
  }

  return result;
}

NS_ASSUME_NONNULL_END
