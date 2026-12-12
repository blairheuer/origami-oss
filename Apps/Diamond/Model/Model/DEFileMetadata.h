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

D_FINAL_CLASS
NS_SWIFT_SENDABLE
@interface DEFileMetadata : NSObject <NSCopying>

@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly) NSUInteger fileVersion;
@property (nonatomic, readonly) NSUInteger compatibilityVersion;
@property (nullable, nonatomic, readonly, copy) NSString *createdWithAppVersion;
@property (nullable, nonatomic, readonly, copy) NSString *lastUpdatedWithAppVersion;
@property (nonatomic, readonly) NSTimeInterval createdTime;
@property (nullable, nonatomic, readonly, copy) NSString *previousIdentifier;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithIdentifier:(NSString *)identifier
                       fileVersion:(NSUInteger)fileVersion
              compatibilityVersion:(NSUInteger)compatibilityVersion
             createdWithAppVersion:(nullable NSString *)createdWithAppVersion
         lastUpdatedWithAppVersion:(nullable NSString *)lastUpdatedWithAppVersion
                       createdTime:(NSTimeInterval)createdTime
                previousIdentifier:(nullable NSString *)previousIdentifier NS_DESIGNATED_INITIALIZER
  NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
