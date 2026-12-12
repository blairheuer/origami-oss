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

#import "DEDebugMonitorFocusCommand.h"

#import <EditorLib/DEEditor.h>
#import <EditorLib/DEEditorState.h>
#import <EditorLib/DEModelController.h>
#import <EditorRemodel/DEEditorFocus.h>

@interface DEDebugMonitorFocusCommand () <DEEditorObserver>
@property (nonatomic, strong) DEEditorFocus *focus;
@end

@implementation DEDebugMonitorFocusCommand {
  NSUInteger _counter;
}

+ (DDebugCommandDefinition *)commandDefinition
{
  return [DDebugCommandDefinition definitionWithInvocationCommand:@"monitor-focus"
                                                             type:DDebugCommandTypeDocument
                                                      description:@"Monitors changes to focus."];
}

- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  [output clearScreen];

  _counter = 0;

  // Initialize focus so it will render at least once.
  self.focus = self.editor.focus;
  [self.editor addEditorObserver:self];
  return DDebugCommandActionContinue;
}

- (DDebugCommandAction)tickWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  if (self.focus) {
    [output writeInfo:@"Focus %lu: %@", (unsigned long)_counter++, self.focus];
    self.focus = nil;
  }

  return DDebugCommandActionContinue;
}

#pragma mark - DEEditorObserver

- (void)editor:(DEEditor *)editor
   didUpdateState:(DEEditorState *)editorState
             from:(DEEditorState *)oldEditorState
  compositionDiff:(nullable DECompositionDiff *)compositionDiff
{
  // Ignored
  self.focus = editorState.focus;
}

@end
