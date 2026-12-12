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

#import "DEMCPPatchLocation.h"

#include <utility>
#include <vector>

#import <EditorLib/DEModelController.h>
#import <EditorMCP/DEMCPDocumentComponent.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchIndexPathModel.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Search.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/PatchIndexPath.h>

NS_ASSUME_NONNULL_BEGIN

using DEMCPPathSegments = std::vector<std::pair<DEIdentifier, NSUInteger>>;

/// The instances walked from a container and the container the last one leads to.
struct DEMCPInstanceWalk {
  NSArray<NSDictionary<NSString *, id> *> *entries;
  DEPatchContainer *_Nullable container;
};

static DEMCPPathSegments _segments(DEPatchIndexPathModel *_Nullable path)
{
  DEMCPPathSegments segments;
  if (path) {
    path.enginePatchIndexPath.enumerate([&segments](const diamond::engine::PatchID patchID,
                                                    const diamond::engine::LoopIndex loopIndex,
                                                    const size_t depth) {
      segments.emplace_back(patchID, loopIndex);
      return true;
    });
  }
  return segments;
}

static NSString *_shortID(DEIdentifier identifier, DEPatchContainer *container, DEModelController *modelController)
{
  return [[modelController compactIdentifierRegistryForContainer:container] compactStringForIdentifier:identifier]
    ?: [NSString stringWithFormat:@"%llx", identifier];
}

/// Walks segments [index, end) as component instances from `container`.
static DEMCPInstanceWalk _walk(DEPatchContainer *container,
                               const DEMCPPathSegments &segments,
                               size_t index,
                               size_t end,
                               DEModelController *modelController)
{
  if (index >= end) {
    return
    {
      .entries = @[], .container = container
    };
  }
  const auto &[instanceID, loopIndex] = segments[index];
  NSDictionary<NSString *, id> *const entry = @{
    @"container" : DEMCPContainerKey(container),
    @"instance" : _shortID(instanceID, container, modelController),
    @"loopIndex" : @(loopIndex),
  };
  DEPatchInstance *const instance = [container findPatchWithIdentifier:instanceID];
  DEMCPDocumentComponent *const component = instance
    ? [DEMCPDocumentComponent componentWithPrototype:instance.prototype composition:modelController.composition]
    : nil;
  if (!component) {
    return
    {
      .entries = @[ entry ], .container = nil
    };
  }
  const DEMCPInstanceWalk rest = _walk(component.component, segments, index + 1, end, modelController);
  return
  {
    .entries = [@[ entry ] arrayByAddingObjectsFromArray:rest.entries], .container = rest.container
  };
}

NSString *DEMCPContainerKey(DEPatchContainer *container)
{
  return container.isRoot ? @"root" : container.prototype;
}

NSArray<NSDictionary<NSString *, id> *> *DEMCPInstancePathEntries(DEPatchContainer *container,
                                                                  DEPatchIndexPathModel *_Nullable instancePath,
                                                                  DEModelController *modelController)
{
  const DEMCPPathSegments segments = _segments(instancePath);
  return _walk(container, segments, 0, segments.size(), modelController).entries;
}

/// The location of the patch at the end of `segments`, walking the instances from `base`.
static NSDictionary<NSString *, id> *
_locationFromBase(DEPatchContainer *base, const DEMCPPathSegments &segments, DEModelController *modelController)
{
  const DEMCPInstanceWalk walk = _walk(base, segments, 0, segments.size() - 1, modelController);
  DEPatchContainer *const container = walk.container;
  if (!container) {
    // An instance on the way is no longer there.
    return @{@"path" : walk.entries, @"gone" : @YES};
  }
  const DEIdentifier patchID = segments.back().first;
  DEPatchInstance *const patch = [container findPatchWithIdentifier:patchID];
  NSMutableDictionary<NSString *, id> *const location = [NSMutableDictionary dictionary];
  location[@"container"] = DEMCPContainerKey(container);
  if (walk.entries.count > 0) {
    location[@"path"] = walk.entries;
  }
  location[@"patch"] = _shortID(patchID, container, modelController);
  if (patch) {
    location[@"name"] = patch.name;
  } else {
    location[@"gone"] = @YES;
  }
  return location;
}

NSDictionary<NSString *, id> *_Nullable DEMCPLocationOfPatchPath(DEPatchIndexPathModel *patchPath,
                                                                 DEModelController *modelController)
{
  const DEMCPPathSegments segments = _segments(patchPath);
  if (segments.empty()) {
    return nil;
  }
  DEPatchContainer *const root = modelController.composition.root;
  const DEIdentifier firstPatchID = segments.front().first;
  if ([root findPatchWithIdentifier:firstPatchID]) {
    return _locationFromBase(root, segments, modelController);
  }
  // Main components on the canvas run in their own evaluators, whose paths start at the main.
  DEMCPDocumentComponent *const main = [[DEMCPDocumentComponent componentsOfComposition:modelController.composition]
    de_firstObjectPassingTest:^BOOL(DEMCPDocumentComponent *component, NSUInteger idx, BOOL *stop) {
      return [component.component findPatchWithIdentifier:firstPatchID] != nil;
    }];
  if (!main) {
    return _locationFromBase(root, segments, modelController);
  }
  NSMutableDictionary<NSString *, id> *const location =
    [_locationFromBase(main.component, segments, modelController) mutableCopy];
  location[@"observing"] = @"defaults";
  if (NSArray *const path = location[@"path"]) {
    // These instances are inside the main, not reached from the root.
    location[@"pathFromMain"] = path;
    [location removeObjectForKey:@"path"];
  }
  return location;
}

NS_ASSUME_NONNULL_END
