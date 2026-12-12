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

#import <AppKit/AppKit.h>

@class DEResourceInfo;

NS_ASSUME_NONNULL_BEGIN

/// Handler for asset transfer operations via pasteboard.
/// Centralizes logic for drag source (export) and drop target (import) operations.
@interface DEAssetTransferHandler : NSObject

+ (instancetype)new NS_UNAVAILABLE;
- (instancetype)init NS_UNAVAILABLE;

#pragma mark - Writing (Drag Source / Export)

+ (void)writeResources:(NSArray<DEResourceInfo *> *)resources toPasteboard:(NSPasteboard *)pasteboard;
+ (NSArray<NSURL *> *)fileURLsForResources:(NSArray<DEResourceInfo *> *)resources;

#pragma mark - Reading (Import / Drop Target)

+ (NSArray<NSURL *> *)readFileURLsFromPasteboard:(NSPasteboard *)pasteboard;
+ (nullable NSArray<DEResourceInfo *> *)readResourceInfosFromPasteboard:(NSPasteboard *)pasteboard;
+ (BOOL)pasteboardContainsImportableAssets:(NSPasteboard *)pasteboard;

#pragma mark - Validation

+ (BOOL)canImportURL:(NSURL *)url;
+ (NSSet<UTType *> *)importableUTTypes;

@end

NS_ASSUME_NONNULL_END
