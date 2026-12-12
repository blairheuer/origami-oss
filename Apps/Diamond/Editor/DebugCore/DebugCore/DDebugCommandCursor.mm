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

#import "DDebugCommandCursor.h"

@implementation DDebugCommandCursor

+ (CGSize)movementForEvent:(NSEvent *)event
{
  CGSize output = CGSizeZero;
  // left = 123, right = 124, down = 125, up = 126
  UInt16 keyCode = [event keyCode];
  if (keyCode == 123) {
    output.width = -1;
  } else if (keyCode == 124) {
    output.width = 1;
  }
  if (keyCode == 126) {
    output.height = -1;
  } else if (keyCode == 125) {
    output.height = 1;
  }
  return output;
}

@end
