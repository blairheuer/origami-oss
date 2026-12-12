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

@class DEWelcomeWindowItem;

typedef void (^DEWelcomeWindowFetcherSuccessBlock)(NSArray<DEWelcomeWindowItem *> *items, NSArray<NSString *> *filters);
typedef void (^DEWelcomeWindowFetcherFailureBlock)(NSString *fileName, NSError *error);

@protocol DEWelcomeWindowFetcher <NSObject>

/// Should set success and failure block before triggering fetch manually.
/// Fetcher is allowed to call success and failure blocks async when updates exist.
- (void)fetch;

/// Sets the success block to call on a successful fetch, or async when new data is available.
- (void)setFetchSuccessBlock:(nullable DEWelcomeWindowFetcherSuccessBlock)successBlock;

/// Sets the success block to call on a successful fetch, or async when an issue occurs.
- (void)setFetchFailureBlock:(nullable DEWelcomeWindowFetcherFailureBlock)failureBlock;

/// Whether this fetcher should include the All filter with filters.
- (BOOL)includesAllFilter;

@end

NS_ASSUME_NONNULL_END
