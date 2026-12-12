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

#import <Inspector/DEInspectorButton.h>

NS_ASSUME_NONNULL_BEGIN

/**
 DEInspectorPopupButton (or NSPopupButton for that matter) is tied to NSMenu
 and can't handle nested menus. This is a more generic version which looks
 the same but sends sends a click action.
 It can be used for the Font menu, which is a big nested menu, or for the
 triggering the DETableStylePickerController.
 */
D_FINAL_CLASS
@interface DEInspectorNonMenuPopupButton : DEInspectorButton

- (NSColor *)arrowsColorForState:(DEControlState)state;
- (void)setArrowsColor:(NSColor *)color forState:(DEControlState)state;

@property (nonatomic, assign)
  BOOL downArrowOnly; // For popups that only open downward (like with a popover) set this to YES

@end

NS_ASSUME_NONNULL_END
