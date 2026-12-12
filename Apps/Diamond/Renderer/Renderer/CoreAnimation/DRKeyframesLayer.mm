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

#import "DRKeyframesLayer.h"

#import <diamond/foundation/layer_defaults.h>

NS_ASSUME_NONNULL_BEGIN

/// The Keyframes library is not part of the open-source build: the layer keeps
/// its API so documents with Keyframes layers still open, and renders nothing.
@implementation DRKeyframesLayer

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _contentMode = diamond::engine::LayerDefaults::CONTENT_MODE_ENUM;
  return self;
}

- (void)setFileURL:(NSURL *)fileUrl withBackgroundQueue:(dispatch_queue_t)backgroundQueue
{
}

- (CFTimeInterval)currentTime
{
  return 0.;
}

- (void)seekToTime:(CFTimeInterval)time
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
