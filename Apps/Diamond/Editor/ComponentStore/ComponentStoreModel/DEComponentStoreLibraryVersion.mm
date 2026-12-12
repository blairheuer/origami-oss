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

#import "DEComponentStoreLibraryVersion.h"

#import <ComponentLibraryModel/DESystemSemanticVersionModel.h>
#import <ComponentStoreModel/DEComponentStoreComponentInfoModel.h>
#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEComponentStoreLibraryVersion

- (instancetype)initWithIsPublished:(BOOL)isPublished
                    semanticVersion:(DESystemSemanticVersionModel *)semanticVersion
                       releaseNotes:(nullable NSString *)releaseNotes
                        lastUpdated:(NSString *)lastUpdated
                componentLibraryURL:(nullable NSURL *)componentLibraryURL
           componentLibraryMakerURL:(nullable NSURL *)componentLibraryMakerURL
                 origamiFileVersion:(NSUInteger)origamiFileVersion
                         components:(NSArray<DEComponentStoreComponentInfoModel *> *)components
{
  DEReportMustFixIfNil(semanticVersion, @"Expected `semanticVersion` to be non-nil");
  DEReportMustFixIfNil(lastUpdated, @"Expected `lastUpdated` to be non-nil");
  DEReportMustFixIfNil(components, @"Expected `components` to be non-nil");
  self = [super init];
  if (self) {
    _isPublished = isPublished;
    _semanticVersion = [semanticVersion copy];
    _releaseNotes = [releaseNotes copy];
    _lastUpdated = [lastUpdated copy];
    _componentLibraryURL = [componentLibraryURL copy];
    _componentLibraryMakerURL = [componentLibraryMakerURL copy];
    _origamiFileVersion = origamiFileVersion;
    _components = [components copy];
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
  if (![object isKindOfClass:[DEComponentStoreLibraryVersion class]]) {
    return NO;
  }
  DEComponentStoreLibraryVersion *other = object;
  return _isPublished == other->_isPublished && DEModelObjectsEqual(_semanticVersion, other->_semanticVersion) &&
    DEModelObjectsEqual(_releaseNotes, other->_releaseNotes) &&
    DEModelObjectsEqual(_lastUpdated, other->_lastUpdated) &&
    DEModelObjectsEqual(_componentLibraryURL, other->_componentLibraryURL) &&
    DEModelObjectsEqual(_componentLibraryMakerURL, other->_componentLibraryMakerURL) &&
    _origamiFileVersion == other->_origamiFileVersion && DEModelObjectsEqual(_components, other->_components);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _isPublished);
  hash = DEModelHashCombine(hash, _semanticVersion.hash);
  hash = DEModelHashCombine(hash, _releaseNotes.hash);
  hash = DEModelHashCombine(hash, _lastUpdated.hash);
  hash = DEModelHashCombine(hash, _componentLibraryURL.hash);
  hash = DEModelHashCombine(hash, _componentLibraryMakerURL.hash);
  hash = DEModelHashCombine(hash, _origamiFileVersion);
  return DEModelHashCombine(hash, _components.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t isPublished: %d; \n\t semanticVersion: %@; \n\t releaseNotes: %@; \n\t lastUpdated: %@; \n\t componentLibraryURL: %@; \n\t componentLibraryMakerURL: %@; \n\t origamiFileVersion: %lu; \n\t components: %@; \n",
      [super description],
      _isPublished,
      _semanticVersion,
      _releaseNotes,
      _lastUpdated,
      _componentLibraryURL,
      _componentLibraryMakerURL,
      static_cast<unsigned long>(_origamiFileVersion),
      _components];
}

@end

NS_ASSUME_NONNULL_END
