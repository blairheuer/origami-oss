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

#import "NSURL+TempDirectory.h"

@implementation NSURL (TempDirectory)

+ (NSURL *)randomTempDirWithError:(NSError **)error
{
  NSString *directoryName = [[NSProcessInfo processInfo] globallyUniqueString];
  NSURL *tempDirectoryURL = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:directoryName]
                                       isDirectory:YES];
  if (![[NSFileManager defaultManager] createDirectoryAtURL:tempDirectoryURL
                                withIntermediateDirectories:YES
                                                 attributes:nil
                                                      error:error]) {
    tempDirectoryURL = nil;
  }
  return tempDirectoryURL;
}

@end
