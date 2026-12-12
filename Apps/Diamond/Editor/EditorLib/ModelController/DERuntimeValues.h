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

#import <Utils/DDefines.h>

@class DEValue;

NS_ASSUME_NONNULL_BEGIN

/// The values one container instance had at one frame, read once from the engine (-[DEModelController
/// requestRuntimeValuesForEvaluatorID:instancePath:loopIndex:fullLoopPorts:completion:]). Keys are port, patch or layer
/// identifiers.
D_FINAL_CLASS
@interface DERuntimeValues : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithFrameNumber:(int64_t)frameNumber
                         portValues:(NSDictionary<NSNumber *, DEValue *> *)portValues
                     fullLoopValues:(NSDictionary<NSNumber *, NSArray<DEValue *> *> *)fullLoopValues
                      loopedPortIDs:(NSSet<NSNumber *> *)loopedPortIDs
                    patchLoopCounts:(NSDictionary<NSNumber *, NSNumber *> *)patchLoopCounts
                    layerLoopCounts:(NSDictionary<NSNumber *, NSNumber *> *)layerLoopCounts
                       errorPatches:(NSSet<NSNumber *> *)errorPatches NS_DESIGNATED_INITIALIZER;

@property (nonatomic, readonly, assign) int64_t frameNumber;
/// Every output of the container and the inputs they write to, at the requested loop index.
@property (nonatomic, readonly, copy) NSDictionary<NSNumber *, DEValue *> *portValues;
/// The whole loop of each requested full loop port that is looped.
@property (nonatomic, readonly, copy) NSDictionary<NSNumber *, NSArray<DEValue *> *> *fullLoopValues;
/// The ports whose value is a loop.
@property (nonatomic, readonly, copy) NSSet<NSNumber *> *loopedPortIDs;
@property (nonatomic, readonly, copy) NSDictionary<NSNumber *, NSNumber *> *patchLoopCounts;
@property (nonatomic, readonly, copy) NSDictionary<NSNumber *, NSNumber *> *layerLoopCounts;
/// Patches with errors in the evaluator, in any container.
@property (nonatomic, readonly, copy) NSSet<NSNumber *> *errorPatches;

@end

NS_ASSUME_NONNULL_END
