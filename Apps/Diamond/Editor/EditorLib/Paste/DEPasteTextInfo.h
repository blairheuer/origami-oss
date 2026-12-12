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

#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

/// Info wrapper around plain-text content (`NSPasteboardTypeString`) on the
/// pasteboard. Used to insert a text Splitter patch when a designer pastes
/// arbitrary text into the Patch Editor.
@interface DEPasteTextInfo : NSObject

+ (nullable instancetype)pasteInfoFromPasteboard:(NSPasteboard *)pasteboard;

+ (BOOL)pasteboardContainsUsableData:(NSPasteboard *)pasteboard;

/// The plain-text string read from the pasteboard. Always non-empty when
/// the info is non-nil.
@property (nonatomic, readonly, copy) NSString *text;

#pragma mark - Misc

- (BOOL)isEqualToPasteTextInfo:(nullable DEPasteTextInfo *)other;

@end

NS_ASSUME_NONNULL_END
