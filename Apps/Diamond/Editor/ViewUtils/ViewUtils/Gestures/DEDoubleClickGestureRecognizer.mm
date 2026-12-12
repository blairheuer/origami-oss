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

#import "DEDoubleClickGestureRecognizer.h"

@implementation DEDoubleClickGestureRecognizer {
  NSInteger _clickCount;
}

- (instancetype)initWithTarget:(id)target action:(SEL)action
{
  self = [super initWithTarget:target action:action];
  if (self) {
    self.numberOfClicksRequired = 2;
    _clickCount = 0;
  }
  return self;
}

- (void)mouseDown:(NSEvent *)event
{
  [super mouseDown:event];

  _clickCount++;
}

- (void)reset
{
  [super reset];
  _clickCount = 0;
}

- (BOOL)readyToRecognizeOnMouseUp
{
  return self.state == NSGestureRecognizerStatePossible && _clickCount == 2;
}

@end
