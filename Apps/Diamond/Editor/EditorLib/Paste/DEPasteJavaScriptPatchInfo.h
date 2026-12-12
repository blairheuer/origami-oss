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

/// Info wrapper around plain-text content (`NSPasteboardTypeString`) that looks
/// like the JavaScript source of an Origami JS ("Patch Builder") patch. When a
/// designer pastes such code into the Patch Editor we build the JS patch
/// directly instead of a text Splitter.
///
/// Detection here is intentionally a cheap, necessary-condition heuristic
/// (`stringLooksLikeOrigamiJSPatch:`) — Origami JS patches have no magic header
/// or marker. The authoritative check is loading the script through the JS
/// runtime, which the paste handler does at insertion time (falling back to a
/// text Splitter if the script fails to load).
@interface DEPasteJavaScriptPatchInfo : NSObject

+ (nullable instancetype)pasteInfoFromPasteboard:(NSPasteboard *)pasteboard;

+ (BOOL)pasteboardContainsUsableData:(NSPasteboard *)pasteboard;

/// Returns YES if `text` structurally resembles Origami JS patch source. This
/// is a fast textual heuristic, not a guarantee that the script is valid.
+ (BOOL)stringLooksLikeOrigamiJSPatch:(nullable NSString *)text;

/// The candidate JS patch source read from the pasteboard. Always non-empty
/// when the info is non-nil.
@property (nonatomic, readonly, copy) NSString *script;

#pragma mark - Misc

- (BOOL)isEqualToPasteJavaScriptPatchInfo:(nullable DEPasteJavaScriptPatchInfo *)other;

@end

NS_ASSUME_NONNULL_END
