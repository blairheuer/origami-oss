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

#import "DEEditableComponentWrapper.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEInsertionModel+LocalComponents.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEPatchContainer+ComponentMutations.h>
#import <EditorModel/DEInsertionModel.h>
#import <Model/DEBuiltinInstance+Creation.h>
#import <Model/DEComposition.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEConnectionModel+Utils.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel+Mutations.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>
#import <Utils/NSArray+DAdditions.h>

@implementation DEEditableComponentWrapper {
  DEComponent *_component;
  NSArray<DEPortModel *> *_visibleInputs;
  NSArray<DEPortModel *> *_hiddenInputs;
  NSArray<DEPortModel *> *_visibleOutputs;
  NSArray<DEPortModel *> *_hiddenOutputs;
  DEInsertionModel *_insertionModel;
}

- (instancetype)initWithWithComponent:(DEComponent *)component
                 customInsertionModel:(nullable DEInsertionModel *)insertionModel
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _component = component;
  if (insertionModel) {
    _insertionModel = insertionModel;
  } else {
    // If no custom insertion model is provided use the default:
    _insertionModel = [DEInsertionModel modelWithPatch:_component values:@{}];
  }
  return self;
}

- (void)_filterInputs
{
  NSDictionary<NSNumber *, NSArray<DEPortModel *> *> *groupedInputs =
    [_component.inputs groupBy:^id _Nullable(DEPortModel *_Nonnull port) {
      return @(port.editorData.hidden);
    }];

  _visibleInputs = groupedInputs[@0] ?: @[];
  _hiddenInputs = groupedInputs[@1] ?: @[];
}

- (void)_filterOutputs
{
  NSDictionary<NSNumber *, NSArray<DEPortModel *> *> *groupedInputs =
    [_component.outputs groupBy:^id _Nullable(DEPortModel *_Nonnull port) {
      return @(port.editorData.hidden);
    }];

  _visibleOutputs = groupedInputs[@0] ?: @[];
  _hiddenOutputs = groupedInputs[@1] ?: @[];
}

- (NSArray<DEPortModel *> *)visibleInputs
{
  if (_visibleInputs == nil) {
    [self _filterInputs];
  }

  return _visibleInputs;
}

- (NSArray<DEPortModel *> *)visibleOutputs
{
  if (_visibleOutputs == nil) {
    [self _filterOutputs];
  }

  return _visibleOutputs;
}

- (NSString *)name
{
  return _component.name;
}

- (DEPatchEditorData *)editorData
{
  return _component.editorData;
}

- (DEIdentifier)identifier
{
  return _component.identifier;
}

- (BOOL)isVirtualLayer
{
  return _component.isVirtualLayer;
}

- (BOOL)isLayer
{
  return _component.isLayer;
}

- (instancetype)modelWithVisibleInputs:(NSArray<DEPortModel *> *)inputs
{
  // We need to preserve the hidden inputs.
  return [[DEEditableComponentWrapper alloc]
    initWithWithComponent:[_component modelWithInputs:[inputs arrayByAddingObjectsFromArray:_hiddenInputs]]
     customInsertionModel:nil];
}

- (instancetype)modelWithVisibleOutputs:(NSArray<DEPortModel *> *)outputs
{
  // We need to preserve the hidden outputs.
  return [[DEEditableComponentWrapper alloc]
    initWithWithComponent:[_component modelWithOutputs:[outputs arrayByAddingObjectsFromArray:_hiddenOutputs]]
     customInsertionModel:nil];
}

- (instancetype)modelByApplyingEditorData:(DEPatchEditorData *)editorData
{
  return [[DEEditableComponentWrapper alloc] initWithWithComponent:[_component modelByApplyingEditorData:editorData]
                                              customInsertionModel:nil];
}

- (instancetype)modelByChangingName:(NSString *)name composition:(DEComposition *)composition
{
  auto im = [DEInsertionModel renameLocalComponent:_component inComposition:composition withName:name];

  if (!im) {
    return self;
  }

  auto updatedMainComponent = im.changedComponents[_component.prototype];
  if (!updatedMainComponent) {
    return self;
  }

  return [[DEEditableComponentWrapper alloc] initWithWithComponent:updatedMainComponent customInsertionModel:im];
}

- (DEInsertionModel *)insertionModelFromCurrentComponent
{
  DEReportMustFixIfNil(_insertionModel, @"Insertion Model should not be nil. Check that you are not missusing the API");
  return _insertionModel;
}

