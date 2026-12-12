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

@class DEAIGenerationPaletteEntry;

NS_ASSUME_NONNULL_BEGIN

typedef void (^DEAIGenerationModelDiscoveryCompletion)(NSArray<NSString *> *_Nullable models, NSError *_Nullable error);

@interface DEAIGenerationModelDiscoveryService : NSObject

- (void)discoverModelsForEntry:(DEAIGenerationPaletteEntry *)entry
                    completion:(DEAIGenerationModelDiscoveryCompletion)completion;

- (instancetype)init NS_DESIGNATED_INITIALIZER;
+ (instancetype)new NS_UNAVAILABLE;

@end

NS_ASSUME_NONNULL_END
