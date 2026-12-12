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

#import "DEEditorThemeFrame.h"

#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DSetterDefines.h>

@implementation DEEditorThemeFrame

// Allow merge all windows on macOS 10.12+
- (BOOL)_canAddWindowTabs
{
  return YES;
}

// Don't override this, because it changes the hit testing to click-through and you can't double-click on the window title
// - (BOOL)_titlebarViewAppearsTransparent

- (void)setSmallTitleBar:(BOOL)smallTitleBar
{
  DSetterReturnIfSameValue(_smallTitleBar, smallTitleBar);
  _smallTitleBar = smallTitleBar;
  [self _tileTitlebarAndRedisplay:YES];
}

@end
