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

#import <XCTest/XCTest.h>

#import <EditorLib/DEEditorFocus+Constructors.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorTestInfra/DEInsertionModel+TestUtils.h>
#import <EditorTestInfra/DEPatchLibrary+TestUtils.h>
#import <EditorTestInfra/DEPatchModel+TestUtils.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTUtils.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchModel+Utils.h>

using namespace diamond::engine;

@interface DEInsertionModel_MutationTests : XCTestCase
@end

@implementation DEInsertionModel_MutationTests {
  DEPatchLibrary *_patchLibrary;
}

- (void)setUp
{
  [super setUp];
  _patchLibrary = [DEPatchLibrary readOnlyTestPatchLibrary];
}

#pragma mark - -[DEInsertionModel (Mutations) insertCanavsLayerFromLibrary:asChildOf:]

- (void)test_ItInsertsANewPatchIntoAnIntermediateGroup
{
  DERoot *const before = DTComposition(100)
                           .child(DTGroup(1000).child(DTRectangle(5000)))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEPatchInstance *adding = [DEPatchInstance modelWithIdentifier:5001
                                                         builtin:7000 /* RECTANGLE */
                                                       prototype:@"builtin.layer.rectangle"
                                              componentReference:[DComponentReference emptyBecauseNotAComponent]
                                                            type:DEPatchTypeLayer
                                                            name:@"New Rect"
                                                          inputs:@[]
                                                         outputs:@[]
                                                      patchGraph:[DEPatchGraph empty]
                                                  layerHierarchy:nil
                                                      editorData:nil
                                             replaceableBuiltins:nil
                                                isPatchEphemeral:NO];

  DELayer *parent = [before.layerHierarchy find:1000];

  DERoot *const expected = DTComposition(100)
                             .child(DTGroup(1000).child(DTRectangle(5001)).child(DTRectangle(5000)))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DEInsertionModel *newInertionModel =
    [[DEInsertionModel modelWithPatch:before] insertLayerInstanceFromLibrary:{.instance = adding}
                                                                   asChildOf:parent
                                                                  mainLookup:nil];

  XCTAssertNotNil(newInertionModel);
  DEAssertEqualLayerHierarchies(newInertionModel.patch.layerHierarchy, expected.layerHierarchy);
}

#pragma mark - -[DEInsertionModel (Mutations) insertLayerInstanceFromLibrary:asChildOf:atIndex]

- (void)test_ItInsertsANewPatchIntoAnIntermediateGroupAtAGivenIndex
{
  DERoot *const before = DTComposition(100)
                           .child(DTGroup(1000).child(DTRectangle(5000)))
                           .child(DTRectangle(6000))
                           .buildCompositionAndValues(_patchLibrary)
                           .composition.root;

  DEPatchInstance *adding = [DEPatchInstance modelWithIdentifier:5001
                                                         builtin:7000 /* RECTANGLE */
                                                       prototype:@"builtin.layer.rectangle"
                                              componentReference:[DComponentReference emptyBecauseNotAComponent]
                                                            type:DEPatchTypeLayer
                                                            name:@"New Rect"
                                                          inputs:@[]
                                                         outputs:@[]
                                                      patchGraph:[DEPatchGraph empty]
                                                  layerHierarchy:nil
                                                      editorData:nil
                                             replaceableBuiltins:nil
                                                isPatchEphemeral:NO];

  DERoot *const expected = DTComposition(100)
                             .child(DTGroup(1000).child(DTRectangle(5000)).child(DTRectangle(5001)))
                             .child(DTRectangle(6000))
                             .buildCompositionAndValues(_patchLibrary)
                             .composition.root;

  DELayer *parent = [before.layerHierarchy find:1000];
  DEInsertionModel *insertionModel =
    [[DEInsertionModel modelWithPatch:before] insertionModelWithFocus:[DEEditorFocus layerPatch:6000]];
  DEInsertionModel *newInsertionModel = [insertionModel insertLayerInstanceFromLibrary:{.instance = adding}
                                                                             asChildOf:parent
                                                                               atIndex:1
                                                                            mainLookup:nil];

  XCTAssertNotNil(newInsertionModel);
  DEAssertEqualLayerHierarchies(newInsertionModel.patch.layerHierarchy, expected.layerHierarchy);
}

#pragma mark - -[DEInsertionModel (Mutations) modelByUpdatingEditorDataWithBlock:]

static DEInsertionModel *_updatingEditorDataWithBlockInsertionModel(void)
{
  return [DEInsertionModel modelWithPatch:[DERoot rootWithIdentifier:DEIdentifierInvalid
                                                          patchGraph:nil
                                                      layerHierarchy:nil]];
}

