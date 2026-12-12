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

#import "DEWizardPageController.h"
@implementation DEWizardPageController

- (instancetype)initWithScrollEnabled:(BOOL)isScrollEnabled
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }

  self.isScrollEnabled = isScrollEnabled;

  return self;
}

- (void)loadView
{
  // This prevents the page controller view from over expand it's contentView
  self.view = [NSView new];
}

- (void)scrollWheel:(NSEvent *)event
{
  // Prevent the user from scrolling through the steps with
  // swipe/drag gestures.
  // We want users to navigate through steps by pressing the appropriate buttons
  if (!self.isScrollEnabled) {
    return;
  }
  [super scrollWheel:event];
}

@end
