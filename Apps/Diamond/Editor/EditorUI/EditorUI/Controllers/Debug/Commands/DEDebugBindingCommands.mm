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

#import "DEDebugBindingCommands.h"

#import <iterator>

#import <EditorLib/DEModelController.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DECommonPorts.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortBindingsState.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/NSNumber+DEIdentifier.h>

#import "DEEditorViewController+DebugConsole.h"

@implementation DEDebugBindingCommands

+ (DDebugCommandDefinition *)commandDefinition
{
  DDebugCommandDefinition *definition = [DDebugCommandDefinition
    definitionWithInvocationCommand:@"bindings"
                               type:DDebugCommandTypeDocument
                        description:
                          @"Outputs information about current bindings in the document. The current container level doesn't affect the output."];
  [definition addArgumentWithType:DDebugArgumentTypeIdentifier
                             name:@"identifier"
                        shortName:@"l"
                         optional:YES
                      description:@"Specify an identifier of a layer to just see bindings for that layer"];
  return definition;
}

- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  if ([context hasValueForArgument:@"identifier"]) {
    [self _printBindingsForLayer:[context readArgumentAsIdentifier:@"identifier"] context:context output:output];
    return DDebugCommandActionTerminate;
  }

  // Enumerate over all layers with bindings and print them out
  DEPortBindingsState *bindingsState = self.editorViewController.bindingsState;
  for (NSNumber *layerID in bindingsState.layersWithBindings) {
    [self _printBindingsForLayer:layerID.deIdentifierValue context:context output:output];
  }
  return DDebugCommandActionTerminate;
}

- (void)_printBindingsForLayer:(DEIdentifier)layerIdentifier
                       context:(id<DDebugExecutionContext>)context
                        output:(id<DDebugConsoleOutput>)output
{
  DEPatchInstance *layer = [self.editorViewController.currentContainer findPatchWithIdentifier:layerIdentifier];
  if (!layer) {
    [output writeError:@"Tried to list bindings for patch %llu but patch was not found!", layerIdentifier];
    return;
  }

  // Title for this layer
  [output writeInfo:@"\nBindings for %@ (%llu)", layer.name, layer.identifier];

  DEPortBindingsState *bindingsState = self.editorViewController.bindingsState;
  for (DEPortBindingModel *model in [bindingsState bindingsForLayerPatch:layer.identifier]) {
    [self _printBinding:model forLayer:layer context:context output:output];
  }
}

- (void)_printBinding:(DEPortBindingModel *)model
             forLayer:(DEPatchInstance *)layer
              context:(id<DDebugExecutionContext>)context
               output:(id<DDebugConsoleOutput>)output
{
  const auto boolToString = [](BOOL b) { return b ? @"YES" : @"NO"; };

  const auto componentInfo = [](DEPortBindingModel *m) {
    const auto components = {@"X", @"Y", @"Z", @"W"};
    NSMutableString *result = [NSMutableString string];
    for (const auto *it = components.begin(); it < components.end(); ++it) {
      NSUInteger index = std::distance(components.begin(), it);
      if ([m componentBound:index]) {
        [result appendFormat:@"%@ is bound ", *it];
      }
    }
    return result;
  };

  const auto bindingType = [](DEPortBindingModel *m) {
    DEBuiltinInstance *bindingPatch;
    if (m.isBoundToEntirePort) {
      bindingPatch = [m patchRepresentingBindingForEntirePort];
    } else {
      // Find the first bound component and use that to determine the binding patch
      for (NSUInteger i = 0; i < DEMaxComponentCount; i++) {
        if ([m componentBound:i]) {
          bindingPatch = [m patchRepresentingBindingForPortComponent:i];
          break;
        }
      }
    }

    if ([bindingPatch isLayerBinding]) {
      return @"Legacy";
    } else if ([bindingPatch isCombiner]) {
      // Is this a start state/artboard combiner?
      if ([bindingPatch findInputPortWithTag:DECombinerPortTagProgress].editorData.hidden) {
        return @"Combiner in Home/Artboard";
      } else {
        return @"Combiner in State";
      }
    }
    return @"Unknown";
  };

  [output writeCommand:@"Binding to port: %@ - Whole port? %@%@ | Type: %@",
                       model.layerPort.name,
                       boolToString(model.isBoundToEntirePort),
                       !model.isBoundToEntirePort ? componentInfo(model) : @"",
                       bindingType(model)];
}

@end
