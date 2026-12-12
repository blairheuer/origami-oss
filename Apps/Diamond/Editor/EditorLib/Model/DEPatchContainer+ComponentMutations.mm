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

#import "DEPatchContainer+ComponentMutations.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEBuiltinInstance+Creation.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEConnectionModel+Utils.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortBindingsState.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel+Mutations.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>
#import <Utils/NSArray+DAdditions.h>

@implementation DEPatchContainer (ComponentMutations)

// Check if input port tag is unique
// Input port tags are considered unique when non-zero and also other input ports in this patch doesn't have same tag
- (BOOL)isPortTagUnique:(DEIdentifier)tag isInput:(BOOL)isInput
{
  if (tag == DEIdentifierInvalid) {
    return NO;
  }

  NSArray<DEPortModel *> *ports = isInput ? self.inputs : self.outputs;
  return ![ports any:^BOOL(DEPortModel *port) {
    return (port.tag == tag);
  }];
}

- (instancetype)modelByAddingComponentPort:(DEPortModel *)port
                                atPosition:(CGPoint)insertPosition
                                   isInput:(BOOL)isInput
                    componentPublishedPort:(DEPortModel **_Nullable)componentPublishedPort
                    publishedSplitterPatch:(DEBuiltinInstance **_Nullable)splitterPatch
{
  DEPortModel *newPort = [port modelWithIdentifier:DEIdentifierCreate()];
  DEPatchContainer *patch = self;

  if (![patch isPortTagUnique:newPort.tag isInput:isInput]) {
    // Create unique port tag if it's already taken
    newPort = [newPort modelWithTag:DEIdentifierCreate()];
    DEReportMustFixIfNot([patch isPortTagUnique:newPort.tag isInput:isInput],
                         @"Not creating unique port tag, need to change to while loop instead");
  }

  DEBuiltinInstance *publishedSplitterPatch = nil;
  DEConnectionModel *connectionToPort = nil;
  if (isInput) {
    // Set the port to loop the component if there are no other
    // ports (e.g. this is the first port being added) or there is at least one other port that
    // loops the component (e.g. this component has opted into loops of loops already).

    const BOOL shouldLoopComponent =
      (patch.inputs.count == 0 || [patch.inputs any:^BOOL(DEPortModel *_Nonnull candidatePort) {
         return candidatePort.loopBehavior == DEPortLoopBehavior::InputLoop;
       }]);
    if (shouldLoopComponent) {
      newPort = [newPort modelWithLoopBehavior:DEPortLoopBehavior::InputLoop];
    }

    patch = [patch modelWithInputs:[patch.inputs arrayByAddingObject:newPort]];
    publishedSplitterPatch = [DEBuiltinInstance publishedInputPatchForPort:newPort position:insertPosition];
    connectionToPort = [DEConnectionModel modelWithFromPortIdentifier:newPort.identifier
                                                    ofPatchIdentifier:self.identifier
                                                     toPortIdentifier:publishedSplitterPatch.firstInputPortID
                                                    ofPatchIdentifier:publishedSplitterPatch.identifier];
  } else {
    patch = [patch modelWithOutputs:[patch.outputs arrayByAddingObject:newPort]];
    publishedSplitterPatch = [DEBuiltinInstance publishedOutputPatchForPort:newPort position:insertPosition];
    connectionToPort = [DEConnectionModel modelWithFromPortIdentifier:publishedSplitterPatch.firstOutputPortID
                                                    ofPatchIdentifier:publishedSplitterPatch.identifier
                                                     toPortIdentifier:newPort.identifier
                                                    ofPatchIdentifier:patch.identifier];
  }

  publishedSplitterPatch = [publishedSplitterPatch modelByChangingName:newPort.name];
  patch = [patch modelByAddingPatch:publishedSplitterPatch];

  if (componentPublishedPort) {
    *componentPublishedPort = [newPort copy];
  }

  if (splitterPatch) {
    *splitterPatch = [publishedSplitterPatch copy];
  }
  return [patch modelByAddingConnection:connectionToPort];
}

- (instancetype)modelByPublishingPort:(DEPortModel *)publishingPort
                      publishingPatch:(DEPatchInstance *)publishingPatch
                     defaultPortValue:(DEValue *)defaultPortValue
                    publishedPortName:(NSString *)publishedPortName
                     publishedPortTag:(DEIdentifier)publishedPortTag
                           atPosition:(CGPoint)insertPosition
                              isInput:(BOOL)isInput
               componentPublishedPort:(DEPortModel **_Nullable)componentPublishedPort
               publishedSplitterPatch:(DEBuiltinInstance **_Nullable)splitterPatch
{
  // Publish the port, creates a new port and creates a splitter connects the new port with the new splitter
  // if is an INPUT then: New Input Port (Published Port) -> Splitter -> nothing
  // if is an OUTPUT then: nothing -> Splitter -> New Output Port (Published Port)

  DEPortModel *prototypePort = [publishingPort modelWithTag:publishedPortTag];
  prototypePort = [prototypePort modelWithName:publishedPortName];
  prototypePort = [prototypePort modelWithDefaultValue:defaultPortValue];

  if (prototypePort.editorData.hiddenValue) {
    // We don't want to hide the value of newly published ports, even if they came from one which was hidden (like a splitter's output)
    prototypePort = [prototypePort modelByApplyingEditorData:[prototypePort.editorData withHiddenValue:NO]];
  }

  DEPatchContainer *patch = self;

  DEPatchInstance *splitter = nil;
  patch = [patch modelByAddingComponentPort:prototypePort
                                 atPosition:insertPosition
                                    isInput:isInput
                     componentPublishedPort:componentPublishedPort
                     publishedSplitterPatch:&splitter];

  if (splitterPatch) {
    *splitterPatch = [splitter copy];
  }

  if (isInput) {
    // If it's an input, it will create a connection from the splitter output to publish port,
    // so the published port values get passed to the publishing port
    // Splitter Output -> Publishing Port
    DEConnectionModel *connection = [DEConnectionModel modelWithFromPortIdentifier:splitter.firstOutputPortID
                                                                 ofPatchIdentifier:splitter.identifier
                                                                  toPortIdentifier:publishingPort.identifier
                                                                 ofPatchIdentifier:publishingPatch.identifier];
    patch = [patch modelByAddingConnection:connection];
  } else {
    // If it's an output, it will create a connection from the
    // to the port's patch that you are trying to expose to the component
    // Publishing Port -> Splitter Input
    DEConnectionModel *connection = [DEConnectionModel modelWithFromPortIdentifier:publishingPort.identifier
                                                                 ofPatchIdentifier:publishingPatch.identifier
                                                                  toPortIdentifier:splitter.firstInputPortID
                                                                 ofPatchIdentifier:splitter.identifier];
    patch = [patch modelByAddingConnection:connection];
  }

  return patch;
}

@end
