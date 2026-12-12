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

#import "DEComponentLibraryDiskWriterResult.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEComponentLibraryDiskWriterResult

- (instancetype)initWithParentDirectoryURL:(NSURL *)parentDirectoryURL
                      origamiSystemFileURL:(NSURL *)origamiSystemFileURL
{
  DEReportMustFixIfNil(parentDirectoryURL, @"Expected `parentDirectoryURL` to be non-nil");
  DEReportMustFixIfNil(origamiSystemFileURL, @"Expected `origamiSystemFileURL` to be non-nil");
  self = [super init];
  if (self) {
    _parentDirectoryURL = [parentDirectoryURL copy];
    _origamiSystemFileURL = [origamiSystemFileURL copy];
  }
  return self;
}

- (id)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DEComponentLibraryDiskWriterResult class]]) {
    return NO;
  }
  DEComponentLibraryDiskWriterResult *other = object;
  return DEModelObjectsEqual(_parentDirectoryURL, other->_parentDirectoryURL) &&
    DEModelObjectsEqual(_origamiSystemFileURL, other->_origamiSystemFileURL);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _parentDirectoryURL.hash);
  return DEModelHashCombine(hash, _origamiSystemFileURL.hash);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t parentDirectoryURL: %@; \n\t origamiSystemFileURL: %@; \n",
                                    [super description],
                                    _parentDirectoryURL,
                                    _origamiSystemFileURL];
}

@end

NS_ASSUME_NONNULL_END
