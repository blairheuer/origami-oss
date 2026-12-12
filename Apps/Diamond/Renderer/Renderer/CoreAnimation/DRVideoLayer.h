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

#import <AVFoundation/AVFoundation.h>
#import <Foundation/Foundation.h>
#import <QuartzCore/QuartzCore.h>

#if TARGET_OS_IPHONE
#import <UIKit/UIKit.h>
#endif

#import <Renderer/DRCALayer.h>
#import <RendererBase/DRDefines.h>
#import <diamond/foundation/render_layer.h>

@class DRAVPlayerLayer;
@class DRImage;
@class DRStreamController;
@protocol DRImageDetectorProtocol;

@interface DRVideoLayer : DRCALayer

+ (instancetype)new NS_UNAVAILABLE;

- (instancetype)init NS_DESIGNATED_INITIALIZER;

- (CGSize)updateForStream:(DRIdentifier)streamIdentifier
         streamController:(DRStreamController *)streamController
                   freeze:(BOOL)freeze
                    scale:(CGFloat)scale;

@property (nonatomic, readonly, strong) DRAVPlayerLayer *playerLayer;
@property (nonatomic, readwrite, assign) diamond::engine::ContentMode contentMode;
@property (nonatomic, weak) id<DRImageDetectorProtocol> imageDetector;

- (nullable DRImage *)snapshot;

@end
