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

#import "DRCAConfigurationCacheKey.h"

#import <RendererBase/DRImage.h>

@implementation DRCAConfigurationCacheKey

- (instancetype)initWithLastDirtiedEngineFrame:(NSInteger)lastDirtiedEngineFrame
                                    screenSize:(CGSize)screenSize
                                   screenScale:(CGFloat)screenScale
                                         image:(DRImage *)image
                                   imageStatus:(diamond::media::ImageRequestStatus)imageStatus
                                   hasChildren:(BOOL)hasChildren
             matchesEditingTextLayerIdentifier:(BOOL)matchesEditingTextLayerIdentifier
                                  adjustedSize:(CGSize)adjustedSize
                                  wrapperLayer:(CALayer<DRCALayerStorageProtocol> *)wrapperLayer
{
  if ((self = [super init])) {
    _lastDirtiedEngineFrame = lastDirtiedEngineFrame;
    _screenSize = screenSize;
    _screenScale = screenScale;
    _image = image;
    _imageStatus = imageStatus;
    _hasChildren = hasChildren;
    _matchesEditingTextLayerIdentifier = matchesEditingTextLayerIdentifier;
    _adjustedSize = adjustedSize;
    _wrapperLayer = wrapperLayer;
  }

  return self;
}

- (BOOL)isEqual:(id)object
{
  if (object == self) {
    return YES;
  }
  if (![object isKindOfClass:[DRCAConfigurationCacheKey class]]) {
    return NO;
  }
  DRCAConfigurationCacheKey *other = (DRCAConfigurationCacheKey *)object;

  return (_lastDirtiedEngineFrame == other->_lastDirtiedEngineFrame &&
          CGSizeEqualToSize(_screenSize, other->_screenSize) && _screenScale == other->_screenScale &&
          _image == other->_image && _imageStatus == other->_imageStatus && _hasChildren == other->_hasChildren &&
          _matchesEditingTextLayerIdentifier == other->_matchesEditingTextLayerIdentifier &&
          CGSizeEqualToSize(_adjustedSize, other->_adjustedSize) && _wrapperLayer == other->_wrapperLayer);
}

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

@end
