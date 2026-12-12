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

/// Basic type that represents the amount of expansion or shrinkage of a rectangle. Often used to describe Margin and Padding.
D_FINAL_CLASS
@interface DYEdgeInsets : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithT:(DYFloat)t R:(DYFloat)r B:(DYFloat)b L:(DYFloat)l NS_DESIGNATED_INITIALIZER;

+ (instancetype)Zero;

+ (instancetype)T:(DYFloat)t R:(DYFloat)r B:(DYFloat)b L:(DYFloat)l;

+ (instancetype)Same:(DYFloat)same;

+ (instancetype)Top:(DYFloat)t;
+ (instancetype)Right:(DYFloat)r;
+ (instancetype)Bottom:(DYFloat)b;
+ (instancetype)Left:(DYFloat)l;

+ (instancetype)Horizontal:(DYFloat)h;
+ (instancetype)Vertical:(DYFloat)v;
+ (instancetype)H:(DYFloat)h V:(DYFloat)v;

@property (nonatomic, readonly) DYFloat top;
@property (nonatomic, readonly) DYFloat right;
@property (nonatomic, readonly) DYFloat bottom;
@property (nonatomic, readonly) DYFloat left;

@end

NS_ASSUME_NONNULL_END
