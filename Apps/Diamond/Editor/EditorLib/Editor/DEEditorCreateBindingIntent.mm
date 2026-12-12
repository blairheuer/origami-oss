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

#import "DEEditorCreateBindingIntent.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortBindingsState.h>
#import <Model/DEPortModel.h>

#import "DEInsertionModel+BindingMutations.h"
#import "DEPatchLibrary.h"

@implementation DEEditorCreateBindingIntent

+ (instancetype)intentWithLayerPort:(DEPortModel *)portModel
                              patch:(DEPatchInstance *)patch
                          component:(NSUInteger)component
                  portBindingsState:(DEPortBindingsState *)bindingsState
              currentInsertionModel:(DEInsertionModel *)currentInsertionModel
                        canvasState:(nullable DECanvasStateModel *)canvasState
{
  DEEditorCreateBindingIntent *intent = [[self alloc] init];
  if (!intent) {
    return nil;
  }

  intent->_portModel = portModel;
  intent->_patch = patch;
  intent->_component = component;
  intent->_bindingsState = bindingsState;
  intent->_currentInsertionModel = currentInsertionModel;
  intent->_canvasState = canvasState;

  intent->_connectToPort = DEIdentifierInvalid;
  intent->_connectToPatch = DEIdentifierInvalid;

  // Create the binding model
  intent->_bindingModel = [bindingsState bindingForLayerPort:portModel.identifier onPatch:patch.identifier];

  return intent;
}

- (BOOL)bindingAlreadyExists
{
  if (_bindingModel.isBoundToEntirePort) {
    return [_bindingsState binding:_bindingModel hasActiveValueForWholePortInCanvasState:_canvasState.stateID];
  } else {
    // Make sure to only check the component we are trying to bind to!
    return [_bindingsState binding:_bindingModel
        hasActiveValueForComponent:_component
                     inCanvasState:_canvasState.stateID];
  }
}

- (DEIdentifier)bindingPatchIdentifier
{
  // Find the binding patch based on the binding model and component.
  DEBuiltinInstance *bindingPatch = nil;

  // Return focus for the whole port binding
  if (_bindingModel.isBoundToEntirePort) {
    bindingPatch = [_bindingModel patchRepresentingBindingForEntirePort];
  } else if (_component != NSNotFound) {
    // Return focus for the bound component
    if ([_bindingModel componentBound:_component]) {
      bindingPatch = [_bindingModel patchRepresentingBindingForPortComponent:_component];
    }
  } else {
    // We aren't bound to the whole port but we don't know the component so just focus *something*
    for (NSUInteger i = 0; i < DEMaxComponentCount; i++) {
      if ([_bindingModel componentBound:i]) {
        bindingPatch = [_bindingModel patchRepresentingBindingForPortComponent:i];
        break;
      }
    }
  }

  if (bindingPatch != nil) {
    return bindingPatch.identifier;
  }

  // If we get here we still want to prevent our binding creation so just no-op but this is likely a bug at the callsite
  DEReportMustFix(@"Tried to get the binding patch identifier but we don't seem to be bound to anything.");
  return DEIdentifierInvalid;
}

@end
