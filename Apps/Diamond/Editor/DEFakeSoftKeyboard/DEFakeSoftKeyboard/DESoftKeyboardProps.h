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

#import <DEFakeSoftKeyboard/DESoftKeyboardDeviceType.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
NS_SWIFT_SENDABLE
@interface DESoftKeyboardProps : NSObject <NSCopying>

@property (nonatomic, readonly, copy) NSString *key;
@property (nonatomic, readonly, copy) NSString *type;
@property (nonatomic, readonly, copy) NSString *subtype;
@property (nonatomic, readonly, copy) NSString *orientation;
@property (nonatomic, readonly, copy) NSString *theme;
@property (nonatomic, readonly) CGFloat spellcheckBoxHeight;
@property (nonatomic, readonly) DESoftKeyboardDeviceType deviceType;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithKey:(NSString *)key
                       type:(NSString *)type
                    subtype:(NSString *)subtype
                orientation:(NSString *)orientation
                      theme:(NSString *)theme
        spellcheckBoxHeight:(CGFloat)spellcheckBoxHeight
                 deviceType:(DESoftKeyboardDeviceType)deviceType NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
