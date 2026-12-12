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

#import <EditorLib/DEModelController.h>
#import <Model/DEIdentifier.h>

@class DEPatchIndexPathModel;
@class DERenderStateSnapshot;
@class DERuntimeValues;

NS_ASSUME_NONNULL_BEGIN

@interface DEModelController (RuntimeValues)

/**
 Asks the engine once for the current values of the container instance at `instancePath` in the evaluator (the Viewer
 for the root and the instances in it, a component main for its default values), leaving what the editor observes
 alone. `completion` runs on the main thread, with nil when that evaluator is not running here or the instance is not
 running.
 */
- (void)requestRuntimeValuesForEvaluatorID:(DEIdentifier)evaluatorID
                              instancePath:(nullable DEPatchIndexPathModel *)instancePath
                                 loopIndex:(NSUInteger)loopIndex
                             fullLoopPorts:(NSSet<NSNumber *> *)fullLoopPorts
                                completion:(void (^)(DERuntimeValues *_Nullable runtimeValues))completion;

/// Asks the engine once for the whole layer tree the Viewer renders now. `completion` runs on the main thread, with nil
/// when the Viewer is not running.
- (void)requestViewerRenderStateWithCompletion:(void (^)(DERenderStateSnapshot *_Nullable snapshot))completion;

/// Restarts the prototype, like the Viewer's restart button: the engine runs it again from its first frame. `completion`
/// runs on the main thread once the engine has restarted.
- (void)restartPrototypeWithCompletion:(void (^)(void))completion;

@end

NS_ASSUME_NONNULL_END
