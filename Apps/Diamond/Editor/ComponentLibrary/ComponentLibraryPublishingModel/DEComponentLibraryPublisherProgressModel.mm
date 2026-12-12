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

#import "DEComponentLibraryPublisherProgressModel.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEComponentLibraryPublisherProgressModel

- (instancetype)initWithProgress:(CGFloat)progress
           humanReadableProgress:(NSString *)humanReadableProgress
                     titleString:(NSString *)titleString
{
  DEReportMustFixIfNil(humanReadableProgress, @"Expected `humanReadableProgress` to be non-nil");
  DEReportMustFixIfNil(titleString, @"Expected `titleString` to be non-nil");
  self = [super init];
  if (self) {
    _progress = progress;
    _humanReadableProgress = [humanReadableProgress copy];
    _titleString = [titleString copy];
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
  if (![object isKindOfClass:[DEComponentLibraryPublisherProgressModel class]]) {
    return NO;
  }
  DEComponentLibraryPublisherProgressModel *other = object;
  return _progress == other->_progress && DEModelObjectsEqual(_humanReadableProgress, other->_humanReadableProgress) &&
    DEModelObjectsEqual(_titleString, other->_titleString);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, DEModelHashCGFloat(_progress));
  hash = DEModelHashCombine(hash, _humanReadableProgress.hash);
  return DEModelHashCombine(hash, _titleString.hash);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t progress: %f; \n\t humanReadableProgress: %@; \n\t titleString: %@; \n",
                                    [super description],
                                    static_cast<double>(_progress),
                                    _humanReadableProgress,
                                    _titleString];
}

@end

NS_ASSUME_NONNULL_END
