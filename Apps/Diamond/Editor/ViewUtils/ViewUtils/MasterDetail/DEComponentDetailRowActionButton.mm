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

#import "DEComponentDetailRowActionButton.h"

#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DESafeAccess.h>
#import <ViewUtils/DEComponentDetailAction.h>

@implementation DEComponentDetailRowActionButton

- (instancetype)initWithAction:(DEComponentDetailAction *)action
{
  self = [super initWithImage:action.icon];
  if (!self) {
    return nil;
  }

  [self.image setTemplate:YES];
  self.controlSize = NSControlSizeSmall;
  self.imageScaling = NSImageScaleProportionallyDown;
  self.bordered = NO;
  NSButtonCell *cell = DESafeCastToClass(self.cell, NSButtonCell);
  if (cell) {
    cell.highlightsBy = NSContentsCellMask;
  }
  self.imagePosition = NSImageOnly;

  self.actionItem = action;

  return self;
}

@end
