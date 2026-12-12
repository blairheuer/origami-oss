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

#import "NSView+BackingScaleFactor.h"

#import <algorithm>

@implementation NSView (BackingScaleFactor)

- (CGFloat)de_backingScaleFactor
{
  // If there's no window, or a zero scale, return 1 as the scale as a fallback.
  return std::max(self.window.backingScaleFactor, 1.0);
}

@end
