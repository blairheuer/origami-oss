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

#import <Model/DETraverseContainerOptions.h>
#import <Utils/DDefines.h>

@class DEPatchContainer;
@class DEPatchInstance;

@protocol DEPortValueReader;

NS_ASSUME_NONNULL_BEGIN

typedef NSUInteger (^DEInstanceCountBlock)(DEPatchContainer *container,
                                           DEPatchInstance *instance,
                                           id<DEPortValueReader> portValueReader);

D_FINAL_CLASS
@interface DECompositionCountingOperation : NSObject

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, readonly) DETraverseContainerOptions options;

+ (instancetype)operationWithTraverseOptions:(DETraverseContainerOptions)options
                               countingBlock:(DEInstanceCountBlock)countingBlock;

- (void)evaluateInstance:(DEPatchInstance *)instance
             onContainer:(DEPatchContainer *)container
     withPortValueReader:(id<DEPortValueReader>)portReader;

- (NSInteger)result;

@end

NS_ASSUME_NONNULL_END
