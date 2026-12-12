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

#import "NSURL+ExternalRoutes.h"

static NSString *const kDEOrigamiDesignURL = @"https://origami.design/";

NS_ASSUME_NONNULL_BEGIN

@implementation NSURL (ExternalRoutes)

+ (NSURL *)supportGroupURL
{
  return [NSURL URLWithString:@"https://www.facebook.com/groups/origami.community/"];
}

+ (NSURL *)samplesURL
{
  return [NSURL URLWithString:@"http://origami.design/examples/"];
}

+ (nullable NSURL *)componentCreationHelpButtonURL
{
  return [NSURL websiteURL:@"documentation/workflow/Components.html#creating-patch-components"];
}

+ (nullable NSURL *)websiteURL:(NSString *)path
{
  return [NSURL URLWithString:[kDEOrigamiDesignURL stringByAppendingPathComponent:path]];
}

+ (nullable NSURL *)websiteDocumentationURL
{
  return [NSURL websiteURL:@"documentation"];
}

+ (nullable NSURL *)websitePatchDocumentationURL:(NSString *)patchPrototype
{
  return [NSURL URLWithString:[NSString stringWithFormat:@"documentation/patches/%@.html", patchPrototype]];
}

- (BOOL)URLHostIsAllowlisted
{
  static NSArray *allowedHosts = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    allowedHosts = @[
      @"www.dropbox.com",
      @"www.facebook.com",
      @"origami.design",
    ];
  });
  return [allowedHosts containsObject:self.host];
}

@end

NS_ASSUME_NONNULL_END
