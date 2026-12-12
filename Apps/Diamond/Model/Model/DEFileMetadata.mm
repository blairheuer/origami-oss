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

#import "DEFileMetadata.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEFileMetadata

- (instancetype)initWithIdentifier:(NSString *)identifier
                       fileVersion:(NSUInteger)fileVersion
              compatibilityVersion:(NSUInteger)compatibilityVersion
             createdWithAppVersion:(nullable NSString *)createdWithAppVersion
         lastUpdatedWithAppVersion:(nullable NSString *)lastUpdatedWithAppVersion
                       createdTime:(NSTimeInterval)createdTime
                previousIdentifier:(nullable NSString *)previousIdentifier
{
  DEReportMustFixIfNil(identifier, @"Expected `identifier` to be non-nil");
  self = [super init];
  if (self) {
    _identifier = [identifier copy];
    _fileVersion = fileVersion;
    _compatibilityVersion = compatibilityVersion;
    _createdWithAppVersion = [createdWithAppVersion copy];
    _lastUpdatedWithAppVersion = [lastUpdatedWithAppVersion copy];
    _createdTime = createdTime;
    _previousIdentifier = [previousIdentifier copy];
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
  if (![object isKindOfClass:[DEFileMetadata class]]) {
    return NO;
  }
  DEFileMetadata *other = object;
  return DEModelObjectsEqual(_identifier, other->_identifier) && _fileVersion == other->_fileVersion &&
    _compatibilityVersion == other->_compatibilityVersion &&
    DEModelObjectsEqual(_createdWithAppVersion, other->_createdWithAppVersion) &&
    DEModelObjectsEqual(_lastUpdatedWithAppVersion, other->_lastUpdatedWithAppVersion) &&
    _createdTime == other->_createdTime && DEModelObjectsEqual(_previousIdentifier, other->_previousIdentifier);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _identifier.hash);
  hash = DEModelHashCombine(hash, _fileVersion);
  hash = DEModelHashCombine(hash, _compatibilityVersion);
  hash = DEModelHashCombine(hash, _createdWithAppVersion.hash);
  hash = DEModelHashCombine(hash, _lastUpdatedWithAppVersion.hash);
  hash = DEModelHashCombine(hash, DEModelHashDouble(_createdTime));
  return DEModelHashCombine(hash, _previousIdentifier.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t identifier: %@; \n\t fileVersion: %tu; \n\t compatibilityVersion: %tu; \n\t createdWithAppVersion: %@; \n\t lastUpdatedWithAppVersion: %@; \n\t createdTime: %f; \n\t previousIdentifier: %@; \n",
      [super description],
      _identifier,
      _fileVersion,
      _compatibilityVersion,
      _createdWithAppVersion,
      _lastUpdatedWithAppVersion,
      _createdTime,
      _previousIdentifier];
}

@end

NS_ASSUME_NONNULL_END