- (void)test_updatingEditorDataWithBlockChangesModelWhenEditorDataChanged
{
  DEInsertionModel *imBefore = _updatingEditorDataWithBlockInsertionModel();
  DEPatchEditorData *editorDataAfter = [imBefore.patch.editorData withExpandedLayerGroups:[NSSet setWithObject:@0]];
  DEInsertionModel *imAfter =
    [imBefore modelByUpdatingEditorDataWithBlock:^DEPatchEditorData *(DEPatchEditorData *editorData) {
      XCTAssertEqualObjects(imBefore.patch.editorData, editorData, @"Expected to be passed current editor data.");
      return editorDataAfter;
    }];

  XCTAssertNotEqualObjects(imBefore.patch.editorData, imAfter.patch.editorData, @"Expected editor data to be changed.");
  XCTAssertEqualObjects(
    imAfter.patch.editorData, editorDataAfter, @"Expected editor data to be changed to returned result.");
}

- (void)test_updatingEditorDataWithBlockDoesNotChangeModelWhenEditorDataUnchanged
{
  DEInsertionModel *imBefore = _updatingEditorDataWithBlockInsertionModel();
  DEInsertionModel *imAfter =
    [imBefore modelByUpdatingEditorDataWithBlock:^DEPatchEditorData *(DEPatchEditorData *editorData) {
      XCTAssertEqualObjects(imBefore.patch.editorData, editorData, @"Expected to be passed current editor data.");
      return editorData;
    }];

  XCTAssertEqual(imBefore, imAfter, @"Expected model to be unchanged, same object.");
}

