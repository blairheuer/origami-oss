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

#import <diamond/foundation/ResourceReference.h>
#import <diamond/foundation/types.h>
#import <diamond/foundation/types_generated.h>

NS_ASSUME_NONNULL_BEGIN

@interface DResourceReference : NSObject

+ (instancetype)newWithResourceReference:(diamond::engine::ResourceReference)resourceReference;

@property (nonatomic, readonly, assign) diamond::engine::ResourceReference resourceReference;

@property (nonatomic, readonly, assign) diamond::engine::Type type;
@property (nonatomic, readonly, assign) diamond::engine::ID identifier;

@end

NS_ASSUME_NONNULL_END
