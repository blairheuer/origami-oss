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

@class DEResourceInfo;
@class NSImage;

/// Loads and caches asset previews: images, and the preview frames of videos and Lottie animations.
D_FINAL_CLASS
@interface DEAssetManagerImageFetcher : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithMaxImageResolution:(CGFloat)size NS_DESIGNATED_INITIALIZER;

/// Calls back on the main thread with the asset's preview, right away when it's cached or the asset has none. Asking
/// again while a preview loads waits for the same load.
- (void)fetchImageFromResource:(DEResourceInfo *)resource
   completionBlockOnMainThread:(void (^)(NSImage *_Nullable))completionBlock;

/// Stops a preview load that hasn't started yet; its callers get nil.
- (void)cancelFetchFromResource:(DEResourceInfo *)resource;

@end

NS_ASSUME_NONNULL_END
