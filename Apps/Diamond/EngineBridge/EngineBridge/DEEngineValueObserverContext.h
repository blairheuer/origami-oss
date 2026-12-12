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

#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

@class DEPatchIndexPathModel;

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEEngineValueObserverContext : NSObject <NSCopying>

/**
 * fullLoopPorts are the ports where we want to see all values from the loops, not just one. If we have the loop inspector open then the port ID of that port will be in here
 */
@property (nonatomic, readonly, copy) NSSet<NSNumber *> *fullLoopPorts;
/**
 * When a single value is shown for a looped port, then it will be from this loopIndex
 */
@property (nonatomic, readonly) NSUInteger loopIndex;
/**
 * scopePatchId is either a containerID, or the XORed ID of an instance (inside an instance, etc)
 */
@property (nullable, nonatomic, readonly, copy) DEPatchIndexPathModel *instancePath;
/**
 * evaluatorID is the evaluator we are getting values from. Usually the Viewer or the ID for a Component main
 */
@property (nonatomic, readonly) DEIdentifier evaluatorID;
/**
 * If the scopePatchId is the ID of an instance, then containerID is the ID of the main. Else, containerID is the ID of the root or main component we are observing
 */
@property (nonatomic, readonly) DEIdentifier containerID;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithFullLoopPorts:(NSSet<NSNumber *> *)fullLoopPorts
                            loopIndex:(NSUInteger)loopIndex
                         instancePath:(nullable DEPatchIndexPathModel *)instancePath
                          evaluatorID:(DEIdentifier)evaluatorID
                          containerID:(DEIdentifier)containerID NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
