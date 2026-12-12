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

#import "DEInsertionModel+BindingMutations.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEEditorFocus+Constructors.h>
#import <EditorLib/DEEditorFocus+Mutations.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <Log/DLog.h>
#import <Model/DEBuiltinInstance+Creation.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEConnectionModel+Utils.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel+Mutations.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue+Dependency.h>
#import <Utils/NSArray+DAdditions.h>

#import "DEInsertionModel+Mutations.h"
#import "DEPatchLibrary.h"

@implementation DEInsertionModel (BindingMutations)

- (DEInsertionModel *)addBindingForLayerPort:(DEPortModel *)layerPort
                                  layerPatch:(DEPatchInstance *)layerPatch
                              insertionPoint:(CGPoint)insertionPoint
                                   portValue:(DEValue *)portValue
                                patchLibrary:(DEPatchLibrary *)patchLibrary
                                bindingModel:(DEPortBindingModel *)bindingModel
                        connectBindingToPort:(DEIdentifier)port
                                       patch:(DEIdentifier)patch
                                 canvasState:(DECanvasStateModel *)stateModel
                           focusBindingPatch:(BOOL)focusBindingPatch
{
  // First check if something is already bound to this port
  if ([bindingModel isBoundToEntirePortOrComponent]) {
    DEReportMustFix(@"Should not create a binding for a binding that already exists!");
    return self;
  }

  DEInsertionModel *insert = self;
  DEPatchContainer *currentContainer = insert.patch;
  NSMutableDictionary *valuesToAdd = [NSMutableDictionary dictionary];

  // Get the actual binding patch from our binding provider protocol
  DEBuiltinInstance *bindingPatch = [DEBuiltinInstance bindingPatchModelBasedOffPort:layerPort
                                                                          vectorPort:nil
                                                                        onLayerPatch:layerPatch
                                                                           component:NSNotFound
                                                                            position:insertionPoint];

  if (!bindingPatch) {
    DEReportMustFix(@"Failed to get a valid binding patch. This is probably a bug!");
    return self;
  }

  // Insert our binding into the model
  currentContainer = [currentContainer modelByAddingPatch:bindingPatch];

  // See if we need to connect this binding patch to something
  if (port != DEIdentifierInvalid && patch != DEIdentifierInvalid) {
    DEConnectionModel *toBindingConnection =
      [DEConnectionModel modelWithFromPortIdentifier:port
                                   ofPatchIdentifier:patch
                                    toPortIdentifier:[bindingPatch valuePortForBindingPatchOrCombiner].identifier
                                   ofPatchIdentifier:bindingPatch.identifier];
    if (toBindingConnection) {
      currentContainer = [currentContainer modelByAddingConnection:toBindingConnection];
    }
  }

  portValue = [portValue valueByResolvingDependenciesOnType:layerPort.typeInfo];

  // Set the current layer value on our binding
  DEPortModel *bindingPatchValuePort = [bindingPatch valuePortForBindingPatchOrCombiner];
  valuesToAdd[@(bindingPatchValuePort.identifier)] = portValue;

  // Connect the binding to our layer port
  DEConnectionModel *bindingToLayer =
    [DEConnectionModel modelWithFromPortIdentifier:bindingPatch.outputs.firstObject.identifier
                                 ofPatchIdentifier:bindingPatch.identifier
                                  toPortIdentifier:layerPort.identifier
                                 ofPatchIdentifier:layerPatch.identifier];
  currentContainer = [currentContainer modelByAddingConnection:bindingToLayer];

  // Update the current container
  insert = [insert insertionModelWithPatch:currentContainer];

  // Add our new values
  NSMutableDictionary *mutableValues = [(insert.values ?: @{}) mutableCopy];
  [mutableValues addEntriesFromDictionary:valuesToAdd];
  insert = [insert insertionModelWithValues:mutableValues];

  if (focusBindingPatch) {
    insert = [insert insertionModelWithFocus:[DEEditorFocus graphPatch:bindingPatch.identifier]];
  }

  return insert;
}

