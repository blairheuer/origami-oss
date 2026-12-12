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

#import "DEWelcomeWindowTemplateModel.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEWelcomeWindowTemplateModel

- (instancetype)initWithTitle:(NSString *)title
                      details:(NSString *)details
                        image:(nullable NSImage *)image
                         tags:(nullable NSOrderedSet<NSString *> *)tags
                        video:(nullable AVAsset *)video
                      content:(NSString *)content
                       subdir:(nullable NSString *)subdir
{
  DEReportMustFixIfNil(title, @"Expected `title` to be non-nil");
  DEReportMustFixIfNil(details, @"Expected `details` to be non-nil");
  DEReportMustFixIfNil(content, @"Expected `content` to be non-nil");
  self = [super init];
  if (self) {
    _title = [title copy];
    _details = [details copy];
    _image = [image copy];
    _tags = [tags copy];
    _video = [video copy];
    _content = [content copy];
    _subdir = [subdir copy];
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
  if (![object isKindOfClass:[DEWelcomeWindowTemplateModel class]]) {
    return NO;
  }
  DEWelcomeWindowTemplateModel *other = object;
  return DEModelObjectsEqual(_title, other->_title) && DEModelObjectsEqual(_details, other->_details) &&
    DEModelObjectsEqual(_image, other->_image) && DEModelObjectsEqual(_tags, other->_tags) &&
    DEModelObjectsEqual(_video, other->_video) && DEModelObjectsEqual(_content, other->_content) &&
    DEModelObjectsEqual(_subdir, other->_subdir);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _title.hash);
  hash = DEModelHashCombine(hash, _details.hash);
  hash = DEModelHashCombine(hash, _image.hash);
  hash = DEModelHashCombine(hash, _tags.hash);
  hash = DEModelHashCombine(hash, _video.hash);
  hash = DEModelHashCombine(hash, _content.hash);
  return DEModelHashCombine(hash, _subdir.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t title: %@; \n\t details: %@; \n\t image: %@; \n\t tags: %@; \n\t video: %@; \n\t content: %@; \n\t subdir: %@; \n",
      [super description],
      _title,
      _details,
      _image,
      _tags,
      _video,
      _content,
      _subdir];
}

@end

NS_ASSUME_NONNULL_END
