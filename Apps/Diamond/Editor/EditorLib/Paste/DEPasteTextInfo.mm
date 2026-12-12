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

#import "DEPasteTextInfo.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DEPasteTextInfo

+ (BOOL)pasteboardContainsUsableData:(NSPasteboard *)pasteboard
{
  NSString *string = [pasteboard stringForType:NSPasteboardTypeString];
  return string.length > 0;
}

+ (nullable instancetype)pasteInfoFromPasteboard:(NSPasteboard *)pasteboard
{
  NSString *string = [pasteboard stringForType:NSPasteboardTypeString];
  if (string.length == 0) {
    return nil;
  }

  DEPasteTextInfo *info = [DEPasteTextInfo new];
  info->_text = [string copy];
  return info;
}

#pragma mark - Misc

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

- (NSUInteger)hash
{
  return _text.hash;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  return [object isKindOfClass:self.class] && [self isEqualToPasteTextInfo:object];
}

- (BOOL)isEqualToPasteTextInfo:(nullable DEPasteTextInfo *)other
{
  if (self == other) {
    return YES;
  }
  return other && (_text == other->_text || [_text isEqualToString:other->_text]);
}

@end

NS_ASSUME_NONNULL_END