- (DEInsertionModel *)addVecBindingForLayerPort:(DEPortModel *)layerPort
                                      component:(NSUInteger)component
                                     layerPatch:(DEPatchInstance *)layerPatch
                                 insertionPoint:(CGPoint)insertionPoint
                                 componentValue:(DEValue *)componentValue
                                      portValue:(DEValue *)portValue
                                   patchLibrary:(DEPatchLibrary *)patchLibrary
                                   bindingModel:(DEPortBindingModel *)bindingModel
                           connectBindingToPort:(DEIdentifier)port
                                          patch:(DEIdentifier)patch
                                    canvasState:(DECanvasStateModel *)stateModel
                              focusBindingPatch:(BOOL)focusBindingPatch
{
  // First check if something is already bound to this port
  if ([bindingModel componentBound:component]) {
    DEReportMustFix(@"Should not create a binding for a binding that already exists!");
    return self;
  }

  DEInsertionModel *insert = self;
  DEPatchContainer *currentContainer = insert.patch;
  NSMutableDictionary *valuesToAdd = [NSMutableDictionary dictionary];

  // Check if we already have a hidden vector patch to connect to
  DEPatchInstance *hiddenVectorPatch = bindingModel.hiddenVectorPatch;
  if (!hiddenVectorPatch) {
    // Find a prototype from our patch library for this hidden vector patch
    hiddenVectorPatch = [patchLibrary vectorPatchForValueType:layerPort.typeInfo.type
                                                      subtype:layerPort.typeInfo.subtype];
    if (!hiddenVectorPatch) {
      DEReportWarning(@"Failed to get a valid hiddenVector patch.");
      return self;
    }

    // Hide this patch
    hiddenVectorPatch = [hiddenVectorPatch modelByApplyingEditorData:[hiddenVectorPatch.editorData withHidden:YES]];

    // Make sure to insert the hidden patch as well
    currentContainer = [currentContainer modelByAddingPatch:hiddenVectorPatch];

    // We need to set the values for the other components here too
    for (NSUInteger i = 0; i < hiddenVectorPatch.inputs.count; i++) {
      if (i == component) {
        continue; // Will be connected so no point
      }
      valuesToAdd[@(hiddenVectorPatch.inputs[i].identifier)] =
        [portValue resolveDependencyForComponent:i onType:layerPort.typeInfo];
    }

    // Finally, let's connect this vector patch to our layer port
    DEConnectionModel *vectorToLayer =
      [DEConnectionModel modelWithFromPortIdentifier:hiddenVectorPatch.outputs.firstObject.identifier
                                   ofPatchIdentifier:hiddenVectorPatch.identifier
                                    toPortIdentifier:layerPort.identifier
                                   ofPatchIdentifier:layerPatch.identifier];
    currentContainer = [currentContainer modelByAddingConnection:vectorToLayer];
  }

  // Get a reference to the input port we will connect to on this vector patch
  DEPortModel *vectorInputPort = hiddenVectorPatch.inputs[component];

  // Get the actual binding patch from our binding provider protocol
  DEBuiltinInstance *bindingPatch = [DEBuiltinInstance bindingPatchModelBasedOffPort:layerPort
                                                                          vectorPort:vectorInputPort
                                                                        onLayerPatch:layerPatch
                                                                           component:component
                                                                            position:insertionPoint];
  if (!bindingPatch) {
    DEReportMustFix(@"Failed to get a valid binding patch. This is probably a bug!");
    return self;
  }

  // Make sure we mark our delete with on the vector patch to include this binding
  DEPatchEditorData *vectorEditorData = hiddenVectorPatch.editorData;
  vectorEditorData = [vectorEditorData
    withDeleteWith:[(vectorEditorData.deleteWith ?: [NSSet set]) setByAddingObject:@(bindingPatch.identifier)]];

  // Replace our hidden vector patch with the new one + editor data
  currentContainer =
    [currentContainer modelByReplacingPatch:hiddenVectorPatch
                                  withPatch:[hiddenVectorPatch modelByApplyingEditorData:vectorEditorData]];

  // Insert our binding into the model
  currentContainer = [currentContainer modelByAddingPatch:bindingPatch];

  // Set the current layer value on our binding
  DEPortModel *bindingPatchValuePort = [bindingPatch valuePortForBindingPatchOrCombiner];
  valuesToAdd[@(bindingPatchValuePort.identifier)] = componentValue;

  // Connect the binding to our vector patch
  DEConnectionModel *bindingToVector =
    [DEConnectionModel modelWithFromPortIdentifier:bindingPatch.outputs.firstObject.identifier
                                 ofPatchIdentifier:bindingPatch.identifier
                                  toPortIdentifier:vectorInputPort.identifier
                                 ofPatchIdentifier:hiddenVectorPatch.identifier];
  currentContainer = [currentContainer modelByAddingConnection:bindingToVector];

  // See if we need to connect this binding patch to something
  if (port != DEIdentifierInvalid && patch != DEIdentifierInvalid) {
    DEConnectionModel *toBindingConnection =
      [DEConnectionModel modelWithFromPortIdentifier:port
                                   ofPatchIdentifier:patch
                                    toPortIdentifier:[bindingPatch valuePortForBindingPatchOrCombiner].identifier
                                   ofPatchIdentifier:bindingPatch.identifier];
    if (toBindingConnection) {
      currentContainer = [currentContainer modelByAddingConnection:toBindingConnection];
    }
  }

  // Update the current container
  insert = [insert insertionModelWithPatch:currentContainer];

  // Add our new values
  NSMutableDictionary *mutableValues = [(insert.values ?: @{}) mutableCopy];
  [mutableValues addEntriesFromDictionary:valuesToAdd];
  insert = [insert insertionModelWithValues:mutableValues];

  if (focusBindingPatch) {
    insert = [insert insertionModelWithFocus:[DEEditorFocus graphPatch:bindingPatch.identifier]];
  }

  return insert;
}

