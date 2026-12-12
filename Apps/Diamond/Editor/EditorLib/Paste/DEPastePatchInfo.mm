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

#import "DEPastePatchInfo.h"

#import <EditorLib/DEPatchPasteboard+Utils.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchPasteboard+Serialization.h>
#import <Model/DEResourceInfo.h>
#import <Model/DEResourceInfo+Utils.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

NSString *const kDEPastePatchInfoPasteboardType = @"com.facebook.diamond.patchModel";
static NSString *const kDEPasteInfoNormalizedKey = @"normalizedCopyInfoV2";
static NSString *const kDEPasteboardJSONFormatIdentifier = @"origami-pasteboard-json";

static BOOL _isPasteboardJSONString(NSString *string)
{
  NSData *data = [string dataUsingEncoding:NSUTF8StringEncoding];
  if (!data) {
    return NO;
  }
  id parsed = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
  NSDictionary *dict = DESafeDictionary(parsed);
  if (!dict) {
    return NO;
  }
  NSString *format = DESafeString(dict[@"format"]);
  return [format isEqualToString:kDEPasteboardJSONFormatIdentifier];
}

@interface DEPastePatchInfo ()
@property (nullable, nonatomic, readwrite, copy) DEPatchPasteboard *patchPasteboard;
@end

@implementation DEPastePatchInfo

+ (BOOL)pasteboardContainsUsableData:(NSPasteboard *)pasteboard
{
  if ([pasteboard availableTypeFromArray:@[ kDEPastePatchInfoPasteboardType ]] != nil) {
    return YES;
  }
  NSString *string = [pasteboard stringForType:NSPasteboardTypeString];
  return string && _isPasteboardJSONString(string);
}

+ (instancetype)pasteInfoWithPatchPasteboard:(nullable DEPatchPasteboard *)patchPasteboard
{
  DEPastePatchInfo *pasteInfo = [[self alloc] init];
  if (!pasteInfo) {
    return nil;
  }

  pasteInfo.patchPasteboard = patchPasteboard;

  return pasteInfo;
}

+ (instancetype)pasteInfoFromPasteboard:(NSPasteboard *)pasteboard resourceDestination:(NSURL *)resourceDestination
{
  // Try the standard binary pasteboard format first.
  NSDictionary *pasteInfoDictionary = [pasteboard propertyListForType:kDEPastePatchInfoPasteboardType];
  if (pasteInfoDictionary) {
    NSArray<DEResourceInfo *> *resourcesReferences = [DEResourceInfo readResourceInfosFromPasteboard:pasteboard];

    DEPatchPasteboard *copyInfo =
      [DEPatchPasteboard patchPasteboardWithData:pasteInfoDictionary[kDEPasteInfoNormalizedKey]
                             resourceDestination:resourceDestination];

    if (copyInfo) {
      copyInfo = [copyInfo patchPasteboardByAddingResources:resourcesReferences
                                        resourceDestination:resourceDestination];
    }

    return [self pasteInfoWithPatchPasteboard:copyInfo];
  }

  // Fall back to JSON pasteboard format.
  NSString *string = [pasteboard stringForType:NSPasteboardTypeString];
  if (string && _isPasteboardJSONString(string)) {
    DEPatchPasteboard *copyInfo = [DEPatchPasteboard patchPasteboardWithJSONString:string
                                                               resourceDestination:resourceDestination];
    return [self pasteInfoWithPatchPasteboard:copyInfo];
  }

  return nil;
}

- (BOOL)writeToPasteboard:(NSPasteboard *)pasteboard
{
  [pasteboard clearContents];

  NSMutableDictionary *pasteInfoDictionary = [NSMutableDictionary dictionary];
  NSData *copyInfoData = nil;
  NSMutableSet<DEResourceInfo *> *resourceSet = [NSMutableSet set];

  if (_patchPasteboard) {
    copyInfoData = [_patchPasteboard serializedData];

    if (_patchPasteboard.resources) {
      [resourceSet addObjectsFromArray:_patchPasteboard.resources];
    }
  }

  if (copyInfoData) {
    pasteInfoDictionary[kDEPasteInfoNormalizedKey] = copyInfoData;
  } else {
    return NO;
  }

  [DEResourceInfo writeResourceInfos:resourceSet.allObjects toPasteboard:pasteboard];

  return [pasteboard setPropertyList:pasteInfoDictionary forType:kDEPastePatchInfoPasteboardType];
}

#pragma mark - Misc

#pragma mark -

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

- (NSUInteger)hash
{
  return _patchPasteboard.hash;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }

  return [object isKindOfClass:self.class] && [self isEqualToPastePatchInfo:object];
}

- (BOOL)isEqualToPastePatchInfo:(DEPastePatchInfo *)other
{
  if (self == other) {
    return YES;
  }

  return other && (_patchPasteboard == other->_patchPasteboard || [_patchPasteboard isEqual:other->_patchPasteboard]);
}

@end

NS_ASSUME_NONNULL_END
