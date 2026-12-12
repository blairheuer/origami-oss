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

#import <optional>

#import <Foundation/Foundation.h>

#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/// A wrapper to read and write extended attributes on a file.
D_FINAL_CLASS
@interface DFileExtendedAttributes : NSObject

/**
 @param fileURL The file to read/write extended attributes on. If nil, then reads will
 all return default values and writes will all be no-ops.
 @param domain The domain to add to the key when storing in extended attributes to avoid
 key collisions. Will also be prefixed with the bundle identifier to avoid collisions
 with other applications.
 */
+ (nullable instancetype)newWithFileURL:(nullable NSURL *)fileURL domain:(NSString *)domain;

- (BOOL)readBoolFromKey:(NSString *)key defaultValue:(BOOL)defaultValue;
- (BOOL)writeBoolToKey:(NSString *)key value:(BOOL)value;

- (NSInteger)readNSIntegerFromKey:(NSString *)key defaultValue:(NSInteger)defaultValue;
- (BOOL)writeNSIntegerToKey:(NSString *)key value:(NSInteger)value;

- (std::optional<CGFloat>)readOptionalCGFloatFromKey:(NSString *)key;
- (BOOL)writeCGFloatToKey:(NSString *)key value:(CGFloat)value;
- (BOOL)writeOptionalCGFloatToKey:(NSString *)key value:(std::optional<CGFloat>)value;

- (nullable NSString *)readNSStringFromKey:(NSString *)key defaultValue:(nullable NSString *)defaultValue;
- (BOOL)writeNSStringToKey:(NSString *)key value:(nullable NSString *)value;

- (nullable NSArray<id> *)readNSArrayFromKey:(NSString *)key defaultValue:(nullable NSArray<id> *)defaultValue;
- (BOOL)writeNSArrayToKey:(NSString *)key value:(nullable NSArray<id> *)value;

@end

NS_ASSUME_NONNULL_END