- (DEInsertionModel *)replaceConnectionForPort:(DEIdentifier)portIdentifier
                                       onPatch:(DEIdentifier)patchIdentifier
                                     forTarget:(DEConnectionDraggingTarget *)target
                          previouslyBoundPatch:(DEPatchInstance *)bindingPatch
                       requestUserConfirmation:(BOOL)requestUserConfirmation
{
  DEInsertionModel * (^insertionModelWithReplacedConnection)() = ^DEInsertionModel * {
    DEInsertionModel *current = self;

    DEConnectionModel *connectionToRemove =
      [self.patch findConnectionToInputPort:bindingPatch.valuePortForBindingPatchOrCombiner.identifier];
    DECReportMustFixIfNil(connectionToRemove, @"Connection to remove should not be nil");

    current = [current insertionModelWithPatch:[current.patch modelByDeletingConnection:connectionToRemove]];

    DEConnectionModel *newConnection =
      [[DEConnectionModel alloc] initWithFromPort:portIdentifier
                                        fromPatch:patchIdentifier
                                           toPort:bindingPatch.valuePortForBindingPatchOrCombiner.identifier
                                          toPatch:bindingPatch.identifier];

    current = [current insertionModelWithPatch:[current.patch modelByAddingConnection:newConnection]];

    return current;
  };

  if (requestUserConfirmation) {
    NSAlert *replaceConnectionAlert = [NSAlert new];
    replaceConnectionAlert.alertStyle = NSAlertStyleWarning;
    replaceConnectionAlert.messageText = NSLocalizedString(@"Are you sure you want to replace the connection?", nil);
    [replaceConnectionAlert addButtonWithTitle:NSLocalizedString(@"OK", nil)];
    [replaceConnectionAlert addButtonWithTitle:NSLocalizedString(@"Cancel", nil)];

    const NSModalResponse response = [replaceConnectionAlert runModal];

    if (response == NSAlertFirstButtonReturn) {
      return insertionModelWithReplacedConnection();
    }
  } else {
    return insertionModelWithReplacedConnection();
  }

  return self;
}

@end
