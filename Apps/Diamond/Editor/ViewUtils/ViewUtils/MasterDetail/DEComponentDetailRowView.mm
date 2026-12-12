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

#import "DEComponentDetailRowView.h"

#import <QuartzCore/QuartzCore.h>

#import <OrigamiStyles/NSColor+DEColors.h>

@implementation DEComponentDetailRowView

- (void)configureTitleField:(BOOL)selected
{
  NSColor *controlColor = selected ? [NSColor selectedControlTextColor] : [NSColor deComponentInfoRowText];

  self.titleField.font = [NSFont systemFontOfSize:12 weight:NSFontWeightRegular];
  self.titleField.textColor = controlColor;
}

@end
