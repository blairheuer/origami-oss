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
#import <QuartzCore/QuartzCore.h>

#import <DYLayout/DYTypes.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

#pragma mark - Dimension Type

/// Basic object to hold a size axis dimension that can either be fixed or controlled by the layout system.
D_FINAL_CLASS
@interface DYDimension : NSObject

D_INIT_AND_NEW_UNAVAILABLE

+ (instancetype)Grow;
+ (instancetype)Auto;
+ (instancetype)Zero;
- (instancetype)initFixed:(DYFloat)v;
+ (instancetype)Fixed:(DYFloat)x;
- (instancetype)initPercentage:(DYFloat)p;
+ (instancetype)Percentage:(DYFloat)x;
- (instancetype)withMinValue:(DYFloat)value;
- (instancetype)withMaxValue:(DYFloat)value;

/// @returns the scalar value when the dimension is fixed or percentage, otherwise returns nil.
@property (nullable, nonatomic, readonly) NSNumber *value;

/// @returns the value if the dimension is a percentage value, otherwise returns nil.
@property (nullable, nonatomic, readonly) NSNumber *percentage;

/// @returns the value of the minimum value of the dimension, otherwise return nil.
@property (nullable, nonatomic, readonly) NSNumber *minValue;

/// @returns the value of the maximum value of the dimension, otherwise return nil.
@property (nullable, nonatomic, readonly) NSNumber *maxValue;

@property (nonatomic, readonly) BOOL isAuto;
@property (nonatomic, readonly) BOOL isGrow;
@property (nonatomic, readonly) BOOL isFixed;
@property (nonatomic, readonly) BOOL isPercentage;

@end

#pragma mark - Size Type

/// Basic object to hold a size where any of its axis can be either controlled by the layout system or fixed.
D_FINAL_CLASS
@interface DYSize : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithW:(DYDimension *)w H:(DYDimension *)h NS_DESIGNATED_INITIALIZER;

+ (instancetype)Zero;
+ (instancetype)W:(DYDimension *)w H:(DYDimension *)h;
+ (instancetype)Same:(DYDimension *)same;
+ (instancetype)fromCGSize:(CGSize)size;

@property (nonatomic, readonly) DYDimension *width;
@property (nonatomic, readonly) DYDimension *height;

@end

NS_ASSUME_NONNULL_END
