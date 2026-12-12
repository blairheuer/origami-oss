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

#import <Foundation/Foundation.h>

#if !TARGET_OS_IPHONE

#import "NSEvent+DAdditions.h"

@implementation NSEvent (DAdditions)

- (BOOL)optionIsDown
{
  return (self.modifierFlags & NSEventModifierFlagOption) != 0;
}

- (BOOL)controlIsDown
{
  return (self.modifierFlags & NSEventModifierFlagControl) != 0;
}

- (BOOL)commandIsDown
{
  return (self.modifierFlags & NSEventModifierFlagCommand) != 0;
}

- (BOOL)shiftIsDown
{
  return (self.modifierFlags & NSEventModifierFlagShift) != 0;
}

- (BOOL)capsLockIsDown
{
  return (self.modifierFlags & NSEventModifierFlagCapsLock) != 0;
}

@end

#endif
