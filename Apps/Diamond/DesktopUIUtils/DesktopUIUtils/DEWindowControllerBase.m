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

#import "DEWindowControllerBase.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DEWindowControllerBase

// see http://www.openradar.me/19289232
// We can just return non-nil here and override -loadWindow.
// This is safer than trying to mess with our own locking but may change in future versions of macOS
// nullable to match NSWindowController's superclass declaration.
- (nullable NSString *)windowNibName
{
  return @"SomeFakeNibNameToAllowUsToUseLoadWindow";
}

@end

NS_ASSUME_NONNULL_END
