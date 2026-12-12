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

#import "DEPatchEditorDataLibraryInfoExample.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchEditorDataLibraryInfoExample

- (instancetype)initWithIdentifier:(DEIdentifier)identifier
                              name:(NSString *)name
                           heading:(NSString *)heading
                             image:(nullable NSString *)image
                              file:(NSString *)file
                             video:(nullable NSString *)video
                            poster:(nullable NSString *)poster
                          cssCover:(BOOL)cssCover
{
  DEReportMustFixIfNil(name, @"Expected `name` to be non-nil");
  DEReportMustFixIfNil(heading, @"Expected `heading` to be non-nil");
  DEReportMustFixIfNil(file, @"Expected `file` to be non-nil");
  self = [super init];
  if (self) {
    _identifier = identifier;
    _name = [name copy];
    _heading = [heading copy];
    _image = [image copy];
    _file = [file copy];
    _video = [video copy];
    _poster = [poster copy];
    _cssCover = cssCover;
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
  if (![object isKindOfClass:[DEPatchEditorDataLibraryInfoExample class]]) {
    return NO;
  }
  DEPatchEditorDataLibraryInfoExample *other = object;
  return _identifier == other->_identifier && DEModelObjectsEqual(_name, other->_name) &&
    DEModelObjectsEqual(_heading, other->_heading) && DEModelObjectsEqual(_image, other->_image) &&
    DEModelObjectsEqual(_file, other->_file) && DEModelObjectsEqual(_video, other->_video) &&
    DEModelObjectsEqual(_poster, other->_poster) && _cssCover == other->_cssCover;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, DEModelHashUInt64(_identifier));
  hash = DEModelHashCombine(hash, _name.hash);
  hash = DEModelHashCombine(hash, _heading.hash);
  hash = DEModelHashCombine(hash, _image.hash);
  hash = DEModelHashCombine(hash, _file.hash);
  hash = DEModelHashCombine(hash, _video.hash);
  hash = DEModelHashCombine(hash, _poster.hash);
  return DEModelHashCombine(hash, _cssCover);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t identifier: %llu; \n\t name: %@; \n\t heading: %@; \n\t image: %@; \n\t file: %@; \n\t video: %@; \n\t poster: %@; \n\t cssCover: %d; \n",
      [super description],
      static_cast<unsigned long long>(_identifier),
      _name,
      _heading,
      _image,
      _file,
      _video,
      _poster,
      _cssCover];
}

@end

NS_ASSUME_NONNULL_END
