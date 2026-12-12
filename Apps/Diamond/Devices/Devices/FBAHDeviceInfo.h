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
@interface FBAHDeviceInfo : NSObject <NSCopying>

@property (nullable, nonatomic, readonly, copy) NSString *name;
@property (nullable, nonatomic, readonly, copy) NSArray<NSNumber *> *screenSize;
@property (nullable, nonatomic, readonly, copy) NSNumber *screenScale;
@property (nullable, nonatomic, readonly, copy) NSString *systemVersion;
@property (nullable, nonatomic, readonly, copy) NSString *model;
@property (nullable, nonatomic, readonly, copy) NSString *modelName;
@property (nullable, nonatomic, readonly, copy) NSNumber *apiVersion;
@property (nonatomic, readonly, copy) NSNumber *type;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithName:(nullable NSString *)name
                  screenSize:(nullable NSArray<NSNumber *> *)screenSize
                 screenScale:(nullable NSNumber *)screenScale
               systemVersion:(nullable NSString *)systemVersion
                       model:(nullable NSString *)model
                   modelName:(nullable NSString *)modelName
                  apiVersion:(nullable NSNumber *)apiVersion
                        type:(NSNumber *)type NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
