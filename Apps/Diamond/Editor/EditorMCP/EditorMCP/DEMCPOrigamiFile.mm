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

#import "DEMCPOrigamiFile.h"

#import <Common/DDocument.h>

NS_ASSUME_NONNULL_BEGIN

NSURL *_Nullable DEMCPOrigamiFileURL(NSString *_Nullable maybePath)
{
  if (!maybePath) {
    return nil;
  }
  NSString *const path = maybePath;
  BOOL isDirectory = NO;
  if (!path.isAbsolutePath || ![path.pathExtension.lowercaseString isEqualToString:DDocumentOrigamiExtension] ||
      ![NSFileManager.defaultManager fileExistsAtPath:path isDirectory:&isDirectory] || isDirectory ||
      ![NSFileManager.defaultManager isReadableFileAtPath:path]) {
    return nil;
  }
  return [NSURL fileURLWithPath:path isDirectory:NO];
}

NSString *DEMCPOrigamiFileError(NSString *_Nullable path)
{
  return [NSString stringWithFormat:@"%@ isn't a readable .origami file.", path ?: @"(none)"];
}

NS_ASSUME_NONNULL_END
