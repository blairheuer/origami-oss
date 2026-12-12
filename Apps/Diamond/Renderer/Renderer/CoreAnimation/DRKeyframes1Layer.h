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

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>
#import <QuartzCore/QuartzCore.h>

#import <Renderer/DRCALayer.h>
#import <diamond/foundation/render_layer.h>

@interface DRKeyframes1Layer : DRCALayer

- (instancetype)init NS_DESIGNATED_INITIALIZER;

@property (nonatomic, strong) id vectorData;
@property (nonatomic, getter=isLooping, assign) BOOL loop;
@property (nonatomic, readwrite, assign) diamond::engine::ContentMode contentMode;
@property (nonatomic, readonly) CFTimeInterval currentTime;

- (void)seekToTime:(const CGFloat)time;
- (void)play;
- (void)pause;

- (void)restart;

@end
