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

#import "DEPassthroughView.h"

@implementation DEPassthroughView

- (void)setPreventPassthrough:(BOOL)preventPassthrough
{
  if (_preventPassthrough == preventPassthrough) {
    return;
  }
  _preventPassthrough = preventPassthrough;
}

- (NSView *)hitTest:(NSPoint)point
{
  if (_preventPassthrough) {
    return [super hitTest:point];
  }
  NSView *const hit = [super hitTest:point];
  // Ignore hits to this view itself, allow those to pass-through.
  return hit != self ? hit : nil;
}

@end
