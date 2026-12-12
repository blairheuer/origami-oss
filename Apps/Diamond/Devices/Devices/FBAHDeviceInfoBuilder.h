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

@class FBAHDeviceInfo;

NS_ASSUME_NONNULL_BEGIN

@interface FBAHDeviceInfoBuilder : NSObject

D_INIT_AND_NEW_UNAVAILABLE

+ (instancetype)deviceInfoFromExistingDeviceInfo:(FBAHDeviceInfo *)existingDeviceInfo;
- (instancetype)initWithType:(NSNumber *)type;

- (FBAHDeviceInfo *)build;
- (instancetype)withName:(nullable NSString *)name;
- (instancetype)withScreenSize:(nullable NSArray<NSNumber *> *)screenSize;
- (instancetype)withScreenScale:(nullable NSNumber *)screenScale;
- (instancetype)withSystemVersion:(nullable NSString *)systemVersion;
- (instancetype)withModel:(nullable NSString *)model;
- (instancetype)withModelName:(nullable NSString *)modelName;
- (instancetype)withApiVersion:(nullable NSNumber *)apiVersion;
- (instancetype)withType:(NSNumber *)type;

@end

NS_ASSUME_NONNULL_END
