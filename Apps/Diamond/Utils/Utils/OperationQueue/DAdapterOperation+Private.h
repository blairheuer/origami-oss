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

NS_ASSUME_NONNULL_BEGIN

/**
 Private API used by NSOperationQueue+DAdditions to provide previous/next.
 */
@interface DBaseAdapterOperation (Private)

/// Expected number of previous operations. Set by subclass.
@property (nonatomic, assign) NSUInteger expectedPreviousOperationCount;

/// Expected number of next operations. Set by subclass.
@property (nonatomic, assign) NSUInteger expectedNextOperationCount;

/// Previous operations. Will be set by DOperationConfig::configureOperations().
@property (nonatomic, strong) NSArray<__kindof NSOperation *> *previousOperations;

/// Next operations. Will be set by DOperationConfig::configureOperations().
@property (nonatomic, strong) NSArray<__kindof NSOperation *> *nextOperations;

@end

NS_ASSUME_NONNULL_END
