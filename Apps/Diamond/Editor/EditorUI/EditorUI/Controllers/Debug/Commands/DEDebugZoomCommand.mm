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

#import "DEDebugZoomCommand.h"

#import <unordered_map>

#import <EditorLib/DECanvasController.h>
#import <EditorLib/DECanvasInterface.h>
#import <EditorLib/DECanvasView.h>

#import "DEEditorViewController+DebugConsole.h"

@implementation DEDebugZoomCommand {
}

+ (DDebugCommandDefinition *)commandDefinition
{
  DDebugCommandDefinition *const definition =
    [DDebugCommandDefinition definitionWithInvocationCommand:@"zoom"
                                                        type:DDebugCommandTypeDocument
                                                 description:@"Set the canvas zoom level to the specified value"];

  [definition addArgumentWithType:DDebugArgumentTypeNumber
                             name:@"magnification"
                        shortName:@"m"
                         optional:NO
                      description:@"The magnification level as a float (1.0 is 100%)"];
  return definition;
}

- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  [[self.editorViewController canvasInterface] setZoom:[context readArgumentAsNumber:@"magnification"]];

  return DDebugCommandActionTerminate;
}

@end
