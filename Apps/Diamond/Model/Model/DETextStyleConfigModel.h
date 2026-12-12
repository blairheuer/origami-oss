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

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
NS_SWIFT_SENDABLE
@interface DETextStyleConfigModel : NSObject <NSCopying>

@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, copy) NSString *platform;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *fontName;
@property (nonatomic, readonly, copy) NSString *weight;
@property (nonatomic, readonly) CGFloat fontSize;
@property (nonatomic, readonly) CGFloat lineSpacing;
@property (nonatomic, readonly) CGFloat characterSpacing;
@property (nonatomic, readonly, copy) NSArray<NSString *> *overrideSupportedColors;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithIdentifier:(NSString *)identifier
                          platform:(NSString *)platform
                             title:(NSString *)title
                          fontName:(NSString *)fontName
                            weight:(NSString *)weight
                          fontSize:(CGFloat)fontSize
                       lineSpacing:(CGFloat)lineSpacing
                  characterSpacing:(CGFloat)characterSpacing
           overrideSupportedColors:(NSArray<NSString *> *)overrideSupportedColors NS_DESIGNATED_INITIALIZER
  NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
