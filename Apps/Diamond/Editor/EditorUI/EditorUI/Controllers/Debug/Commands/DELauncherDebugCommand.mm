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

#import "DELauncherDebugCommand.h"

#import <DebugCore/DDebugCommandCursor.h>
#import <Utils/NSArray+DAdditions.h>

@implementation DELauncherDebugCommand {
  NSArray<NSString *> *_orderedCommandNames;
  NSArray<Class> *_orderedCommandClasses;
  NSUInteger _selectedIndex;
  BOOL _needsRefresh;
}

+ (DDebugCommandDefinition *)commandDefinition
{
  return
    [DDebugCommandDefinition definitionWithInvocationCommand:@"os"
                                                        type:DDebugCommandTypeDocument
                                                 description:@"Provides a visual UI for seeing and launching commands"];
}

- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  [output clearScreen];
  _selectedIndex = 0;
  _needsRefresh = YES;
  NSDictionary<NSString *, Class> *const commands =
    [context.metaContext availableCommandsForDocument:context.currentDocument];
  _orderedCommandNames = [commands.allKeys sortedArrayUsingSelector:@selector(caseInsensitiveCompare:)];
  _orderedCommandClasses = [_orderedCommandNames map:^id _Nullable(NSString *_Nonnull obj) {
    return commands[obj];
  }];
  return DDebugCommandActionWaitForKeyInput;
}

- (DDebugCommandAction)tickWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  [self _drawScreen:output];
  return DDebugCommandActionWaitForKeyInput;
}

- (DDebugCommandAction)handleKeyInput:(NSEvent *)event
                              context:(id<DDebugExecutionContext>)context
                               output:(id<DDebugConsoleOutput>)output
{
  // Cursor
  CGSize movement = [DDebugCommandCursor movementForEvent:event];
  _needsRefresh = (movement.width != 0 || movement.height != 0);
  if (movement.height < 0) {
    if (_selectedIndex > 0) {
      _selectedIndex--;
    }
  } else if (movement.height > 0) {
    if (_selectedIndex < _orderedCommandNames.count - 1) {
      _selectedIndex++;
    }
  }
  return DDebugCommandActionWaitForKeyInput;
}

- (void)_drawScreen:(id<DDebugConsoleOutput>)output
{
  if (!_needsRefresh) {
    return;
  }
  _needsRefresh = NO;
  [output clearScreen];
  [output writeLine:[NSString stringWithFormat:@"There are %lu commands. Use the cursor keys to scroll through them.",
                                               _orderedCommandNames.count]
          withColor:NSColor.systemYellowColor];
  [output writeNewLine];
  NSUInteger beforeAfterCount = 2;
  NSUInteger index = _selectedIndex;
  if (index >= beforeAfterCount) {
    // Draw our desired before items
    index -= beforeAfterCount;
  } else {
    // We may be on index 1 which means we can still draw 1 before
    index = 0;
  }
  for (NSUInteger i = 0; i < (beforeAfterCount * 2) + 1; i++) {
    NSString *const name = _orderedCommandNames[index];
    Class commandClass = _orderedCommandClasses[index];
    DDebugCommandDefinition *const definition = [commandClass commandDefinition];
    if (index == _selectedIndex) {
      [output writeLine:[NSString stringWithFormat:@"%@", name] withColor:NSColor.systemYellowColor];
      [definition printDescriptionWithOutput:output];
      if (definition.allArguments.count > 0) {
        [output writeCommand:@"Arguments:"];
      } else {
        [output writeCommand:@"No arguments"];
      }
      for (DDebugArgumentInfo *const argument in definition.allArguments) {
        [output write:@"  -> " withColor:NSColor.textColor];
        [output write:argument.name withColor:NSColor.systemCyanColor];
        [output write:[NSString stringWithFormat:@" (-%@)", argument.shortName] withColor:NSColor.systemTealColor];
        [output write:[NSString stringWithFormat:@" %@", argument.optional ? @"optional" : @"required"]
            withColor:argument.optional ? NSColor.textColor : NSColor.systemRedColor];
        [output write:[NSString stringWithFormat:@": %@", argument.argumentDescription]
            withColor:NSColor.secondaryLabelColor];
        [output writeNewLine];
      }
      [output writeNewLine];
    } else {
      [output writeLine:name withColor:NSColor.systemGrayColor];
    }
    index++;
    if (index >= _orderedCommandNames.count) {
      // Stop drawing if there's no more after
      break;
    }
  }
}

@end
