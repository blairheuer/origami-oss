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

#import <DYLayout/DYTypes.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/// Basic type for spacing that can be controlled by a layout system.
D_FINAL_CLASS
@interface DYSpacing : NSObject

D_INIT_AND_NEW_UNAVAILABLE

+ (instancetype)Zero;

/// Fills the space evenly around content.
+ (instancetype)Evenly;

/// Fills space between content.
+ (instancetype)Between;

- (instancetype)initFixed:(DYFloat)x NS_DESIGNATED_INITIALIZER;
+ (instancetype)Fixed:(DYFloat)x;

/// @returns the value when is fixed, otherwise is nil.
@property (nullable, nonatomic, readonly) NSNumber *value;

@property (nonatomic, readonly) BOOL isEvenly;
@property (nonatomic, readonly) BOOL isBetween;

@end

NS_ASSUME_NONNULL_END
