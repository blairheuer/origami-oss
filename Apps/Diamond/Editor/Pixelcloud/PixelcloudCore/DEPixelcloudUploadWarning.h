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

/// Why an upload to Pixelcloud would fail right now, and a link that helps the user fix it.
D_FINAL_CLASS
@interface DEPixelcloudUploadWarning : NSObject

@property (nonatomic, readonly, copy) NSString *message;
@property (nonatomic, readonly, copy) NSString *linkTitle;
@property (nonatomic, readonly, copy) NSURL *linkURL;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithMessage:(NSString *)message
                      linkTitle:(NSString *)linkTitle
                        linkURL:(NSURL *)linkURL NS_DESIGNATED_INITIALIZER;

@end

NS_ASSUME_NONNULL_END
