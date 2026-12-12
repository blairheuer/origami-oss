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

@class DEColorStyleModel;
@class DEColorUsageStyle;

D_FINAL_CLASS
@interface DEColorKitModel : NSObject <NSCopying>

@property (nonatomic, readonly) NSUInteger version;
@property (nonatomic, readonly, copy) NSDictionary<NSString *, DEColorStyleModel *> *colors;
@property (nonatomic, readonly, copy) NSDictionary<NSString *, DEColorUsageStyle *> *colorUsages;
@property (nullable, nonatomic, readonly, copy) NSArray<NSDictionary<NSString *, id> *> *palette;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithVersion:(NSUInteger)version
                         colors:(NSDictionary<NSString *, DEColorStyleModel *> *)colors
                    colorUsages:(NSDictionary<NSString *, DEColorUsageStyle *> *)colorUsages
                        palette:(nullable NSArray<NSDictionary<NSString *, id> *> *)palette NS_DESIGNATED_INITIALIZER
  NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
