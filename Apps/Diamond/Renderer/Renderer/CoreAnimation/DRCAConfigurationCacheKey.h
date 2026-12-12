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

#import <CoreGraphics/CGGeometry.h>
#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>
#if TARGET_OS_IPHONE
#import <UIKit/UIKit.h>
#endif

#import <RendererBase/DRImage.h>
#import <RendererBase/DRImageResponse.h>

@class CALayer;
@class DRImage;
@protocol DRCALayerStorageProtocol;

__attribute__((objc_subclassing_restricted))
@interface DRCAConfigurationCacheKey : NSObject<NSCopying>

@property (nonatomic, readonly) NSInteger lastDirtiedEngineFrame;
@property (nonatomic, readonly) CGSize screenSize;
@property (nonatomic, readonly) CGFloat screenScale;
@property (nonatomic, readonly, strong) DRImage *image;
@property (nonatomic, readonly) diamond::media::ImageRequestStatus imageStatus;
@property (nonatomic, readonly) BOOL hasChildren;
@property (nonatomic, readonly) BOOL matchesEditingTextLayerIdentifier;
@property (nonatomic, readonly) CGSize adjustedSize;

// NOTE: This has to be weak, since the layer that owns this cache key will be added as a sublayer
// of that wrapperLayer and a strong reference here would (and has!) created a retain cycle.
@property (nonatomic, readonly, weak) CALayer<DRCALayerStorageProtocol> *wrapperLayer;

+ (instancetype)new NS_UNAVAILABLE;

- (instancetype)init NS_UNAVAILABLE;

- (instancetype)initWithLastDirtiedEngineFrame:(NSInteger)lastDirtiedEngineFrame
                                    screenSize:(CGSize)screenSize
                                   screenScale:(CGFloat)screenScale
                                         image:(DRImage *)image
                                   imageStatus:(diamond::media::ImageRequestStatus)imageStatus
                                   hasChildren:(BOOL)hasChildren
             matchesEditingTextLayerIdentifier:(BOOL)matchesEditingTextLayerIdentifier
                                  adjustedSize:(CGSize)adjustedSize
                                  wrapperLayer:(CALayer<DRCALayerStorageProtocol> *)wrapperLayer
  NS_DESIGNATED_INITIALIZER;

@end
