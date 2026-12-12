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

#import "OrigamiRemoteFileURL.h"

NS_ASSUME_NONNULL_BEGIN

static NSString *const kDefaultRemoteFileScheme = @"origami-public";

static NSString *const kDownloadRemoteFilePathPrefix = @"downloadURL/?url=";
static NSString *const kOpenPrototypeDeeplinkHost = @"open-prototype";

NSString *OrigamiRemoteFileDefaultScheme()
{
  return kDefaultRemoteFileScheme;
}

NSString *OrigamiRemoteFileURLStringWithPath(NSString *_Nullable path)
{
  return [NSString stringWithFormat:@"%@://%@", kDefaultRemoteFileScheme, path ?: @""];
}

NSString *OrigamiDownloadRemoteURLStringWithURLString(NSString *_Nullable urlString)
{
  NSString *downloadUrl = [NSString stringWithFormat:@"%@%@", kDownloadRemoteFilePathPrefix, urlString ?: @""];

  return OrigamiRemoteFileURLStringWithPath(downloadUrl);
}

BOOL IsOrigamiRemoteFileScheme(NSString *_Nullable scheme)
{
  if (!scheme) {
    return NO;
  }

  static NSArray *const origamiCompatibleRemoteFileSchemes = @[ @"origami-file", kDefaultRemoteFileScheme ];

  return [origamiCompatibleRemoteFileSchemes containsObject:scheme];
}

BOOL IsOrigamiDownloadRemoteURL(NSURL *url)
{
  return (url && IsOrigamiRemoteFileScheme(url.scheme) && [url.host isEqualToString:@"downloadURL"]);
}

BOOL IsOpenPrototypeDeeplinkURL(NSURL *url)
{
  return IsOrigamiRemoteFileScheme(url.scheme) && [url.host isEqualToString:kOpenPrototypeDeeplinkHost];
}

NS_ASSUME_NONNULL_END
