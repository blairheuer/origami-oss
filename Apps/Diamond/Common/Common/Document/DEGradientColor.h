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

#import <CoreGraphics/CGBase.h>
#import <Foundation/Foundation.h>

#import <Utils/DDefines.h>

@class DEGradientStop;

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEGradientColor : NSObject <NSCopying>

@property (nonatomic, readonly, copy) NSString *type;
@property (nonatomic, readonly, copy) NSArray<DEGradientStop *> *stops;
@property (nonatomic, readonly) CGFloat startPositionX;
@property (nonatomic, readonly) CGFloat startPositionY;
@property (nonatomic, readonly) CGFloat endPositionX;
@property (nonatomic, readonly) CGFloat endPositionY;
@property (nonatomic, readonly) CGFloat ratio;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithType:(NSString *)type
                       stops:(NSArray<DEGradientStop *> *)stops
              startPositionX:(CGFloat)startPositionX
              startPositionY:(CGFloat)startPositionY
                endPositionX:(CGFloat)endPositionX
                endPositionY:(CGFloat)endPositionY
                       ratio:(CGFloat)ratio NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
