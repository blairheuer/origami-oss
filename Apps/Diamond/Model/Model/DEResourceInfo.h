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

#import <CoreGraphics/CGGeometry.h>
#import <Foundation/Foundation.h>

#import <Model/DEIdentifier.h>
#import <Model/DEResourceType.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
NS_SWIFT_SENDABLE
@interface DEResourceInfo : NSObject <NSCopying>

@property (nonatomic, readonly) DEIdentifier opaque;
@property (nonatomic, readonly) DEResourceType type;
@property (nonatomic, readonly) DEIdentifier containerType;
@property (nonatomic, readonly) CGSize size;
@property (nonatomic, readonly) CGFloat scale;
@property (nonatomic, readonly) CGFloat duration;
@property (nullable, nonatomic, readonly, copy) NSString *name;
@property (nullable, nonatomic, readonly, copy) NSString *key;
@property (nullable, nonatomic, readonly, copy) NSString *documentType;
@property (nonatomic, readonly, copy) NSDictionary<NSNumber *, NSURL *> *urlsForType;
@property (nullable, nonatomic, readonly, copy) NSNumber *fileSize;
/** Holds the file Uniform Type Identifier Type. */
@property (nullable, nonatomic, readonly, copy) NSString *fileUTType;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithOpaque:(DEIdentifier)opaque
                          type:(DEResourceType)type
                 containerType:(DEIdentifier)containerType
                          size:(CGSize)size
                         scale:(CGFloat)scale
                      duration:(CGFloat)duration
                          name:(nullable NSString *)name
                           key:(nullable NSString *)key
                  documentType:(nullable NSString *)documentType
                   urlsForType:(NSDictionary<NSNumber *, NSURL *> *)urlsForType
                      fileSize:(nullable NSNumber *)fileSize
                    fileUTType:(nullable NSString *)fileUTType NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
