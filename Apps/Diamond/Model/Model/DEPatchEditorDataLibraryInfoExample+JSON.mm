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

#import <Model/DEPatchEditorDataLibraryInfoExample+JSON.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSError+DEAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchEditorDataLibraryInfoExample (JSON)

+ (nullable instancetype)valueWithJSONDictionary:(NSDictionary<NSString *, id> *)dictionary error:(NSError **)error
{
  NSDictionary *safe_dictionary = DESafeDictionary(dictionary);
  if (safe_dictionary == nil) {
    DEJSONCodingSetError(error, [DEPatchEditorDataLibraryInfoExample class], @"dictionary", dictionary);
    return nil;
  }
  // NOTE: This was not always serialized and would return a new identifier each time otherwise.
  const DEIdentifier identifier = [DESafeNumber(safe_dictionary[@"id"]) deIdentifierValue] ?: DEIdentifierCreate();
  NSString *const name = [DESafeString(safe_dictionary[@"name"]) copy];
  if (name == nil) {
    DEJSONCodingSetError(error, [DEPatchEditorDataLibraryInfoExample class], @"name", safe_dictionary);
    return nil;
  }
  NSString *const heading = [DESafeString(safe_dictionary[@"desc"]) copy];
  if (heading == nil) {
    DEJSONCodingSetError(error, [DEPatchEditorDataLibraryInfoExample class], @"desc", safe_dictionary);
    return nil;
  }
  NSString *const file = [DESafeString(safe_dictionary[@"file"]) copy];
  if (file == nil) {
    DEJSONCodingSetError(error, [DEPatchEditorDataLibraryInfoExample class], @"file", safe_dictionary);
    return nil;
  }
  NSString *const image = [DESafeString(safe_dictionary[@"img"]) copy];
  NSString *const video = [DESafeString(safe_dictionary[@"video"]) copy];
  if (image == nil && video == nil) {
    DEJSONCodingSetError(error, [DEPatchEditorDataLibraryInfoExample class], @"img", safe_dictionary);
    return nil;
  }
  NSString *const poster = [DESafeString(safe_dictionary[@"poster"]) copy];
  if (video == nil && poster != nil) {
    DEJSONCodingSetError(error, [DEPatchEditorDataLibraryInfoExample class], @"poster", safe_dictionary);
    return nil;
  }
  BOOL const cssCover = DESafeBool(safe_dictionary[@"cssCover"]);

  return [[self alloc] initWithIdentifier:identifier
                                     name:name
                                  heading:heading
                                    image:image
                                     file:file
                                    video:video
                                   poster:poster
                                 cssCover:cssCover];
}

- (NSDictionary *)dictionaryRepresentation
{
  NSMutableDictionary *result = [NSMutableDictionary new];

  if (self.identifier) {
    result[@"id"] = @(self.identifier);
  }

  if (self.name) {
    result[@"name"] = self.name;
  }

  if (self.heading) {
    result[@"desc"] = self.heading;
  }

  if (self.file) {
    result[@"file"] = self.file;
  }

  if (self.image) {
    result[@"img"] = self.image;
  }

  if (self.video) {
    result[@"video"] = self.video;
  }

  if (self.poster) {
    result[@"poster"] = self.poster;
  }

  // Booleans - Only set if true as not being found will be assumed to be true.

  if (self.cssCover) {
    result[@"cssCover"] = @YES;
  }

  return result;
}

@end

NS_ASSUME_NONNULL_END
