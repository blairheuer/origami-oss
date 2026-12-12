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

#import "DEDebugWatchCommand.h"

#import <unordered_map>

#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPortValuesManager.h>
#import <Model/DEComposition.h>
#import <Model/DELayer+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/NSNumber+DEIdentifier.h>

#import "DEEditorViewController+DebugConsole.h"

static const NSTimeInterval kDEDebugWatchCommandUpdateInterval = 1;

@implementation DEDebugWatchCommand {
  DEIdentifier _layerToWatch;
  BOOL _verbose;
  BOOL _compare;
  BOOL _focus;
  BOOL _terminate;
  DERoot *_lastRoot;
  NSArray<DELayer *> *_layersToPrint;
  std::unordered_map<DEIdentifier, DEPatchInstance *> _patchModelsByIdentifier;
  NSTimeInterval _lastUpdateInterval;
}

+ (DDebugCommandDefinition *)commandDefinition
{
  DDebugCommandDefinition *definition = [DDebugCommandDefinition
    definitionWithInvocationCommand:@"watch"
                               type:DDebugCommandTypeDocument
                        description:@"Allows you to track value changes for a given layer/component over time"];
  [definition addArgumentWithType:DDebugArgumentTypeIdentifier
                             name:@"layer"
                        shortName:@"l"
                         optional:NO
                      description:@"The layer to watch"];
  [definition addArgumentWithType:DDebugArgumentTypeAny
                             name:@"verbose"
                        shortName:@"v"
                         optional:YES
                      description:@"If specified this will show all default and set properties"];
  [definition addArgumentWithType:DDebugArgumentTypeAny
                             name:@"compare"
                        shortName:@"c"
                         optional:YES
                      description:@"Compares values between the portValues dictionary and the read APIs"];
  [definition addArgumentWithType:DDebugArgumentTypeAny
                             name:@"focus"
                        shortName:@"f"
                         optional:YES
                      description:@"Watch the currently selected layers"];
  return definition;
}

- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  [output clearScreen];
  _layerToWatch = [context readArgumentAsIdentifier:@"layer"];
  _verbose = [context hasValueForArgument:@"verbose"];
  _compare = [context hasValueForArgument:@"compare"];
  _focus = [context hasValueForArgument:@"focus"];

  if (_focus) {
    if (_layerToWatch != DEIdentifierInvalid) {
      [output writeWarning:@"Can't specify a layer to watch and the -f argument to track focus"];
      _terminate = YES;
    } else {
      // Add a hook for when the focus changes
    }
  }
  return DDebugCommandActionContinue;
}

- (void)focusChanged:(id)sender focus:(DEEditorFocus *)focus
{
  [self _updateRootFromFocus:focus];
}

- (void)_updateRootFromObservedLayer
{
  // Find the layer
  DERoot *root = self.editorViewController.modelController.composition.root;
  if (![root isEqual:_lastRoot]) {
    _lastRoot = root;
    _patchModelsByIdentifier.clear();
    if (DELayer *layer = [root.layerHierarchy find:_layerToWatch]) {
      _layersToPrint = @[ layer ];
    } else {
      _layersToPrint = @[];
    }
    [self _updatePatchModelsByIdentifierMap];
  }
}

- (void)_updateRootFromFocus:(DEEditorFocus *)focus
{
  _patchModelsByIdentifier.clear();
  DEPatchContainer *currentContainer = self.editorViewController.currentContainer;
  NSMutableArray<DELayer *> *layers = [NSMutableArray new];
  for (NSNumber *selectedPatch in focus.selectedPatches) {
    DEPatchInstance *found = [currentContainer findPatchWithIdentifier:selectedPatch.deIdentifierValue];
    if (found.type == DEPatchTypeNormal) {
      continue;
    }
    if (DELayer *layer = [currentContainer.layerHierarchy find:found.identifier]) {
      [layers addObject:layer];
    }
  }
  _layersToPrint = [layers copy];
  [self _updatePatchModelsByIdentifierMap];
}

- (void)_updatePatchModelsByIdentifierMap
{
  DEPatchContainer *currentContainer = self.editorViewController.currentContainer;
  for (DELayer *layer : _layersToPrint) {
    DEPatchInstance *m = [currentContainer findPatchWithIdentifier:layer.identifier];
    if (m) {
      _patchModelsByIdentifier.insert(std::make_pair(m.identifier, m));
    }
  }
}

- (DDebugCommandAction)tickWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  if (_terminate) {
    return DDebugCommandActionTerminate;
  }

  // Throttle updates so we can watch recursive hierarchies somewhat efficiently
  const NSTimeInterval timeInterval = [NSDate timeIntervalSinceReferenceDate];
  if (timeInterval - _lastUpdateInterval < kDEDebugWatchCommandUpdateInterval) {
    return DDebugCommandActionContinue;
  }
  _lastUpdateInterval = timeInterval;

  [output clearScreen];

  if (!_focus) {
    [self _updateRootFromObservedLayer];
  }

  for (DELayer *layer : _layersToPrint) {
    [self _printInfoForHierarchy:layer modelController:self.editorViewController.modelController output:output];
  }

  return DDebugCommandActionContinue;
}

- (void)_printInfoForHierarchy:(DELayer *)layerHierarchy
               modelController:(DEModelController *)modelController
                        output:(id<DDebugConsoleOutput>)output
{
  const auto &it = _patchModelsByIdentifier.find(layerHierarchy.identifier);
  if (it == _patchModelsByIdentifier.end()) {
    [output writeError:@"Couldn't find patch %llu", layerHierarchy.identifier];
    return;
  }
  DEPatchInstance *layer = it->second;
  [output writeWarning:@"%@ (%llu)", layer.name, layer.identifier];
  DEPortValuesManager *valuesManager = modelController.portValuesManager;
  for (DEPortModel *port in layer.inputs) {
    DEValue *setValue = [valuesManager readValueForPort:port ofPatch:layer];
    DEValue *compareValue;
    if (_compare) {
      compareValue = valuesManager.portValues[@(port.identifier)];
    }
    if (setValue && setValue != port.defaultValue) {
      [output writeInfo:@" -> %@ (%llu): %@", port.name, port.identifier, setValue];
      if (_compare && ![setValue isEqualToDEValue:compareValue]) {
        [output writeError:@" ~> Values don't match: %@", compareValue];
      }
    } else if (_verbose) {
      [output writeCommand:@" -> %@ (%llu): DEFAULT", port.name, port.identifier];
    }
  }
}

@end
