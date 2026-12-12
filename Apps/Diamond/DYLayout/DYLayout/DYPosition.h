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

#import <QuartzCore/QuartzCore.h>

#import <DYLayout/DYEnums.h>
#import <DYLayout/DYTypes.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/// Basic object to hold a position that can either be fixed or controlled by the layout system.
D_FINAL_CLASS
@interface DYPosition : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithX:(DYFloat)x Y:(DYFloat)y anchor:(CGPoint)anchor NS_DESIGNATED_INITIALIZER;

+ (instancetype)Relative;
+ (instancetype)Zero;
+ (instancetype)X:(DYFloat)x Y:(DYFloat)y;
// Fixed positions can also be relative to its parent with anchor/alignment.
+ (instancetype)X:(DYFloat)x Y:(DYFloat)y anchor:(CGPoint)anchor;
+ (instancetype)X:(DYFloat)x Y:(DYFloat)y alignment:(DYAlignment)alignment;
+ (instancetype)fromCGPoint:(CGPoint)point;

@property (nonatomic, readonly) DYFloat x;
@property (nonatomic, readonly) DYFloat y;
@property (nonatomic, readonly) CGPoint anchor;

@property (nonatomic, readonly) BOOL isRelative;

@end

NS_ASSUME_NONNULL_END
