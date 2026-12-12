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

#import "DEPasteJavaScriptPatchInfo.h"

NS_ASSUME_NONNULL_BEGIN

// Guard rails so the heuristic never runs on degenerate or pathologically large
// pastes. The marker combination below already implies a non-trivial length; the
// upper bound just bounds the substring scans on huge clipboards.
static const NSUInteger kDEPasteJSPatchMinLength = 16;
static const NSUInteger kDEPasteJSPatchMaxLength = 1024 * 1024;

@implementation DEPasteJavaScriptPatchInfo

+ (BOOL)stringLooksLikeOrigamiJSPatch:(nullable NSString *)text
{
  if (text.length < kDEPasteJSPatchMinLength || text.length > kDEPasteJSPatchMaxLength) {
    return NO;
  }

  // The `Patch` object is the anchor of every Origami JS patch.
  if (![text containsString:@"new Patch("]) {
    return NO;
  }

  // Require at least one port/behavior declaration so a random snippet that
  // merely mentions `new Patch(` doesn't get hijacked away from the Splitter.
  const BOOL declaresPortsOrBehavior =
    [text containsString:@"PatchInput"] || [text containsString:@"PatchOutput"] || [text containsString:@".evaluate"];
  if (!declaresPortsOrBehavior) {
    return NO;
  }

  // Require the script to hand the patch back to the runtime.
  return [text containsString:@"return patch"] || [text containsString:@"export default"];
}

+ (BOOL)pasteboardContainsUsableData:(NSPasteboard *)pasteboard
{
  return [self stringLooksLikeOrigamiJSPatch:[pasteboard stringForType:NSPasteboardTypeString]];
}

+ (nullable instancetype)pasteInfoFromPasteboard:(NSPasteboard *)pasteboard
{
  NSString *string = [pasteboard stringForType:NSPasteboardTypeString];
  if (![self stringLooksLikeOrigamiJSPatch:string]) {
    return nil;
  }

  DEPasteJavaScriptPatchInfo *info = [DEPasteJavaScriptPatchInfo new];
  info->_script = [string copy];
  return info;
}

#pragma mark - Misc

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

- (NSUInteger)hash
{
  return _script.hash;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  return [object isKindOfClass:self.class] && [self isEqualToPasteJavaScriptPatchInfo:object];
}

- (BOOL)isEqualToPasteJavaScriptPatchInfo:(nullable DEPasteJavaScriptPatchInfo *)other
{
  if (self == other) {
    return YES;
  }
  return other && (_script == other->_script || [_script isEqualToString:other->_script]);
}

@end

NS_ASSUME_NONNULL_END
