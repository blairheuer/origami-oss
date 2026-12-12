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

#import "DELayerNavigationItem.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DELayerNavigationItem

- (instancetype)initWithTitle:(NSString *)title image:(NSImage *)image patchIdentifier:(DEIdentifier)patchIdentifier
{
  DEReportMustFixIfNil(title, @"Expected `title` to be non-nil");
  DEReportMustFixIfNil(image, @"Expected `image` to be non-nil");
  self = [super init];
  if (self) {
    _title = [title copy];
    _image = [image copy];
    _patchIdentifier = patchIdentifier;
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
  if (![object isKindOfClass:[DELayerNavigationItem class]]) {
    return NO;
  }
  DELayerNavigationItem *other = object;
  return DEModelObjectsEqual(_title, other->_title) && DEModelObjectsEqual(_image, other->_image) &&
    _patchIdentifier == other->_patchIdentifier;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _title.hash);
  hash = DEModelHashCombine(hash, _image.hash);
  return DEModelHashCombine(hash, DEModelHashUInt64(_patchIdentifier));
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t title: %@; \n\t image: %@; \n\t patchIdentifier: %llu; \n",
                                    [super description],
                                    _title,
                                    _image,
                                    static_cast<unsigned long long>(_patchIdentifier)];
}

@end

NS_ASSUME_NONNULL_END
