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

#import "NSURL+ApplicationSupport.h"

@implementation NSURL (ApplicationSupport)

+ (NSURL *)origamiApplicationSupportDirectory
{
  NSURL *applicationSupportDirectory = [[NSFileManager defaultManager] URLsForDirectory:NSApplicationSupportDirectory
                                                                              inDomains:NSUserDomainMask]
                                         .firstObject;

  return [applicationSupportDirectory URLByAppendingPathComponent:@"Diamond"];
}

+ (NSURL *)origamiApplicationSupportSubdirectory:(NSString *)subdirectory
{
  return [[self origamiApplicationSupportDirectory] URLByAppendingPathComponent:subdirectory];
}

+ (NSURL *)designStoreOrigamiSystemFolderPath
{
  NSURL *applicationSupportDirectory = [[NSFileManager defaultManager] URLsForDirectory:NSApplicationSupportDirectory
                                                                              inDomains:NSUserDomainMask]
                                         .firstObject;

  return [applicationSupportDirectory
    URLByAppendingPathComponent:@"com.facebook.designstore/designstore/origami/systems-raw"];
}

@end