- (instancetype)modelByAddingComponentPort:(DEPortModel *)port atPosition:(CGPoint)insertPosition isInput:(BOOL)isInput
{
  return [[DEEditableComponentWrapper alloc] initWithWithComponent:[_component modelByAddingComponentPort:port
                                                                                               atPosition:insertPosition
                                                                                                  isInput:isInput
                                                                                   componentPublishedPort:nil
                                                                                   publishedSplitterPatch:nil]
                                              customInsertionModel:nil];
}

- (instancetype)modelByAddingComponentNewOutputAtPosition:(CGPoint)insertPosition
{
  DEPortModel *output = [[DEPortModel alloc] initWithName:nil
                                               identifier:DEIdentifierCreate()
                                                      tag:DEIdentifierCreate()
                                                 typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT
                                                                               subtype:{DEValueSubtypeFloat::Generic}]
                                             defaultValue:[DEValue valueWithFloat:0.]
                                               editorData:[DEPortEditorData defaultEditorData]
                                             loopBehavior:DEPortLoopBehavior::Default
                                            virtualPortID:DEIdentifierInvalid];

  output = [output modelWithDefaultOutputNameIfBlank];
  return [self modelByAddingComponentPort:output atPosition:insertPosition isInput:NO];
}

- (instancetype)syncBindingPatch:(DEPortModel *)newPort
{
  // Make sure that the corresponding binding patch is in sync
  DEPatchInstance *oldBindingPatch = [_component publishedPortPatchForPortModel:newPort];
  DEPatchInstance *newBindingPatch = oldBindingPatch;
  newBindingPatch = [newBindingPatch modelByChangingName:newPort.name];
  newBindingPatch = [newBindingPatch modelByTransformingPorts:^id(DEPortModel *pm, BOOL bindingPortIsInput) {
    // NOTE: This will update the input and output on the binding patch, if you need to
    // modify something only on just one of them, then use the boolean flag.

    // Update type and default
    pm = [pm modelWithTypeInfo:newPort.typeInfo];
    pm = [pm modelWithDefaultValue:newPort.defaultValue];

    // Pass along enum values, in case used
    DEPortEditorData *ed = pm.editorData ?: [DEPortEditorData defaultEditorData];
    ed = [ed withEnumOptions:newPort.editorData.enumOptions];
    pm = [pm modelByApplyingEditorData:ed];

    return pm;
  }];

  return [[DEEditableComponentWrapper alloc] initWithWithComponent:[_component modelByReplacingPatch:oldBindingPatch
                                                                                           withPatch:newBindingPatch]
                                              customInsertionModel:nil];
}

- (instancetype)modelByDeletingPortAndPublishedPatch:(DEPortModel *)portModel
{
  DEComponent *componentPatch = _component;
  __block BOOL isInput = NO;
  componentPatch = [componentPatch modelWithInputs:[componentPatch.inputs filter:^BOOL(DEPortModel *obj) {
                                     if (([obj isEqual:portModel])) {
                                       isInput = YES;
                                       return NO;
                                     }
                                     return YES;
                                   }]];

  componentPatch = [componentPatch modelWithOutputs:[componentPatch.outputs filter:^BOOL(DEPortModel *obj) {
                                     return !([obj isEqual:portModel]);
                                   }]];

  // Make sure to remove the published patch as well
  DEPatchInstance *portSplitterPatch = [_component publishedPortPatchForPortModel:portModel];
  if (!portSplitterPatch) {
    return [[DEEditableComponentWrapper alloc] initWithWithComponent:componentPatch customInsertionModel:nil];
  }

  if (isInput) {
    /**
                +----------------+        +--------------+
                |                | Output | Patch Inside |
     Deleted    |    Published   | port   | Component    |
     Input----> |    Splitter    +------->+ (Possibly    |
     Port       |    Patch       |        |  Combiner)   |
                |                |        |              |
                +----------------+        +--------------+

     */
    DEPortModel *outputPort = portSplitterPatch.outputs.lastObject;
    NSArray<DEConnectionModel *> *foundConnections =
      [componentPatch findConnectionsFromOutputPort:outputPort.identifier];
    for (DEConnectionModel *conn in foundConnections) {
      // Here we are trying to find the patch that is connected to the splitter patch output port.
      // If the connecting patch is a layer binding or combiner than we also want to delete it when the input port is deleted
      // So we don't have hanging patches
      DEPatchInstance *toPatch = [componentPatch findPatchWithIdentifier:conn.toPatch];
      if (toPatch.isLayerBindingOrCombiner) {
        componentPatch = [componentPatch modelByDeletingPatchesWithIdentifiers:@[ @(toPatch.identifier) ]];
      }
    }
  }

  return [[DEEditableComponentWrapper alloc]
    initWithWithComponent:[componentPatch modelByDeletingPatchesWithIdentifiers:@[ @(portSplitterPatch.identifier) ]]
     customInsertionModel:nil];
}

@end
