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

#import "DEPixelcloudArtboard.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DEPixelcloudArtboard {
  NSImage *_Nullable _previewImage;
}

- (instancetype)initWithIdentifier:(NSUInteger)identifier
                             title:(NSString *)title
                 previewImageBlock:(DEPixelcloudArtboardImageRequest)previewImageBlock
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _title = [title copy];
  _identifier = identifier;
  _previewImageBlock = [previewImageBlock copy];

  return self;
}

+ (instancetype)artboardWithIdentifier:(NSUInteger)identifier
                                 title:(NSString *)title
                     previewImageBlock:(DEPixelcloudArtboardImageRequest)previewImageBlock
{
  return [[self alloc] initWithIdentifier:identifier title:title previewImageBlock:previewImageBlock];
}

- (nullable NSImage *)previewImage
{
  if (_previewImage || !_previewImageBlock) {
    return _previewImage;
  }

  auto __weak weakSelf = self;
  _previewImageBlock(^(NSImage *_Nullable image) {
    [weakSelf _didLoadPreviewImage:image];
  });
  return nil;
}

- (void)_didLoadPreviewImage:(nullable NSImage *)image
{
  NSImage *const loadedImage = image;
  if (!loadedImage) {
    return;
  }

  // Make sure we dispatch back to our main queue in case the callback came from the background
  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    [weakSelf _setPreviewImage:loadedImage];
  });
}

- (void)_setPreviewImage:(NSImage *)image
{
  _previewImage = image;
  [_delegate artboard:self didRequestPreviewImage:image];
}

- (NSUInteger)hash
{
  return _identifier;
}

- (BOOL)isEqual:(id)object
{
  return [object isKindOfClass:self.class] && [self isEqualToArtboard:object];
}

- (BOOL)isEqualToArtboard:(DEPixelcloudArtboard *)object
{
  // Just compare by identifier
  return _identifier == object.identifier;
}

@end

NS_ASSUME_NONNULL_END
