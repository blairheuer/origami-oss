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
@interface DESelectedDevice : NSObject <NSCopying>

@property (nonatomic, readonly, copy) NSString *key;
@property (nonatomic, readonly) CGSize screenSize;
@property (nonatomic, readonly) CGFloat screenScale;
@property (nullable, nonatomic, readonly, copy) NSString *platform;
@property (nullable, nonatomic, readonly, copy) NSString *deviceType;
@property (nullable, nonatomic, readonly, copy) NSString *deviceIdentifier;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithKey:(NSString *)key
                 screenSize:(CGSize)screenSize
                screenScale:(CGFloat)screenScale
                   platform:(nullable NSString *)platform
                 deviceType:(nullable NSString *)deviceType
           deviceIdentifier:(nullable NSString *)deviceIdentifier NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
