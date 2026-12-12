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

#import "DEWelcomeWindowItem+JSON.h"

#import <AppKit/AppKit.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSError+DEAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEWelcomeWindowItem (JSON)

+ (nullable instancetype)valueWithJSONDictionary:(NSDictionary<NSString *, id> *)dictionary
                                          subdir:(nullable NSString *)subdir
                                           error:(NSError *_Nullable *_Nullable)error
{
  NSDictionary<NSString *, id> *safe_dictionary = DESafeDictionary(dictionary);
  if (safe_dictionary == nil) {
    DEJSONCodingSetError(error, [DEWelcomeWindowItem class], @"dictionary", dictionary);
    return nil;
  }
  NSString *const title = [DESafeString(safe_dictionary[@"title"]) copy];
  if (title == nil) {
    DEJSONCodingSetError(error, [DEWelcomeWindowItem class], @"title", safe_dictionary);
    return nil;
  }
  NSString *const details = [DESafeString(safe_dictionary[@"details"]) copy];
  if (details == nil) {
    DEJSONCodingSetError(error, [DEWelcomeWindowItem class], @"details", safe_dictionary);
    return nil;
  }

  NSURL *_Nullable (^getVideoURL)(NSString *mediaName) = ^NSURL *_Nullable(NSString *mediaName)
  {
    NSURL *videoURL = [[NSBundle mainBundle] URLForResource:mediaName withExtension:@"mov" subdirectory:subdir];
    if (videoURL) {
      return videoURL;
    }
    return [[NSBundle mainBundle] URLForResource:mediaName withExtension:@"mp4" subdirectory:subdir];
  };

  NSString *const mediaName = [DESafeString(safe_dictionary[@"preview"]) copy];
  NSImage *image = nil;
  AVAsset *video = nil;
  if (mediaName.length && subdir) {
    if (NSURL *videoURL = getVideoURL(mediaName)) {
      video = [AVAsset assetWithURL:videoURL];

      // Load the preview too.
      NSURL *url = [[NSBundle mainBundle] URLForResource:[@"." stringByAppendingString:mediaName]
                                           withExtension:@"png"
                                            subdirectory:subdir];
      image = [[NSImage alloc] initByReferencingURL:url];
    } else if (NSURL *imgURL = [[NSBundle mainBundle] URLForResource:mediaName
                                                       withExtension:@"png"
                                                        subdirectory:subdir]) {
      image = [[NSImage alloc] initByReferencingURL:imgURL];
    }
  }

  NSString *const content = [DESafeString(safe_dictionary[@"content"]) copy];
  if (content == nil) {
    DEJSONCodingSetError(error, [DEWelcomeWindowItem class], @"content", safe_dictionary);
    return nil;
  }
  NSArray<NSString *> *arrayTags = [DESafeArray(safe_dictionary[@"tags"]) copy];
  NSOrderedSet<NSString *> *tags = nil;
  if (arrayTags) {
    tags = [NSOrderedSet orderedSetWithArray:arrayTags];
  }
  DEWelcomeWindowTemplateModel *model = [[DEWelcomeWindowTemplateModel alloc] initWithTitle:title
                                                                                    details:details
                                                                                      image:image
                                                                                       tags:tags
                                                                                      video:video
                                                                                    content:content
                                                                                     subdir:subdir];
  return [DEWelcomeWindowItem templateWithModel:model];
}

@end

NS_ASSUME_NONNULL_END
