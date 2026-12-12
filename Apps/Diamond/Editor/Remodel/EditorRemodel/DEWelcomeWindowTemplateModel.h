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

#import <AVFoundation/AVFoundation.h>

#import <Cocoa/Cocoa.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEWelcomeWindowTemplateModel : NSObject <NSCopying>

@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *details;
@property (nullable, nonatomic, readonly, copy) NSImage *image;
@property (nullable, nonatomic, readonly, copy) NSOrderedSet<NSString *> *tags;
@property (nullable, nonatomic, readonly, copy) AVAsset *video;
@property (nonatomic, readonly, copy) NSString *content;
@property (nullable, nonatomic, readonly, copy) NSString *subdir;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithTitle:(NSString *)title
                      details:(NSString *)details
                        image:(nullable NSImage *)image
                         tags:(nullable NSOrderedSet<NSString *> *)tags
                        video:(nullable AVAsset *)video
                      content:(NSString *)content
                       subdir:(nullable NSString *)subdir NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
