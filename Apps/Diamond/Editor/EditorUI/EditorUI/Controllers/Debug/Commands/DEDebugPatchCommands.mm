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

#import "DEDebugPatchCommands.h"

#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchLibraryInfo.h>
#import <EditorLib/DEPatchLoader.h>
#import <EditorModel/DEInsertionModel.h>
#import <Model/DEComposition.h>
#import <Model/DEIdentifier.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchContainer+Traversal.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>

#import "DEEditorViewController+DebugConsole.h"

@implementation DEPatchSearchCommand

+ (DDebugCommandDefinition *)commandDefinition
{
  DDebugCommandDefinition *definition = [DDebugCommandDefinition
    definitionWithInvocationCommand:@"find"
                               type:DDebugCommandTypeDocument
                        description:@"Finds a patch by either searching for an identifier or a search query"];
  [definition addArgumentWithType:DDebugArgumentTypeIdentifier
                             name:@"id"
                        shortName:@"i"
                         optional:YES
                      description:@"Pass this to search for a patch by an identifier"];

  [definition
    addArgumentWithType:DDebugArgumentTypeString
                   name:@"query"
              shortName:@"q"
               optional:YES
            description:
              @"Pass this to search using a string query. This uses the same search method as the patch search in Origami. Searches in the current container only."];

  [definition addArgumentWithType:DDebugArgumentTypeNumber
                             name:@"recursive"
                        shortName:@"r"
                         optional:YES
                      description:@"Pass this with '1' to print the found patch recursively"];
  return definition;
}

- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  // See if we have an identifier and favor that
  if ([context hasValueForArgument:@"id"]) {
    const DEIdentifier identifier = [context readArgumentAsIdentifier:@"id"];
    DEPatchContainer *currentContainer = self.editorViewController.currentContainer;
    DEPatchInstance *result = [currentContainer findPatchWithIdentifier:identifier];
    if (result) {
      [output writeLine:result.debugDescription];
    } else {
      [output writeError:@"Failed to find patch with identifier %llu", identifier];
    }
  } else if ([context hasValueForArgument:@"query"]) {
    NSString *query = [context readArgument:@"query"];

    NSArray<DEPatchInstance *> *results = [self.editorViewController.currentContainer
      findSubpatchesMatchingSearchQuery:query
                    prototypeNameLookup:self.editorViewController.modelController.prototypeNameLookup
                 wirelessBroadcastState:self.editorViewController.wirelessBroadcastState];

    if (results.count == 0) {
      [output writeError:@"Failed to find any patches with query %@", query];
      return DDebugCommandActionTerminate;
    }

    for (DEPatchInstance *patch in results) {
      [output writeLine:patch.debugDescription];
    }
  } else {
    [output writeError:@"Either -i or -q is required"];
  }
  return DDebugCommandActionTerminate;
}

@end

@implementation DEPatchPortsCommand

+ (DDebugCommandDefinition *)commandDefinition
{
  DDebugCommandDefinition *definition =
    [DDebugCommandDefinition definitionWithInvocationCommand:@"ports"
                                                        type:DDebugCommandTypeDocument
                                                 description:@"Logs all ports for the given patch identifier"];
  [definition addArgumentWithType:DDebugArgumentTypeIdentifier
                             name:@"id"
                        shortName:@"i"
                         optional:NO
                      description:@"The identifier of the patch to log the ports"];
  return definition;
}

- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  const DEIdentifier patchID = [context readArgumentAsIdentifier:@"id"];
  DEPatchContainer *currentContainer = self.editorViewController.currentContainer;
  DEPatchInstance *patch = [currentContainer findPatchWithIdentifier:patchID];
  if (!patch) {
    [output writeError:@"Failed to find patch with identifier %llu", patchID];
    return DDebugCommandActionTerminate;
  }

  void (^writePort)(DEPortModel *) = ^(DEPortModel *p) {
    [output writeLine:[NSString stringWithFormat:@"Identifier: %llu, Type: %@", p.identifier, p.typeInfo.description]];
  };

  [output writeInfo:@"Inputs"];
  for (DEPortModel *p in patch.inputs) {
    writePort(p);
  }

  [output writeInfo:@"Outputs"];
  for (DEPortModel *p in patch.outputs) {
    writePort(p);
  }
  return DDebugCommandActionTerminate;
}

@end

@implementation DETracePortCommand

+ (DDebugCommandDefinition *)commandDefinition
{
  DDebugCommandDefinition *definition =
    [DDebugCommandDefinition definitionWithInvocationCommand:@"trace"
                                                        type:DDebugCommandTypeDocument
                                                 description:@"Traces connections from an output port on a patch"];
  [definition addArgumentWithType:DDebugArgumentTypeIdentifier
                             name:@"id"
                        shortName:@"i"
                         optional:NO
                      description:@"The identifier of the patch"];
  [definition addArgumentWithType:DDebugArgumentTypeIdentifier
                             name:@"port"
                        shortName:@"p"
                         optional:NO
                      description:@"The identifier of the output port to trace connections from"];
  return definition;
}

- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  const DEIdentifier patchID = [context readArgumentAsIdentifier:@"id"];
  DEPatchContainer *currentContainer = self.editorViewController.currentContainer;
  DEPatchInstance *patchInstance = [currentContainer findPatchWithIdentifier:patchID];
  if (!patchInstance) {
    [output writeError:@"Failed to find patch with identifier %llu", patchID];
    return DDebugCommandActionTerminate;
  }

  DEPortModel *port = [patchInstance findOutputPort:[context readArgumentAsIdentifier:@"port"]];
  if (!port) {
    [output writeError:@"Failed to find port on patch"];
    return DDebugCommandActionTerminate;
  }

  NSString * (^visitedPatch)(DEPatchInstance *) = ^(DEPatchInstance *p) {
    return [NSString stringWithFormat:@"[%@ (%llu)]", p.name, p.identifier];
  };

  // Trace this connections journey
  NSMutableString *result = [[NSMutableString alloc] initWithString:visitedPatch(patchInstance)];
  [currentContainer traverseConnectionsFromPatchInstance:patchInstance
                                                    port:port
                                          traversedBlock:^DETraversalAction(DEPatchInstance *connectedPatch,
                                                                            DEConnectionModel *traversedConnection) {
                                            [result appendFormat:@"-->%@", visitedPatch(connectedPatch)];
                                            return DETraversalActionTraverse;
                                          }];
  [output writeInfo:@"%@", result];
  return DDebugCommandActionTerminate;
}

@end
