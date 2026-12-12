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

#import "DEEditorMenuShortcut.h"

@implementation DEEditorMenuShortcut

+ (instancetype)shortcutWithSelector:(SEL)selector target:(id)target enabled:(DEValidateMenuItemBlock)enabled
{
  DEEditorMenuShortcut *shortcut = [[self alloc] init];
  if (!shortcut) {
    return nil;
  }

  shortcut->_target = target;
  shortcut->_selector = selector;
  shortcut->_validationBlock = [enabled copy];

  return shortcut;
}

+ (instancetype)shortcutWithSelector:(SEL)selector
                              target:(id)target
                           responder:(DEEditorResponder)responder
                             enabled:(DEValidateMenuItemBlock)enabled
{
  DEEditorMenuShortcut *shortcut = [self shortcutWithSelector:selector target:target enabled:enabled];
  if (!shortcut) {
    return nil;
  }

  shortcut->_hasSpecificResponder = YES;
  shortcut->_responder = responder;

  return shortcut;
}

- (BOOL)validateMenuItemShortcutWithItem:(NSMenuItem *)item
{
  if (!self.validationBlock) {
    return YES;
  }
  return self.validationBlock(self.target, item);
}

- (instancetype)copyWithZone:(NSZone *)zone
{
  return self;
}

@end