- (void)test_insertsSplitterWithCustomNameBasedOnSourcePort
{
  const ID kInteractionPatchID = 1000;
  const ID kAdditionPatchID = 2000;
  const ID kNamedSplitterPatchID = 3000;

  DERoot *const root =
    DTComposition(100)
      .child(DTBuiltinPatch(
        Type::FLOAT, "Interaction", diamond::fromNSString(DEPatchPrototypeInteraction), kInteractionPatchID))
      .child(DTBuiltinPatch(Type::FLOAT, "Plus", diamond::fromNSString(DEPatchPrototypeAdd), kAdditionPatchID))
      .child(DTSplitter(Type::FLOAT, "Fancy Name", kNamedSplitterPatchID))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;
  DEInsertionModel *rootModel = [DEInsertionModel modelWithPatch:root];

  DELibraryInstance splitterModel = [_patchLibrary defaultNewInstanceForPrototype:DEPatchPrototypeSplitter];

  DEPortModel *connectedToPort = nil;
  DEInsertionModel *im = nil;

  {
    // Not connected to any port
    connectedToPort = nil;
    im = [rootModel insertPatchFromLibrary:splitterModel
                                   patchLibrary:nil
                        connectedToExistingPort:connectedToPort
                     connectedToInsertedPortTag:nil
      preventInsertionBetweenExistingConnection:NO
                           baseStaticPortValues:nil
                         wirelessBroadcastState:nil
                                parentHierarchy:nil
                                          focus:nil
                                 mutationSource:DEMutationSourceUnknown
                                     mainLookup:nil];

    DEPatchInstance *splitter = [im.patch findPatchWithIdentifier:splitterModel.instance.identifier];
    XCTAssertEqualObjects(
      splitter.name, splitterModel.instance.name, @"Unconnected splitter should have default name.");
  }

  {
    // Connected to input port with name
    connectedToPort = [rootModel.patch findPatchWithIdentifier:kInteractionPatchID].inputs.firstObject;
    XCTAssertTrue(connectedToPort.name.length, @"Example connected to input port does not have name.");
    im = [rootModel insertPatchFromLibrary:splitterModel
                                   patchLibrary:nil
                        connectedToExistingPort:connectedToPort
                     connectedToInsertedPortTag:nil
      preventInsertionBetweenExistingConnection:NO
                           baseStaticPortValues:nil
                         wirelessBroadcastState:nil
                                parentHierarchy:nil
                                          focus:nil
                                 mutationSource:DEMutationSourceUnknown
                                     mainLookup:nil];

    DEPatchInstance *splitter = [im.patch findPatchWithIdentifier:splitterModel.instance.identifier];
    XCTAssertEqualObjects(
      splitter.name, connectedToPort.name, @"Splitter connected to input with name should have input name.");
  }

  {
    // Connected to input port without name
    connectedToPort = [rootModel.patch findPatchWithIdentifier:kAdditionPatchID].inputs.firstObject;
    XCTAssertFalse(connectedToPort.name.length, @"Example connected to input port has name.");
    im = [rootModel insertPatchFromLibrary:splitterModel
                                   patchLibrary:nil
                        connectedToExistingPort:connectedToPort
                     connectedToInsertedPortTag:nil
      preventInsertionBetweenExistingConnection:NO
                           baseStaticPortValues:nil
                         wirelessBroadcastState:nil
                                parentHierarchy:nil
                                          focus:nil
                                 mutationSource:DEMutationSourceUnknown
                                     mainLookup:nil];

    DEPatchInstance *splitter = [im.patch findPatchWithIdentifier:splitterModel.instance.identifier];
    XCTAssertEqualObjects(splitter.name,
                          splitterModel.instance.name,
                          @"Splitter connected to input without name should have default name.");
  }

  {
    // Connected to input port on named splitter
    DEPatchInstance *namedSplitter = [rootModel.patch findPatchWithIdentifier:kNamedSplitterPatchID];
    connectedToPort = namedSplitter.inputs.firstObject;
    XCTAssertFalse(connectedToPort.name.length, @"Example connected to input port has name.");
    im = [rootModel insertPatchFromLibrary:splitterModel
                                   patchLibrary:nil
                        connectedToExistingPort:connectedToPort
                     connectedToInsertedPortTag:nil
      preventInsertionBetweenExistingConnection:NO
                           baseStaticPortValues:nil
                         wirelessBroadcastState:nil
                                parentHierarchy:nil
                                          focus:nil
                                 mutationSource:DEMutationSourceUnknown
                                     mainLookup:nil];

    DEPatchInstance *splitter = [im.patch findPatchWithIdentifier:splitterModel.instance.identifier];
    XCTAssertEqualObjects(
      splitter.name, namedSplitter.name, @"Splitter connected to input on named splitter should take name.");
  }

  {
    // Connected to output port with name
    connectedToPort = [rootModel.patch findPatchWithIdentifier:kInteractionPatchID].outputs.firstObject;
    XCTAssertTrue(connectedToPort.name.length, @"Example connected to output port does not have name.");
    im = [rootModel insertPatchFromLibrary:splitterModel
                                   patchLibrary:nil
                        connectedToExistingPort:connectedToPort
                     connectedToInsertedPortTag:nil
      preventInsertionBetweenExistingConnection:NO
                           baseStaticPortValues:nil
                         wirelessBroadcastState:nil
                                parentHierarchy:nil
                                          focus:nil
                                 mutationSource:DEMutationSourceUnknown
                                     mainLookup:nil];

    DEPatchInstance *splitter = [im.patch findPatchWithIdentifier:splitterModel.instance.identifier];
    XCTAssertEqualObjects(
      splitter.name, connectedToPort.name, @"Splitter connected to output with name should have input name.");
  }

  {
    // Connected to output port without name
    connectedToPort = [rootModel.patch findPatchWithIdentifier:kAdditionPatchID].outputs.firstObject;
    XCTAssertFalse(connectedToPort.name.length, @"Example connected to output port has name.");
    im = [rootModel insertPatchFromLibrary:splitterModel
                                   patchLibrary:nil
                        connectedToExistingPort:connectedToPort
                     connectedToInsertedPortTag:nil
      preventInsertionBetweenExistingConnection:NO
                           baseStaticPortValues:nil
                         wirelessBroadcastState:nil
                                parentHierarchy:nil
                                          focus:nil
                                 mutationSource:DEMutationSourceUnknown
                                     mainLookup:nil];

    DEPatchInstance *splitter = [im.patch findPatchWithIdentifier:splitterModel.instance.identifier];
    XCTAssertEqualObjects(splitter.name,
                          splitterModel.instance.name,
                          @"Splitter connected to output without name should have default name.");
  }

  {
    // Connected to input port on named splitter
    DEPatchInstance *namedSplitter = [rootModel.patch findPatchWithIdentifier:kNamedSplitterPatchID];
    connectedToPort = namedSplitter.outputs.firstObject;
    XCTAssertFalse(connectedToPort.name.length, @"Example connected to output port has name.");
    im = [rootModel insertPatchFromLibrary:splitterModel
                                   patchLibrary:nil
                        connectedToExistingPort:connectedToPort
                     connectedToInsertedPortTag:nil
      preventInsertionBetweenExistingConnection:NO
                           baseStaticPortValues:nil
                         wirelessBroadcastState:nil
                                parentHierarchy:nil
                                          focus:nil
                                 mutationSource:DEMutationSourceUnknown
                                     mainLookup:nil];

    DEPatchInstance *splitter = [im.patch findPatchWithIdentifier:splitterModel.instance.identifier];
    XCTAssertEqualObjects(
      splitter.name, namedSplitter.name, @"Splitter connected to output on named splitter should take name.");
  }
}

@end
