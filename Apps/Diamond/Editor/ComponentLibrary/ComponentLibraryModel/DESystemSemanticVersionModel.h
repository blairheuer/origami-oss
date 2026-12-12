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

/**
 * Represents a semantic version for any system (e.g. Component Library, document ifo, etc.). For more info, visit https://semver.org/
 */
D_FINAL_CLASS
NS_SWIFT_SENDABLE
@interface DESystemSemanticVersionModel : NSObject <NSCopying>

@property (nonatomic, readonly) NSUInteger major;
@property (nonatomic, readonly) NSUInteger minor;
@property (nonatomic, readonly) NSUInteger revision;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithMajor:(NSUInteger)major
                        minor:(NSUInteger)minor
                     revision:(NSUInteger)revision NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end
