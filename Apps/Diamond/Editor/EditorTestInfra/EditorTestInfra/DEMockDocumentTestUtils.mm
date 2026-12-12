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

#import "DEMockDocumentTestUtils.h"

#import <EditorLib/DEEditorConnectionManager.h>
#import <EditorLib/DEEditorCreateBindingIntent.h>
#import <EditorLib/DEPortValuesManager.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DECommonPorts.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortBindingReadWriteInfo.h>
#import <Model/DEPortBindingsState.h>
#import <Model/DEPortModel.h>

#import "DEPatchLibrary+TestUtils.h"
#import "DTComposition.h"

@implementation DEMockDocumentTestUtils

- (instancetype)initWithPatchLibrary:(DEPatchLibrary *)patchLibrary
                   connectionManager:(DEEditorConnectionManager *)connectionManager
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _patchLibrary = patchLibrary;
  _connectionManager = connectionManager;

  return self;
}

- (DEMockDocumentInfo)fromComposition:(DEComposition *)composition
{
  return (DEMockDocumentInfo) {
    .composition = composition,
    .currentContainer = composition.root,
    .bindingsState = [DEPortBindingsState bindingsStateForCurrentContainer:composition.root
                                                              canvasStates:composition.canvasStates
                                                          oldBindingsState:nil],
    .firstSublayer = composition.root.patchGraph.patches.firstObject,
  };
}

- (DEMockDocumentInfo)simplePatchModelWithNonBoundLayer
{
  DEComposition *comp = DTComposition()
                          .child(DTRectangle(1000).size(DTSize(100, 100)))
                          .buildCompositionAndValues(self.patchLibrary)
                          .composition;

  return [self fromComposition:comp];
}

- (DEMockDocumentInfo)simplePatchModelWithPortBound:(DEIdentifier)tag
{
  return [self simplePatchModelWithPortBound:tag component:NSNotFound /* Whole port */];
}

- (DEMockDocumentInfo)simplePatchModelWithPortBound:(DEIdentifier)tag component:(NSUInteger)component
{
  DEComposition *comp = DTComposition()
                          .child(DTRectangle(1000).size(DTSize(100, 100)))
                          .buildCompositionAndValues(self.patchLibrary)
                          .composition;

  DEMockDocumentInfo info = [self fromComposition:comp];

  // Add a binding!
  DERoot *current = comp.root;
  DEPortModel *layerPort = [current.patchGraph.patches.firstObject findInputPortWithTag:tag];
  DEInsertionModel *im = [DEInsertionModel modelWithPatch:current];
  DEEditorCreateBindingIntent *intent =
    [DEEditorCreateBindingIntent intentWithLayerPort:layerPort
                                               patch:current.patchGraph.patches.firstObject
                                           component:component
                                   portBindingsState:info.bindingsState
                               currentInsertionModel:im
                                         canvasState:nil];

  im = [_connectionManager createBindingWithIntent:intent position:CGPointZero patchLibrary:_patchLibrary];
  return [self fromComposition:[DEComposition compositionWithRoot:im.patch]];
}

@end
