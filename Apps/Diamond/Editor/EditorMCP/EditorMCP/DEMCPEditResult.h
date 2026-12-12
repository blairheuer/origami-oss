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

NS_ASSUME_NONNULL_BEGIN

/// What an `edit` lookup found, or why it found nothing, in words for the agent.
D_FINAL_CLASS
@interface DEMCPEditResult<__covariant ObjectType> : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithValue:(nullable ObjectType)value
                 errorMessage:(nullable NSString *)errorMessage NS_DESIGNATED_INITIALIZER;

+ (instancetype)resultWithValue:(ObjectType)value;

+ (instancetype)resultWithErrorMessage:(NSString *)errorMessage;

/// Set unless `errorMessage` is.
@property (nullable, nonatomic, readonly, strong) ObjectType value;

@property (nullable, nonatomic, readonly, copy) NSString *errorMessage;

@end

NS_ASSUME_NONNULL_END
