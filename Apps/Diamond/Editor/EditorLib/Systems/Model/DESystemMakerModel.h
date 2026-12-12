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

@class DESystemInfoModel;
@class DESystemMakerComponentModel;

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DESystemMakerModel : NSObject <NSCopying>

+ (instancetype)newWithSystemInfo:(DESystemInfoModel *)infoModel
                makerDocumentURLs:(nullable NSArray<NSURL *> *)makerDocumentURLs
                       components:(NSArray<DESystemMakerComponentModel *> *)components
                  typeKitFilename:(nullable NSString *)typeKitFilename
                          typeKit:(nullable NSDictionary<NSString *, id> *)typeKit
                 colorKitFilename:(nullable NSString *)colorKitFilename
                         colorKit:(nullable NSDictionary<NSString *, id> *)colorKit;

@property (nonatomic, readonly, copy) DESystemInfoModel *info;

@property (nullable, nonatomic, readonly, copy) NSArray<NSURL *> *makerDocumentURLs;

@property (nonatomic, readonly, copy) NSArray<DESystemMakerComponentModel *> *components;

@property (nonatomic, readonly) NSUInteger exportedComponentCount;

@property (nullable, nonatomic, readonly, copy) NSDictionary<NSString *, id> *typeKit;

@property (nullable, nonatomic, readonly, copy) NSDictionary<NSString *, id> *colorKit;

@property (nullable, nonatomic, readonly, copy) NSString *colorKitFilename;

@property (nullable, nonatomic, readonly, copy) NSString *typeKitFilename;

// Mutations
- (instancetype)modelWithInfo:(DESystemInfoModel *)info;

- (instancetype)modelWithMakerDocumentURLs:(nullable NSArray<NSURL *> *)makerDocumentURLs;

- (instancetype)modelWithComponents:(NSArray<DESystemMakerComponentModel *> *)components;

- (instancetype)modelWithColorKit:(nullable NSDictionary<NSString *, id> *)colorKit
                         filename:(nullable NSString *)filename;

- (instancetype)modelWithTypeKit:(nullable NSDictionary<NSString *, id> *)typeKit
                        filename:(nullable NSString *)filename;

@end

NS_ASSUME_NONNULL_END
