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

#import "DEComponentDetailAction.h"
#import "DEComponentDetailAction+Internal.h"

#import <Foundation/Foundation.h>

@implementation DEComponentDetailAction {
  NSString *_title;
}

+ (instancetype)actionWithIdentifier:(NSString *)identifier icon:(NSImage *)icon showOnlyOnHover:(BOOL)showOnlyOnHover
{
  DEComponentDetailAction *action = [[self alloc] init];
  if (!action) {
    return nil;
  }

  action->_identifier = identifier;
  action->_icon = icon;
  action->_showOnlyOnHover = showOnlyOnHover;

  return action;
}

- (BOOL)isSectionAction
{
  return _rowIndex == NSNotFound;
}

@end
