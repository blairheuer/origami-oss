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

@class DEModelController;
@class DEPatchContainer;
@class DEPatchIndexPathModel;

NS_ASSUME_NONNULL_BEGIN

/// "root" or the container's prototype, as the tools name containers.
NSString *DEMCPContainerKey(DEPatchContainer *container);

/// The component instances entered from `container` along `instancePath`, each `{ container, instance, loopIndex }` with
/// the container it is in and its short id there. Stops at an instance that is not a component instance.
NSArray<NSDictionary<NSString *, id> *> *DEMCPInstancePathEntries(DEPatchContainer *container,
                                                                  DEPatchIndexPathModel *_Nullable instancePath,
                                                                  DEModelController *modelController);

/**
 Where a patch instance is, for agents: `{ container, path, patch, name }`. `path` lists the component instances from the
 root as editor_state shows them (left out when empty), `container` and `patch` are the patch's container and short id,
 so the location can be passed to show. Locations are read against the document as it is now: `gone` marks a
 patch (or an instance on the way) that is no longer there, deleted or moved since. A patch in a main component that
 runs on the canvas (its own evaluator) has `observing: "defaults"`, and the instances inside the main as `pathFromMain`.
 nil for an empty path.
 */
NSDictionary<NSString *, id> *_Nullable DEMCPLocationOfPatchPath(DEPatchIndexPathModel *patchPath,
                                                                 DEModelController *modelController);

NS_ASSUME_NONNULL_END
