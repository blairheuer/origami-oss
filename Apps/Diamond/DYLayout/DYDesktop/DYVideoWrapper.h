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

#import <AVFoundation/AVAnimation.h>

#import <DYDesktop/DYView.h>

@class AVPlayer;
@class NSColor;

NS_ASSUME_NONNULL_BEGIN

/**
 Simple view that wraps AVPlayerLayer, allowing you to render
 videos inside of layout. This doesn't handle sizing, it's assumed that
 you will size the video node to a fixed size and set the gravity here
 */
@interface DYVideoWrapper : DYView
@property (nonatomic, strong) AVPlayer *player;
@property (nonatomic, assign) AVLayerVideoGravity videoGravity;
/// When set, the video will be used as a mask for a color layer. The color layer can be configured
/// and colors can be animated between. This allows you to use a transparent video to make colored, animated icons.
@property (nonatomic, assign) BOOL playerIsColorMask;
- (void)setColor:(NSColor *)color duration:(NSTimeInterval)duration;
@end

NS_ASSUME_NONNULL_END
