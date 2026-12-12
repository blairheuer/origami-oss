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

#import "DRKeyframes1Layer.h"

#import <diamond/foundation/layer_defaults.h>

NS_ASSUME_NONNULL_BEGIN

/// The Keyframes library is not part of the open-source build: the layer keeps
/// its API so documents with "Video Keyframes" layers still open, and renders
/// nothing.
@implementation DRKeyframes1Layer

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _contentMode = diamond::engine::LayerDefaults::CONTENT_MODE_ENUM;
  return self;
}

- (CFTimeInterval)currentTime
{
  return 0.;
}

- (void)seekToTime:(const CGFloat)time
{
}

- (void)play
{
}

- (void)pause
{
}

- (void)restart
{
}

@end

NS_ASSUME_NONNULL_END
