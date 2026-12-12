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

#import "NSView+FirstResponder.h"

@implementation NSView (FirstResponder)

- (BOOL)de_isFirstResponder
{
  return self.window.firstResponder == self;
}

@end

@interface NSTextField (FirstResponder)

- (BOOL)de_isFirstResponder;

@end

@implementation NSTextField (FirstResponder)

// Is the firstResponder a descendent of our view component's view? (Fuck NSTextField, seriously)
static BOOL _searchAncestors(NSView *compare, NSView *inAncestors)
{
  if (!inAncestors) {
    return NO;
  } else if (inAncestors == compare) {
    return YES;
  } else {
    return _searchAncestors(compare, inAncestors.superview);
  }
};

- (BOOL)de_isFirstResponder
{
  id fr = self.window.firstResponder;
  if (![fr isKindOfClass:[NSView class]]) {
    return NO;
  }
  return _searchAncestors(self, fr);
}

@end
