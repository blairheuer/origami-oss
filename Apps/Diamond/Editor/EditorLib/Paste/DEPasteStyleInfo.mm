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

#import "DEPasteStyleInfo.h"

#import "DEValue+NSPasteboardWriting.h"

static NSString *const kDEPasteStyleInfoPasteboardType = @"com.facebook.diamond.layerStyle";

@implementation DEPasteStyleInfo {
  DELayerStyleModel *_layerStyle;
}

+ (BOOL)pasteboardContainsUsableData:(NSPasteboard *)pasteboard
{
  return [pasteboard availableTypeFromArray:@[ kDEPasteStyleInfoPasteboardType ]] != nil;
}

+ (instancetype)pasteInfoWithStyle:(DELayerStyleModel *)layerStyle
{
  DEPasteStyleInfo *pasteInfo = [[self alloc] init];
  if (!pasteInfo) {
    return nil;
  }

  pasteInfo->_layerStyle = layerStyle;

  return pasteInfo;
}

+ (instancetype)pasteInfoFromPasteboard:(NSPasteboard *)pasteboard
{
  // Get the paste info dictionary from the pasteboard.
  NSDictionary *pasteInfoDictionary = [pasteboard propertyListForType:kDEPasteStyleInfoPasteboardType];
  if (!pasteInfoDictionary) {
    return nil;
  }

  DELayerStyleModel *style = [DELayerStyleModel styleFromSerializedDictionary:pasteInfoDictionary];

  if (!style) {
    return nil;
  }

  return [self pasteInfoWithStyle:style];
}

- (DELayerStyleModel *)styleInfo
{
  return _layerStyle;
}

- (BOOL)writeToPasteboard:(NSPasteboard *)pasteboard
{
  [pasteboard clearContents];

  NSDictionary *serializedPortValues = [_layerStyle serializedStyleValues];

  if (serializedPortValues.count == 0) {
    return NO;
  }

  return [pasteboard setPropertyList:[serializedPortValues mutableCopy] forType:kDEPasteStyleInfoPasteboardType];
}

#pragma mark - Misc

#pragma mark -

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

- (NSUInteger)hash
{
  return _layerStyle.hash;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }

  return [object isKindOfClass:self.class] && [self isEqualToPasteStyleInfo:object];
}

- (BOOL)isEqualToPasteStyleInfo:(DEPasteStyleInfo *)other
{
  if (self == other) {
    return YES;
  }

  return other && (_layerStyle == other->_layerStyle || [_layerStyle isEqualToLayerStyleInfo:other->_layerStyle]);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"<%@ %p \nstyle:%@\n>", self.class, self, _layerStyle];
}

@end
