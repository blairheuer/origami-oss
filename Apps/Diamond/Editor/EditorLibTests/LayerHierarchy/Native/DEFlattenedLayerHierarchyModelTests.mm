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

#import <unordered_map>

#import <OCMock/OCMock.h>
#import <XCTest/XCTest.h>

#import <EditorTestInfra/DEPatchModel+TestUtils.h>
#import <EditorTestInfra/DERealBuiltinTestCase.h>
#import <EditorTestInfra/DTComposition.h>
#import <LayerHierarchyLib/DEFlattenedLayerHierarchyModel.h>
#import <Model/DECommonPatches.h>
#import <Model/DEComposition.h>
#import <Model/DELayer.h>
#import <Model/DELayer+Mutations.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DELayerHierarchyDiff.h>
#import <Model/DELayerHierarchyEdit.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Search.h>

@interface DEFlattenedLayerHierarchyModelTests : DERealBuiltinTestCase
@end

@implementation DEFlattenedLayerHierarchyModelTests

#pragma mark - -[DEFlattenedLayerHierarchyModel initWithLayerHierarchyModel:patchMap:lockedLayers:]

- (void)test_withASingleNode_itCreatesASingleNodeFlattenedHierarchy
{
  DERoot *const original = DTComposition(123).buildCompositionAndValues(self.patchLibrary).composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  XCTAssertEqualObjects([original.layerHierarchy reversed], flattened.layerHierarchy);

  DEFlattenedLayerHierarchyLayer *root = flattened.layer;
  XCTAssertEqualObjects(@123, root.identifier);
  XCTAssertFalse(root.isMask);
  XCTAssertFalse(root.hasMask);
  XCTAssertNil(root.parent);
  XCTAssertNil(root.maskingLayer);
  XCTAssertEqualObjects(@[], root.sublayers);
  XCTAssertEqualObjects(@[], root.maskedLayers);
  XCTAssertFalse(root.isLocked);
}

- (void)test_withASingleSublayer_ItPutsTheChildAsASublayer
{
  DERoot *const original =
    DTComposition(1).child(DTRectangle(2)).buildCompositionAndValues(self.patchLibrary).composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  XCTAssertEqualObjects([original.layerHierarchy reversed], flattened.layerHierarchy);

  DEFlattenedLayerHierarchyLayer *root = flattened.layer;
  XCTAssertEqualObjects(@1, root.identifier);
  XCTAssertFalse(root.isMask);
  XCTAssertFalse(root.hasMask);
  XCTAssertNil(root.parent);
  XCTAssertNil(root.maskingLayer);
  XCTAssertEqual(1, root.sublayers.count);
  XCTAssertEqual(0, root.maskedLayers.count);
  XCTAssertFalse(root.isLocked);

  DEFlattenedLayerHierarchyLayer *layer = root.sublayers[0];
  XCTAssertEqualObjects(@2, layer.identifier);
  XCTAssertFalse(layer.isMask);
  XCTAssertFalse(layer.hasMask);
  XCTAssertEqual(root, layer.parent);
  XCTAssertNil(layer.maskingLayer);
  XCTAssertEqual(0, layer.sublayers.count);
  XCTAssertEqual(0, layer.maskedLayers.count);
  XCTAssertEqual([original findPatchWithIdentifier:2], layer.patch);
  XCTAssertFalse(layer.isLocked);
}

- (void)test_withASingleMaskedLayer_ItPutsMaskedLayerAsASublayerOfTheParent_BeforeTheActualSublayer
{
  DERoot *const original = DTComposition(1)
                             .child(DTRectangle(2).mask(DTRectangle(3)))
                             .buildCompositionAndValues(self.patchLibrary)
                             .composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  XCTAssertEqualObjects([original.layerHierarchy reversed], flattened.layerHierarchy);

  DEFlattenedLayerHierarchyLayer *root = flattened.layer;
  XCTAssertEqualObjects(@1, root.identifier);
  XCTAssertFalse(root.isMask);
  XCTAssertFalse(root.hasMask);
  XCTAssertNil(root.parent);
  XCTAssertNil(root.maskingLayer);
  XCTAssertEqual(2, root.sublayers.count);
  XCTAssertEqual(0, root.maskedLayers.count);
  XCTAssertFalse(root.isLocked);

  DEFlattenedLayerHierarchyLayer *layer = root.sublayers[0];
  XCTAssertEqualObjects(@3, layer.identifier);
  XCTAssertFalse(layer.isMask);
  XCTAssertTrue(layer.hasMask, @"The masked layer ends up in it's parents sublayers, at the beginning");
  XCTAssertEqual(root, layer.parent);
  XCTAssertEqual(root.sublayers[1],
                 layer.maskingLayer,
                 @"The layer that masks this layer is the parent in the original layer hierarchy");
  XCTAssertEqual(0, layer.sublayers.count);
  XCTAssertEqual(0, layer.maskedLayers.count);
  XCTAssertEqual([original findPatchWithIdentifier:3], layer.patch);
  XCTAssertFalse(layer.isLocked);

  layer = root.sublayers[1];
  XCTAssertEqualObjects(@2, layer.identifier);
  XCTAssertTrue(layer.isMask, @"This layer is acting as a mask. It has maskedLayers in the original layer hierarchy");
  XCTAssertFalse(layer.hasMask);
  XCTAssertEqual(root, layer.parent);
  XCTAssertNil(layer.maskingLayer);
  XCTAssertEqual(0, layer.sublayers.count);
  XCTAssertEqual(1, layer.maskedLayers.count);
  XCTAssertEqual(root.sublayers[0], layer.maskedLayers[0]);
  XCTAssertEqual([original findPatchWithIdentifier:2], layer.patch);
  XCTAssertFalse(layer.isLocked);
}

- (void)test_withAMaskedLayerThatHasAMaskedLayer_ItDiscardsTheNestedMaskedLayer
{
  // This behavior is currently being discussed here:
  DERoot *const original = DTComposition(1)
                             .child(DTRectangle(4).mask(DTRectangle(2).mask(DTRectangle(3))))
                             .buildCompositionAndValues(self.patchLibrary)
                             .composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  XCTAssertEqualObjects([original.layerHierarchy reversed], flattened.layerHierarchy);

  DEFlattenedLayerHierarchyLayer *root = flattened.layer;
  XCTAssertEqualObjects(@1, root.identifier);
  XCTAssertFalse(root.isMask);
  XCTAssertFalse(root.hasMask);
  XCTAssertNil(root.parent);
  XCTAssertNil(root.maskingLayer);
  XCTAssertEqual(2, root.sublayers.count);
  XCTAssertEqual(0, root.maskedLayers.count);
  XCTAssertFalse(root.isLocked);

  DEFlattenedLayerHierarchyLayer *layer = root.sublayers[0];
  XCTAssertEqualObjects(@2, layer.identifier);
  XCTAssertFalse(layer.isMask);
  XCTAssertTrue(layer.hasMask, @"The masked layer ends up in it's parents sublayers, at the beginning");
  XCTAssertEqual(root, layer.parent);
  XCTAssertEqual(root.sublayers[1],
                 layer.maskingLayer,
                 @"The layer that masks this layer is the parent in the original layer hierarchy");
  XCTAssertEqual(0, layer.sublayers.count);
  XCTAssertEqual(0, layer.maskedLayers.count);
  XCTAssertEqual([original findPatchWithIdentifier:2], layer.patch);
  XCTAssertFalse(layer.isLocked);

  layer = root.sublayers[1];
  XCTAssertEqualObjects(@4, layer.identifier);
  XCTAssertTrue(layer.isMask, @"This layer is acting as a mask. It has maskedLayers in the original layer hierarchy");
  XCTAssertFalse(layer.hasMask);
  XCTAssertEqual(root, layer.parent);
  XCTAssertNil(layer.maskingLayer);
  XCTAssertEqual(0, layer.sublayers.count);
  XCTAssertEqual(1, layer.maskedLayers.count);
  XCTAssertEqual(root.sublayers[0], layer.maskedLayers[0]);
  XCTAssertEqual([original findPatchWithIdentifier:4], layer.patch);
  XCTAssertFalse(layer.isLocked);
}

- (void)test_withAFewSublayersAndMaskedLayers_ItConvertsTheThingNoProblem
{
  DEPatchInstance *sublayerPatch2 = [DEBuiltinInstance _fakeInstance:2 withInputs:@[] andOutputs:@[]];
  DEPatchInstance *sublayerPatch3 = [DEBuiltinInstance _fakeInstance:3 withInputs:@[] andOutputs:@[]];
  DEPatchInstance *sublayerPatch4 = [DEBuiltinInstance _fakeInstance:4 withInputs:@[] andOutputs:@[]];
  DEPatchInstance *maskedLayerPatch5 = [DEBuiltinInstance _fakeInstance:5 withInputs:@[] andOutputs:@[]];
  DEPatchInstance *maskedLayerPatch6 = [DEBuiltinInstance _fakeInstance:6 withInputs:@[] andOutputs:@[]];
  DEPatchInstance *maskedLayerPatch7 = [DEBuiltinInstance _fakeInstance:7 withInputs:@[] andOutputs:@[]];
  DEPatchInstance *maskedLayerPatch8 = [DEBuiltinInstance _fakeInstance:8 withInputs:@[] andOutputs:@[]];
  DEPatchGraph *patchGraph = [DEPatchGraph patchGraphWithPatches:@[
    sublayerPatch2,
    sublayerPatch3,
    sublayerPatch4,
    maskedLayerPatch5,
    maskedLayerPatch6,
    maskedLayerPatch7,
    maskedLayerPatch8
  ]
                                                     connections:@[]];

  DELayer *maskedLayer8 = [[DELayer alloc] initWithIdentifier:8 sublayers:@[] maskedLayers:@[]];
  DELayer *maskedLayer7 = [[DELayer alloc] initWithIdentifier:7 sublayers:@[] maskedLayers:@[]];
  DELayer *maskedLayer6 = [[DELayer alloc] initWithIdentifier:6 sublayers:@[] maskedLayers:@[]];
  DELayer *maskedLayer5 = [[DELayer alloc] initWithIdentifier:5 sublayers:@[] maskedLayers:@[]];
  DELayer *sublayer4 = [[DELayer alloc] initWithIdentifier:4 sublayers:@[] maskedLayers:@[ maskedLayer8 ]];
  DELayer *sublayer3 = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[ maskedLayer7 ]];
  DELayer *sublayer2 = [[DELayer alloc] initWithIdentifier:2
                                                 sublayers:@[ sublayer3, sublayer4 ]
                                              maskedLayers:@[ maskedLayer5, maskedLayer6 ]];
  DELayer *rootLayer = [[DELayer alloc] initWithIdentifier:1 sublayers:@[ sublayer2 ] maskedLayers:@[]];
  DELayerHierarchy *layerHierarchy = [DELayerHierarchy newWithRoot:rootLayer];

  DEFlattenedLayerHierarchyModel *flattened =
    [[DEFlattenedLayerHierarchyModel alloc] initWithLayerHierarchyModel:layerHierarchy
                                                             patchGraph:patchGraph
                                                           lockedLayers:[NSSet setWithObject:@3]
                                                             mainLookup:OCMProtocolMock(@protocol(DEMainLookup))];

  XCTAssertEqualObjects([layerHierarchy reversed], flattened.layerHierarchy);

  DEFlattenedLayerHierarchyLayer *root = flattened.layer;
  XCTAssertEqualObjects(@1, root.identifier);
  XCTAssertFalse(root.isMask);
  XCTAssertFalse(root.hasMask);
  XCTAssertNil(root.parent);
  XCTAssertNil(root.maskingLayer);
  XCTAssertEqual(3, root.sublayers.count);
  XCTAssertEqual(0, root.maskedLayers.count);
  XCTAssertFalse(root.isLocked);

  DEFlattenedLayerHierarchyLayer *layer = root.sublayers[0];
  XCTAssertEqualObjects(@6, layer.identifier);
  XCTAssertFalse(layer.isMask);
  XCTAssertTrue(
    layer.hasMask,
    @"This layer is being masked as it's inside it's parent's maskedLayers in the original layer hierarchy");
  XCTAssertEqual(root, layer.parent);
  XCTAssertEqual(root.sublayers[2],
                 layer.maskingLayer,
                 @"The layer that masks this layer is the parent in the original layer hierarchy");
  XCTAssertEqual(0, layer.sublayers.count);
  XCTAssertEqual(0, layer.maskedLayers.count);
  XCTAssertEqual(maskedLayerPatch6, layer.patch);
  XCTAssertFalse(layer.isLocked);

  layer = root.sublayers[1];
  XCTAssertEqualObjects(@5, layer.identifier);
  XCTAssertFalse(layer.isMask);
  XCTAssertTrue(layer.hasMask, @"The masked layer ends up in it's parents sublayers, at the beginning");
  XCTAssertEqual(root, layer.parent);
  XCTAssertEqual(root.sublayers[2],
                 layer.maskingLayer,
                 @"The layer that masks this layer is the parent in the original layer hierarchy");
  XCTAssertEqual(0, layer.sublayers.count);
  XCTAssertEqual(0, layer.maskedLayers.count);
  XCTAssertEqual(maskedLayerPatch5, layer.patch);
  XCTAssertFalse(layer.isLocked);

  layer = root.sublayers[2];
  XCTAssertEqualObjects(@2, layer.identifier);
  XCTAssertTrue(layer.isMask);
  XCTAssertFalse(layer.hasMask);
  XCTAssertEqual(root, layer.parent);
  XCTAssertNil(layer.maskingLayer);
  XCTAssertEqual(4, layer.sublayers.count);
  XCTAssertEqual(2, layer.maskedLayers.count);
  XCTAssertEqual(root.sublayers[0], layer.maskedLayers[0]);
  XCTAssertEqual(root.sublayers[1], layer.maskedLayers[1]);
  XCTAssertEqual(sublayerPatch2, layer.patch);
  XCTAssertFalse(layer.isLocked);
  // Let's look into the sublayers now
  DEFlattenedLayerHierarchyLayer *layer2 = layer;

  layer = layer2.sublayers[0];
  XCTAssertEqualObjects(@8, layer.identifier);
  XCTAssertFalse(layer.isMask);
  XCTAssertTrue(layer.hasMask);
  XCTAssertEqual(layer2, layer.parent);
  XCTAssertEqual(layer2.sublayers[1], layer.maskingLayer);
  XCTAssertEqual(0, layer.sublayers.count);
  XCTAssertEqual(0, layer.maskedLayers.count);
  XCTAssertEqual(maskedLayerPatch8, layer.patch);
  XCTAssertFalse(layer.isLocked);

  layer = layer2.sublayers[1];
  XCTAssertEqualObjects(@4, layer.identifier);
  XCTAssertTrue(layer.isMask);
  XCTAssertFalse(layer.hasMask);
  XCTAssertEqual(layer2, layer.parent);
  XCTAssertNil(layer.maskingLayer);
  XCTAssertEqual(0, layer.sublayers.count);
  XCTAssertEqual(1, layer.maskedLayers.count);
  XCTAssertEqual(layer2.sublayers[0], layer.maskedLayers[0]);
  XCTAssertEqual(sublayerPatch4, layer.patch);
  XCTAssertFalse(layer.isLocked);

  layer = layer2.sublayers[2];
  XCTAssertEqualObjects(@7, layer.identifier);
  XCTAssertFalse(layer.isMask);
  XCTAssertTrue(layer.hasMask);
  XCTAssertEqual(layer2, layer.parent);
  XCTAssertEqual(layer2.sublayers[3], layer.maskingLayer);
  XCTAssertEqual(0, layer.sublayers.count);
  XCTAssertEqual(0, layer.maskedLayers.count);
  XCTAssertEqual(maskedLayerPatch7, layer.patch);
  XCTAssertFalse(layer.isLocked);

  layer = layer2.sublayers[3];
  XCTAssertEqualObjects(@3, layer.identifier);
  XCTAssertTrue(layer.isMask);
  XCTAssertFalse(layer.hasMask);
  XCTAssertEqual(layer2, layer.parent);
  XCTAssertNil(layer.maskingLayer);
  XCTAssertEqual(0, layer.sublayers.count);
  XCTAssertEqual(1, layer.maskedLayers.count);
  XCTAssertEqual(layer2.sublayers[2], layer.maskedLayers[0]);
  XCTAssertEqual(sublayerPatch3, layer.patch);
  XCTAssertTrue(layer.isLocked, @"This layer is locked cause its id is in the locked layers set");
}

#pragma mark - -[DEFlattenedLayerHierarchyModel (Mutations) applyEditScript:withLayerHierarchy]

- (void)
  test_withAEmptyLayerHierarchy_InsertingASublayer_returnsTheTransformedEditScript_AndUpdatesTheLayerHierarchyProperty
{
  DERoot *const original = DTComposition(1).buildCompositionAndValues(self.patchLibrary).composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  DERoot *const updatedPatch =
    DTComposition(1).child(DTRectangle(2)).buildCompositionAndValues(self.patchLibrary).composition.root;

  DELayer *inserting = [[DELayer alloc] initWithIdentifier:2 sublayers:@[] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *editScript = @[ [DELayerHierarchyEdit insertWithNode:inserting
                                                                             intoParent:1
                                                                                atIndex:0
                                                                       intoMaskedLayers:NO] ];
  NSArray<DELayerHierarchyEdit *> *ee = [DELayerHierarchyDiff editScriptFrom:original.layerHierarchy.root
                                                                          to:updatedPatch.layerHierarchy.root];
  XCTAssertEqualObjects(ee, editScript);

  __block NSMutableArray<DELayerHierarchyEdit *> *result = [NSMutableArray array];
  [flattened applyEditScript:editScript
        withCurrentContainer:updatedPatch
                  mainLookup:OCMProtocolMock(@protocol(DEMainLookup))
                        each:^(DELayerHierarchyEdit *transformedEdit) {
                          [result addObject:transformedEdit];
                        }];

  NSArray<DELayerHierarchyEdit *> *expectedEditScript = @[ [DELayerHierarchyEdit insertWithNode:inserting
                                                                                     intoParent:1
                                                                                        atIndex:0
                                                                               intoMaskedLayers:NO] ];
  XCTAssertEqualObjects(expectedEditScript, result);
  XCTAssertEqualObjects([updatedPatch.layerHierarchy reversed], flattened.layerHierarchy);
  XCTAssertEqual(1, flattened.layer.sublayers.count);
  DEFlattenedLayerHierarchyLayer *inserted = flattened.layer.sublayers[0];
  XCTAssertEqualObjects(@2, inserted.identifier);
  XCTAssertEqual(flattened.layer, inserted.parent);
  XCTAssertEqual(2, inserted.patch.identifier);
  XCTAssertFalse(inserted.isMask);
  XCTAssertFalse(inserted.hasMask);
  XCTAssertNil(inserted.maskingLayer);
  XCTAssertEqual(0, inserted.sublayers.count);
  XCTAssertEqual(0, inserted.maskedLayers.count);
  XCTAssertFalse(inserted.isLocked);
}

- (void)
  test_aSingleSublayer_InsertingAnInitialMaskedLayer_returnsTheTransformedEditScript_AndUpdatesTheLayerHierarchyProperty_andUpdatesTheMaskingLayer
{
  DERoot *const original =
    DTComposition(1).child(DTRectangle(2)).buildCompositionAndValues(self.patchLibrary).composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  DERoot *const updatedPatch = DTComposition(1)
                                 .child(DTRectangle(2).mask(DTRectangle(3)))
                                 .buildCompositionAndValues(self.patchLibrary)
                                 .composition.root;

  DELayer *inserting = [[DELayer alloc] initWithIdentifier:3 sublayers:@[] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *editScript = @[ [DELayerHierarchyEdit insertWithNode:inserting
                                                                             intoParent:2
                                                                                atIndex:0
                                                                       intoMaskedLayers:YES] ];

  NSArray<DELayerHierarchyEdit *> *ee = [DELayerHierarchyDiff editScriptFrom:original.layerHierarchy.root
                                                                          to:updatedPatch.layerHierarchy.root];
  XCTAssertEqualObjects(ee, editScript);

  __block NSMutableArray<DELayerHierarchyEdit *> *result = [NSMutableArray array];
  [flattened applyEditScript:editScript
        withCurrentContainer:updatedPatch
                  mainLookup:OCMProtocolMock(@protocol(DEMainLookup))
                        each:^(DELayerHierarchyEdit *transformedEdit) {
                          [result addObject:transformedEdit];
                        }];

  NSArray<DELayerHierarchyEdit *> *expectedEditScript = @[
    [DELayerHierarchyEdit insertWithNode:inserting intoParent:1 atIndex:0 intoMaskedLayers:YES],
    [DELayerHierarchyEdit updateWithNode:2 inParent:1 atIndex:NSNotFound inMaskedLayers:NO]
  ];

  XCTAssertEqualObjects(expectedEditScript, result);
  XCTAssertEqualObjects([updatedPatch.layerHierarchy reversed], flattened.layerHierarchy);
  XCTAssertEqual(2, flattened.layer.sublayers.count);

  DEFlattenedLayerHierarchyLayer *inserted = flattened.layer.sublayers[0];
  DEFlattenedLayerHierarchyLayer *parent = flattened.layer.sublayers[1];

  XCTAssertEqualObjects(@3, inserted.identifier);
  XCTAssertEqual(flattened.layer, inserted.parent);
  XCTAssertEqual(3, inserted.patch.identifier);
  XCTAssertFalse(inserted.isMask);
  XCTAssertTrue(inserted.hasMask);
  XCTAssertEqual(parent, inserted.maskingLayer);
  XCTAssertEqual(0, inserted.sublayers.count);
  XCTAssertEqual(0, inserted.maskedLayers.count);
  XCTAssertFalse(inserted.isLocked);

  XCTAssertEqualObjects(@2, parent.identifier);
  XCTAssertEqual(flattened.layer, parent.parent);
  XCTAssertEqual(2, parent.patch.identifier);
  XCTAssertTrue(parent.isMask);
  XCTAssertFalse(parent.hasMask);
  XCTAssertNil(parent.maskingLayer);
  XCTAssertEqual(0, parent.sublayers.count);
  XCTAssertEqual(1, parent.maskedLayers.count);
  XCTAssertEqual(inserted, parent.maskedLayers[0]);
  XCTAssertFalse(parent.isLocked);

  XCTAssertEqual([flattened layerWithIdentifier:@3], inserted);
}

- (void)
  test_WithASingleSublayerAndMaskedLayer_InsertingASublayerAtIndexZero_returnsTheTransformedEditScript_AndUpdatesTheLayerHierarchyProperty
{
  DERoot *const original = DTComposition(1)
                             .child(DTRectangle(2).mask(DTRectangle(3)))
                             .buildCompositionAndValues(self.patchLibrary)
                             .composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  DERoot *const updatedPatch = DTComposition(1)
                                 .child(DTRectangle(4))
                                 .child(DTRectangle(2).mask(DTRectangle(3)))
                                 .buildCompositionAndValues(self.patchLibrary)
                                 .composition.root;

  DELayer *inserting = [[DELayer alloc] initWithIdentifier:4 sublayers:@[] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *editScript = @[ [DELayerHierarchyEdit insertWithNode:inserting
                                                                             intoParent:1
                                                                                atIndex:1
                                                                       intoMaskedLayers:NO] ];

  NSArray<DELayerHierarchyEdit *> *ee = [DELayerHierarchyDiff editScriptFrom:original.layerHierarchy.root
                                                                          to:updatedPatch.layerHierarchy.root];
  XCTAssertEqualObjects(ee, editScript);

  __block NSMutableArray<DELayerHierarchyEdit *> *result = [NSMutableArray array];
  [flattened applyEditScript:editScript
        withCurrentContainer:updatedPatch
                  mainLookup:OCMProtocolMock(@protocol(DEMainLookup))
                        each:^(DELayerHierarchyEdit *transformedEdit) {
                          [result addObject:transformedEdit];
                        }];

  NSArray<DELayerHierarchyEdit *> *expectedEditScript = @[ [DELayerHierarchyEdit insertWithNode:inserting
                                                                                     intoParent:1
                                                                                        atIndex:0
                                                                               intoMaskedLayers:NO] ];

  XCTAssertEqualObjects(expectedEditScript, result);
  XCTAssertEqualObjects([updatedPatch.layerHierarchy reversed], flattened.layerHierarchy);
  XCTAssertEqual(3, flattened.layer.sublayers.count);

  DEFlattenedLayerHierarchyLayer *inserted = flattened.layer.sublayers[0];
  DEFlattenedLayerHierarchyLayer *parent = flattened.layer;

  XCTAssertEqualObjects(@4, inserted.identifier);
  XCTAssertEqual(flattened.layer, inserted.parent);
  XCTAssertEqual(4, inserted.patch.identifier);
  XCTAssertFalse(inserted.isMask);
  XCTAssertFalse(inserted.hasMask);
  XCTAssertNil(inserted.maskingLayer);
  XCTAssertEqual(0, inserted.sublayers.count);
  XCTAssertEqual(0, inserted.maskedLayers.count);
  XCTAssertFalse(inserted.isLocked);

  XCTAssertEqualObjects(@1, parent.identifier);
  XCTAssertNil(parent.parent);
  XCTAssertFalse(parent.isMask);
  XCTAssertFalse(parent.hasMask);
  XCTAssertNil(parent.maskingLayer);
  XCTAssertEqual(3, parent.sublayers.count);
  XCTAssertEqual(0, parent.maskedLayers.count);
  XCTAssertFalse(parent.isLocked);

  XCTAssertEqual([flattened layerWithIdentifier:@4], inserted);
}

- (void)
  test_WithASingleSublayerAndMaskedLayer_InsertingASublayerAtTheEnd_returnsTheTransformedEditScript_AndUpdatesTheLayerHierarchyProperty
{
  DERoot *const original = DTComposition(1)
                             .child(DTRectangle(2).mask(DTRectangle(3)))
                             .buildCompositionAndValues(self.patchLibrary)
                             .composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  DERoot *const updatedPatch = DTComposition(1)
                                 .child(DTRectangle(2).mask(DTRectangle(3)))
                                 .child(DTRectangle(4))
                                 .buildCompositionAndValues(self.patchLibrary)
                                 .composition.root;

  DELayer *inserting = [[DELayer alloc] initWithIdentifier:4 sublayers:@[] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *editScript = @[ [DELayerHierarchyEdit insertWithNode:inserting
                                                                             intoParent:1
                                                                                atIndex:0
                                                                       intoMaskedLayers:NO] ];

  NSArray<DELayerHierarchyEdit *> *ee = [DELayerHierarchyDiff editScriptFrom:original.layerHierarchy.root
                                                                          to:updatedPatch.layerHierarchy.root];
  XCTAssertEqualObjects(ee, editScript);

  __block NSMutableArray<DELayerHierarchyEdit *> *result = [NSMutableArray array];
  [flattened applyEditScript:editScript
        withCurrentContainer:updatedPatch
                  mainLookup:OCMProtocolMock(@protocol(DEMainLookup))
                        each:^(DELayerHierarchyEdit *transformedEdit) {
                          [result addObject:transformedEdit];
                        }];

  NSArray<DELayerHierarchyEdit *> *expectedEditScript = @[ [DELayerHierarchyEdit insertWithNode:inserting
                                                                                     intoParent:1
                                                                                        atIndex:2
                                                                               intoMaskedLayers:NO] ];

  XCTAssertEqualObjects(expectedEditScript, result);
  XCTAssertEqualObjects([updatedPatch.layerHierarchy reversed], flattened.layerHierarchy);
  XCTAssertEqual(3, flattened.layer.sublayers.count);

  DEFlattenedLayerHierarchyLayer *inserted = flattened.layer.sublayers[2];
  DEFlattenedLayerHierarchyLayer *parent = flattened.layer;

  XCTAssertEqualObjects(@4, inserted.identifier);
  XCTAssertEqual(flattened.layer, inserted.parent);
  XCTAssertEqual(4, inserted.patch.identifier);
  XCTAssertFalse(inserted.isMask);
  XCTAssertFalse(inserted.hasMask);
  XCTAssertNil(inserted.maskingLayer);
  XCTAssertEqual(0, inserted.sublayers.count);
  XCTAssertEqual(0, inserted.maskedLayers.count);
  XCTAssertFalse(inserted.isLocked);

  XCTAssertEqualObjects(@1, parent.identifier);
  XCTAssertNil(parent.parent);
  XCTAssertFalse(parent.isMask);
  XCTAssertFalse(parent.hasMask);
  XCTAssertNil(parent.maskingLayer);
  XCTAssertEqual(3, parent.sublayers.count);
  XCTAssertEqual(0, parent.maskedLayers.count);
  XCTAssertFalse(parent.isLocked);

  XCTAssertEqual([flattened layerWithIdentifier:@4], inserted);
}

- (void)
  test_WithASingleSublayerAndMaskedLayer_InsertingAMaskedLayerAtIndexZero_returnsTheTransformedEditScript_AndUpdatesTheLayerHierarchyProperty
{
  DERoot *const original = DTComposition(1)
                             .child(DTRectangle(2).mask(DTRectangle(3)))
                             .buildCompositionAndValues(self.patchLibrary)
                             .composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  DERoot *const updatedPatch = DTComposition(1)
                                 .child(DTRectangle(2).mask(DTRectangle(4)).mask(DTRectangle(3)))
                                 .buildCompositionAndValues(self.patchLibrary)
                                 .composition.root;

  DELayer *inserting = [[DELayer alloc] initWithIdentifier:4 sublayers:@[] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *editScript = @[ [DELayerHierarchyEdit insertWithNode:inserting
                                                                             intoParent:2
                                                                                atIndex:1
                                                                       intoMaskedLayers:YES] ];

  NSArray<DELayerHierarchyEdit *> *ee = [DELayerHierarchyDiff editScriptFrom:original.layerHierarchy.root
                                                                          to:updatedPatch.layerHierarchy.root];
  XCTAssertEqualObjects(ee, editScript);

  __block NSMutableArray<DELayerHierarchyEdit *> *result = [NSMutableArray array];
  [flattened applyEditScript:editScript
        withCurrentContainer:updatedPatch
                  mainLookup:OCMProtocolMock(@protocol(DEMainLookup))
                        each:^(DELayerHierarchyEdit *transformedEdit) {
                          [result addObject:transformedEdit];
                        }];

  NSArray<DELayerHierarchyEdit *> *expectedEditScript = @[ [DELayerHierarchyEdit insertWithNode:inserting
                                                                                     intoParent:1
                                                                                        atIndex:0
                                                                               intoMaskedLayers:YES] ];

  XCTAssertEqualObjects(expectedEditScript, result);
  XCTAssertEqualObjects([updatedPatch.layerHierarchy reversed], flattened.layerHierarchy);
  XCTAssertEqual(3, flattened.layer.sublayers.count);

  DEFlattenedLayerHierarchyLayer *inserted = flattened.layer.sublayers[0];
  DEFlattenedLayerHierarchyLayer *parent = flattened.layer;

  XCTAssertEqualObjects(@4, inserted.identifier);
  XCTAssertEqual(flattened.layer, inserted.parent);
  XCTAssertEqual(4, inserted.patch.identifier);
  XCTAssertFalse(inserted.isMask);
  XCTAssertTrue(inserted.hasMask);
  XCTAssertEqual([flattened layerWithIdentifier:@2], inserted.maskingLayer);
  XCTAssertEqual(0, inserted.sublayers.count);
  XCTAssertEqual(0, inserted.maskedLayers.count);
  XCTAssertFalse(inserted.isLocked);

  XCTAssertEqualObjects(@1, parent.identifier);
  XCTAssertNil(parent.parent);
  XCTAssertFalse(parent.isMask);
  XCTAssertFalse(parent.hasMask);
  XCTAssertNil(parent.maskingLayer);
  XCTAssertEqual(3, parent.sublayers.count);
  XCTAssertEqual(0, parent.maskedLayers.count);
  XCTAssertFalse(parent.isLocked);

  XCTAssertEqual([flattened layerWithIdentifier:@4], inserted);
}

- (void)
  test_WithASingleSublayerAndMaskedLayer_InsertingAMaskedLayerAtTheEnd_returnsTheTransformedEditScript_AndUpdatesTheLayerHierarchyProperty
{
  DERoot *const original = DTComposition(1)
                             .child(DTRectangle(2).mask(DTRectangle(3)))
                             .buildCompositionAndValues(self.patchLibrary)
                             .composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  DERoot *const updatedPatch = DTComposition(1)
                                 .child(DTRectangle(2).mask(DTRectangle(3)).mask(DTRectangle(4)))
                                 .buildCompositionAndValues(self.patchLibrary)
                                 .composition.root;

  DELayer *inserting = [[DELayer alloc] initWithIdentifier:4 sublayers:@[] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *editScript = @[ [DELayerHierarchyEdit insertWithNode:inserting
                                                                             intoParent:2
                                                                                atIndex:0
                                                                       intoMaskedLayers:YES] ];

  NSArray<DELayerHierarchyEdit *> *ee = [DELayerHierarchyDiff editScriptFrom:original.layerHierarchy.root
                                                                          to:updatedPatch.layerHierarchy.root];
  XCTAssertEqualObjects(ee, editScript);

  __block NSMutableArray<DELayerHierarchyEdit *> *result = [NSMutableArray array];
  [flattened applyEditScript:editScript
        withCurrentContainer:updatedPatch
                  mainLookup:OCMProtocolMock(@protocol(DEMainLookup))
                        each:^(DELayerHierarchyEdit *transformedEdit) {
                          [result addObject:transformedEdit];
                        }];

  NSArray<DELayerHierarchyEdit *> *expectedEditScript = @[ [DELayerHierarchyEdit insertWithNode:inserting
                                                                                     intoParent:1
                                                                                        atIndex:1
                                                                               intoMaskedLayers:YES] ];

  XCTAssertEqualObjects(expectedEditScript, result);
  XCTAssertEqualObjects([updatedPatch.layerHierarchy reversed], flattened.layerHierarchy);
  XCTAssertEqual(3, flattened.layer.sublayers.count);

  DEFlattenedLayerHierarchyLayer *inserted = flattened.layer.sublayers[1];
  DEFlattenedLayerHierarchyLayer *parent = flattened.layer;

  XCTAssertEqualObjects(@4, inserted.identifier);
  XCTAssertEqual(flattened.layer, inserted.parent);
  XCTAssertEqual(4, inserted.patch.identifier);
  XCTAssertFalse(inserted.isMask);
  XCTAssertTrue(inserted.hasMask);
  XCTAssertEqual([flattened layerWithIdentifier:@2], inserted.maskingLayer);
  XCTAssertEqual(0, inserted.sublayers.count);
  XCTAssertEqual(0, inserted.maskedLayers.count);
  XCTAssertFalse(inserted.isLocked);

  XCTAssertEqualObjects(@1, parent.identifier);
  XCTAssertNil(parent.parent);
  XCTAssertFalse(parent.isMask);
  XCTAssertFalse(parent.hasMask);
  XCTAssertNil(parent.maskingLayer);
  XCTAssertEqual(3, parent.sublayers.count);
  XCTAssertEqual(0, parent.maskedLayers.count);
  XCTAssertFalse(parent.isLocked);

  XCTAssertEqual([flattened layerWithIdentifier:@4], inserted);
}

- (void)
  test_WithAComplexScenario_InsertingASublayerAtIndexZero_returnsTheTransformedEditScript_AndUpdatesTheLayerHierarchyProperty
{
  DERoot *const original = DTComposition(1)
                             .child(DTGroup(2)
                                      .child(DTRectangle(3).mask(DTRectangle(7)))
                                      .child(DTRectangle(4).mask(DTRectangle(8)))
                                      .mask(DTRectangle(5))
                                      .mask(DTRectangle(6)))
                             .buildCompositionAndValues(self.patchLibrary)
                             .composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  DERoot *const updatedPatch = DTComposition(1)
                                 .child(DTGroup(2)
                                          .child(DTRectangle(10)) // Inserted
                                          .child(DTRectangle(3).mask(DTRectangle(7)))
                                          .child(DTRectangle(4).mask(DTRectangle(8)))
                                          .mask(DTRectangle(5))
                                          .mask(DTRectangle(6)))
                                 .buildCompositionAndValues(self.patchLibrary)
                                 .composition.root;

  DELayer *inserting = [[DELayer alloc] initWithIdentifier:10 sublayers:@[] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *editScript = @[ [DELayerHierarchyEdit insertWithNode:inserting
                                                                             intoParent:2
                                                                                atIndex:2
                                                                       intoMaskedLayers:NO] ];

  NSArray<DELayerHierarchyEdit *> *ee = [DELayerHierarchyDiff editScriptFrom:original.layerHierarchy.root
                                                                          to:updatedPatch.layerHierarchy.root];
  XCTAssertEqualObjects(ee, editScript);

  __block NSMutableArray<DELayerHierarchyEdit *> *result = [NSMutableArray array];
  [flattened applyEditScript:editScript
        withCurrentContainer:updatedPatch
                  mainLookup:OCMProtocolMock(@protocol(DEMainLookup))
                        each:^(DELayerHierarchyEdit *transformedEdit) {
                          [result addObject:transformedEdit];
                        }];

  NSArray<DELayerHierarchyEdit *> *expectedEditScript = @[ [DELayerHierarchyEdit insertWithNode:inserting
                                                                                     intoParent:2
                                                                                        atIndex:0
                                                                               intoMaskedLayers:NO] ];

  XCTAssertEqualObjects(expectedEditScript, result);
  XCTAssertEqualObjects([updatedPatch.layerHierarchy reversed], flattened.layerHierarchy);
  XCTAssertEqual(3, flattened.layer.sublayers.count);

  DEFlattenedLayerHierarchyLayer *parent = [flattened layerWithIdentifier:@2];
  DEFlattenedLayerHierarchyLayer *inserted = parent.sublayers[0];

  XCTAssertEqualObjects(@10, inserted.identifier);
  XCTAssertEqual(parent, inserted.parent);
  XCTAssertEqual(10, inserted.patch.identifier);
  XCTAssertFalse(inserted.isMask);
  XCTAssertFalse(inserted.hasMask);
  XCTAssertNil(inserted.maskingLayer);
  XCTAssertEqual(0, inserted.sublayers.count);
  XCTAssertEqual(0, inserted.maskedLayers.count);
  XCTAssertFalse(inserted.isLocked);

  XCTAssertEqualObjects(@2, parent.identifier);
  XCTAssertEqual(flattened.layer, parent.parent);
  XCTAssertEqual(2, parent.patch.identifier);
  XCTAssertTrue(parent.isMask);
  XCTAssertFalse(parent.hasMask);
  XCTAssertNil(parent.maskingLayer);
  XCTAssertEqual(5, parent.sublayers.count);
  XCTAssertEqual(2, parent.maskedLayers.count);
  XCTAssertFalse(parent.isLocked);

  XCTAssertEqual([flattened layerWithIdentifier:@10], inserted);
}

- (void)
  test_WithAComplexScenario_InsertingASublayerAtTheEnd_returnsTheTransformedEditScript_AndUpdatesTheLayerHierarchyProperty
{
  DERoot *const original = DTComposition(1)
                             .child(DTGroup(2)
                                      .child(DTRectangle(3).mask(DTRectangle(7)))
                                      .child(DTRectangle(4).mask(DTRectangle(8)))
                                      .mask(DTRectangle(5))
                                      .mask(DTRectangle(6)))
                             .buildCompositionAndValues(self.patchLibrary)
                             .composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  DERoot *const updatedPatch = DTComposition(1)
                                 .child(DTGroup(2)
                                          .child(DTRectangle(3).mask(DTRectangle(7)))
                                          .child(DTRectangle(4).mask(DTRectangle(8)))
                                          .child(DTRectangle(10)) // Inserted
                                          .mask(DTRectangle(5))
                                          .mask(DTRectangle(6)))
                                 .buildCompositionAndValues(self.patchLibrary)
                                 .composition.root;

  DELayer *inserting = [[DELayer alloc] initWithIdentifier:10 sublayers:@[] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *editScript = @[ [DELayerHierarchyEdit insertWithNode:inserting
                                                                             intoParent:2
                                                                                atIndex:0
                                                                       intoMaskedLayers:NO] ];

  NSArray<DELayerHierarchyEdit *> *ee = [DELayerHierarchyDiff editScriptFrom:original.layerHierarchy.root
                                                                          to:updatedPatch.layerHierarchy.root];
  XCTAssertEqualObjects(ee, editScript);

  __block NSMutableArray<DELayerHierarchyEdit *> *result = [NSMutableArray array];
  [flattened applyEditScript:editScript
        withCurrentContainer:updatedPatch
                  mainLookup:OCMProtocolMock(@protocol(DEMainLookup))
                        each:^(DELayerHierarchyEdit *transformedEdit) {
                          [result addObject:transformedEdit];
                        }];

  NSArray<DELayerHierarchyEdit *> *expectedEditScript = @[ [DELayerHierarchyEdit insertWithNode:inserting
                                                                                     intoParent:2
                                                                                        atIndex:4
                                                                               intoMaskedLayers:NO] ];

  XCTAssertEqualObjects(expectedEditScript, result);
  XCTAssertEqualObjects([updatedPatch.layerHierarchy reversed], flattened.layerHierarchy);
  XCTAssertEqual(3, flattened.layer.sublayers.count);

  DEFlattenedLayerHierarchyLayer *parent = [flattened layerWithIdentifier:@2];
  DEFlattenedLayerHierarchyLayer *inserted = parent.sublayers[4];

  XCTAssertEqualObjects(@10, inserted.identifier);
  XCTAssertEqual(parent, inserted.parent);
  XCTAssertEqual(10, inserted.patch.identifier);
  XCTAssertFalse(inserted.isMask);
  XCTAssertFalse(inserted.hasMask);
  XCTAssertNil(inserted.maskingLayer);
  XCTAssertEqual(0, inserted.sublayers.count);
  XCTAssertEqual(0, inserted.maskedLayers.count);
  XCTAssertFalse(inserted.isLocked);

  XCTAssertEqualObjects(@2, parent.identifier);
  XCTAssertEqual(flattened.layer, parent.parent);
  XCTAssertEqual(2, parent.patch.identifier);
  XCTAssertTrue(parent.isMask);
  XCTAssertFalse(parent.hasMask);
  XCTAssertNil(parent.maskingLayer);
  XCTAssertEqual(5, parent.sublayers.count);
  XCTAssertEqual(2, parent.maskedLayers.count);
  XCTAssertFalse(parent.isLocked);

  XCTAssertEqual([flattened layerWithIdentifier:@10], inserted);
}

- (void)
  test_WithAComplexScenario_InsertingASublayerInTheMiddle_returnsTheTransformedEditScript_AndUpdatesTheLayerHierarchyProperty
{
  DERoot *const original = DTComposition(1)
                             .child(DTGroup(2)
                                      .child(DTRectangle(3).mask(DTRectangle(7)))
                                      .child(DTRectangle(4).mask(DTRectangle(8)))
                                      .mask(DTRectangle(5))
                                      .mask(DTRectangle(6)))
                             .buildCompositionAndValues(self.patchLibrary)
                             .composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  DERoot *const updatedPatch = DTComposition(1)
                                 .child(DTGroup(2)
                                          .child(DTRectangle(3).mask(DTRectangle(7)))
                                          .child(DTRectangle(10)) // Inserted
                                          .child(DTRectangle(4).mask(DTRectangle(8)))
                                          .mask(DTRectangle(5))
                                          .mask(DTRectangle(6)))
                                 .buildCompositionAndValues(self.patchLibrary)
                                 .composition.root;

  DELayer *inserting = [[DELayer alloc] initWithIdentifier:10 sublayers:@[] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *editScript = @[ [DELayerHierarchyEdit insertWithNode:inserting
                                                                             intoParent:2
                                                                                atIndex:1
                                                                       intoMaskedLayers:NO] ];

  NSArray<DELayerHierarchyEdit *> *ee = [DELayerHierarchyDiff editScriptFrom:original.layerHierarchy.root
                                                                          to:updatedPatch.layerHierarchy.root];
  XCTAssertEqualObjects(ee, editScript);

  __block NSMutableArray<DELayerHierarchyEdit *> *result = [NSMutableArray array];
  [flattened applyEditScript:editScript
        withCurrentContainer:updatedPatch
                  mainLookup:OCMProtocolMock(@protocol(DEMainLookup))
                        each:^(DELayerHierarchyEdit *transformedEdit) {
                          [result addObject:transformedEdit];
                        }];

  NSArray<DELayerHierarchyEdit *> *expectedEditScript = @[ [DELayerHierarchyEdit insertWithNode:inserting
                                                                                     intoParent:2
                                                                                        atIndex:2
                                                                               intoMaskedLayers:NO] ];

  XCTAssertEqualObjects(expectedEditScript, result);
  XCTAssertEqualObjects([updatedPatch.layerHierarchy reversed], flattened.layerHierarchy);
  XCTAssertEqual(3, flattened.layer.sublayers.count);

  DEFlattenedLayerHierarchyLayer *parent = [flattened layerWithIdentifier:@2];
  DEFlattenedLayerHierarchyLayer *inserted = parent.sublayers[2];

  XCTAssertEqualObjects(@10, inserted.identifier);
  XCTAssertEqual(parent, inserted.parent);
  XCTAssertEqual(10, inserted.patch.identifier);
  XCTAssertFalse(inserted.isMask);
  XCTAssertFalse(inserted.hasMask);
  XCTAssertNil(inserted.maskingLayer);
  XCTAssertEqual(0, inserted.sublayers.count);
  XCTAssertEqual(0, inserted.maskedLayers.count);
  XCTAssertFalse(inserted.isLocked);

  XCTAssertEqualObjects(@2, parent.identifier);
  XCTAssertEqual(flattened.layer, parent.parent);
  XCTAssertEqual(2, parent.patch.identifier);
  XCTAssertTrue(parent.isMask);
  XCTAssertFalse(parent.hasMask);
  XCTAssertNil(parent.maskingLayer);
  XCTAssertEqual(5, parent.sublayers.count);
  XCTAssertEqual(2, parent.maskedLayers.count);
  XCTAssertFalse(parent.isLocked);

  XCTAssertEqual([flattened layerWithIdentifier:@10], inserted);
}

- (void)
  test_WithAComplexScenario_InsertingAMaskedLayerAtIndexZero_returnsTheTransformedEditScript_AndUpdatesTheLayerHierarchyProperty
{
  DERoot *const original = DTComposition(1)
                             .child(DTGroup(2)
                                      .child(DTRectangle(3).mask(DTRectangle(7)))
                                      .child(DTRectangle(4).mask(DTRectangle(8)))
                                      .mask(DTRectangle(5))
                                      .mask(DTRectangle(6)))
                             .buildCompositionAndValues(self.patchLibrary)
                             .composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  DERoot *const updatedPatch = DTComposition(1)
                                 .child(DTGroup(2)
                                          .child(DTRectangle(3).mask(DTRectangle(7)))
                                          .child(DTRectangle(4)
                                                   .mask(DTRectangle(10)) // Inserted
                                                   .mask(DTRectangle(8)))
                                          .mask(DTRectangle(5))
                                          .mask(DTRectangle(6)))
                                 .buildCompositionAndValues(self.patchLibrary)
                                 .composition.root;

  DELayer *inserting = [[DELayer alloc] initWithIdentifier:10 sublayers:@[] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *editScript = @[ [DELayerHierarchyEdit insertWithNode:inserting
                                                                             intoParent:4
                                                                                atIndex:1
                                                                       intoMaskedLayers:YES] ];

  NSArray<DELayerHierarchyEdit *> *ee = [DELayerHierarchyDiff editScriptFrom:original.layerHierarchy.root
                                                                          to:updatedPatch.layerHierarchy.root];
  XCTAssertEqualObjects(ee, editScript);

  __block NSMutableArray<DELayerHierarchyEdit *> *result = [NSMutableArray array];
  [flattened applyEditScript:editScript
        withCurrentContainer:updatedPatch
                  mainLookup:OCMProtocolMock(@protocol(DEMainLookup))
                        each:^(DELayerHierarchyEdit *transformedEdit) {
                          [result addObject:transformedEdit];
                        }];

  NSArray<DELayerHierarchyEdit *> *expectedEditScript = @[ [DELayerHierarchyEdit insertWithNode:inserting
                                                                                     intoParent:2
                                                                                        atIndex:2
                                                                               intoMaskedLayers:YES] ];

  XCTAssertEqualObjects(expectedEditScript, result);
  XCTAssertEqualObjects([updatedPatch.layerHierarchy reversed], flattened.layerHierarchy);
  XCTAssertEqual(3, flattened.layer.sublayers.count);

  DEFlattenedLayerHierarchyLayer *parent = [flattened layerWithIdentifier:@2];
  DEFlattenedLayerHierarchyLayer *inserted = parent.sublayers[2];
  DEFlattenedLayerHierarchyLayer *maskingLayer = [flattened layerWithIdentifier:@4];

  XCTAssertEqualObjects(@10, inserted.identifier);
  XCTAssertEqual(parent, inserted.parent);
  XCTAssertEqual(10, inserted.patch.identifier);
  XCTAssertFalse(inserted.isMask);
  XCTAssertTrue(inserted.hasMask);
  XCTAssertEqual(maskingLayer, inserted.maskingLayer);
  XCTAssertEqual(0, inserted.sublayers.count);
  XCTAssertEqual(0, inserted.maskedLayers.count);
  XCTAssertFalse(inserted.isLocked);

  XCTAssertEqualObjects(@2, parent.identifier);
  XCTAssertEqual(flattened.layer, parent.parent);
  XCTAssertEqual(2, parent.patch.identifier);
  XCTAssertTrue(parent.isMask);
  XCTAssertFalse(parent.hasMask);
  XCTAssertNil(parent.maskingLayer);
  XCTAssertEqual(5, parent.sublayers.count);
  XCTAssertEqual(2, parent.maskedLayers.count);
  XCTAssertFalse(parent.isLocked);

  XCTAssertEqual(2, maskingLayer.maskedLayers.count);
  XCTAssertEqual(inserted, maskingLayer.maskedLayers[0]);

  XCTAssertEqual([flattened layerWithIdentifier:@10], inserted);
}

- (void)
  test_WithAComplexScenario_InsertingAMaskedLayerAtTheEnd_returnsTheTransformedEditScript_AndUpdatesTheLayerHierarchyProperty
{
  DERoot *const original = DTComposition(1)
                             .child(DTGroup(2)
                                      .child(DTRectangle(3).mask(DTRectangle(7)))
                                      .child(DTRectangle(4).mask(DTRectangle(8)))
                                      .mask(DTRectangle(5))
                                      .mask(DTRectangle(6)))
                             .buildCompositionAndValues(self.patchLibrary)
                             .composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  DERoot *const updatedPatch = DTComposition(1)
                                 .child(DTGroup(2)
                                          .child(DTRectangle(3).mask(DTRectangle(7)))
                                          .child(DTRectangle(4).mask(DTRectangle(8)).mask(DTRectangle(10))) // Inserted
                                          .mask(DTRectangle(5))
                                          .mask(DTRectangle(6)))
                                 .buildCompositionAndValues(self.patchLibrary)
                                 .composition.root;

  DELayer *inserting = [[DELayer alloc] initWithIdentifier:10 sublayers:@[] maskedLayers:@[]];

  NSArray<DELayerHierarchyEdit *> *editScript = @[ [DELayerHierarchyEdit insertWithNode:inserting
                                                                             intoParent:4
                                                                                atIndex:0
                                                                       intoMaskedLayers:YES] ];

  NSArray<DELayerHierarchyEdit *> *ee = [DELayerHierarchyDiff editScriptFrom:original.layerHierarchy.root
                                                                          to:updatedPatch.layerHierarchy.root];
  XCTAssertEqualObjects(ee, editScript);

  __block NSMutableArray<DELayerHierarchyEdit *> *result = [NSMutableArray array];
  [flattened applyEditScript:editScript
        withCurrentContainer:updatedPatch
                  mainLookup:OCMProtocolMock(@protocol(DEMainLookup))
                        each:^(DELayerHierarchyEdit *transformedEdit) {
                          [result addObject:transformedEdit];
                        }];

  NSArray<DELayerHierarchyEdit *> *expectedEditScript = @[ [DELayerHierarchyEdit insertWithNode:inserting
                                                                                     intoParent:2
                                                                                        atIndex:3
                                                                               intoMaskedLayers:YES] ];

  XCTAssertEqualObjects(expectedEditScript, result);
  XCTAssertEqualObjects([updatedPatch.layerHierarchy reversed], flattened.layerHierarchy);
  XCTAssertEqual(3, flattened.layer.sublayers.count);

  DEFlattenedLayerHierarchyLayer *parent = [flattened layerWithIdentifier:@2];
  DEFlattenedLayerHierarchyLayer *inserted = parent.sublayers[3];
  DEFlattenedLayerHierarchyLayer *maskingLayer = [flattened layerWithIdentifier:@4];

  XCTAssertEqualObjects(@10, inserted.identifier);
  XCTAssertEqual(parent, inserted.parent);
  XCTAssertEqual(10, inserted.patch.identifier);
  XCTAssertFalse(inserted.isMask);
  XCTAssertTrue(inserted.hasMask);
  XCTAssertEqual(maskingLayer, inserted.maskingLayer);
  XCTAssertEqual(0, inserted.sublayers.count);
  XCTAssertEqual(0, inserted.maskedLayers.count);
  XCTAssertFalse(inserted.isLocked);

  XCTAssertEqualObjects(@2, parent.identifier);
  XCTAssertEqual(flattened.layer, parent.parent);
  XCTAssertEqual(2, parent.patch.identifier);
  XCTAssertTrue(parent.isMask);
  XCTAssertFalse(parent.hasMask);
  XCTAssertNil(parent.maskingLayer);
  XCTAssertEqual(5, parent.sublayers.count);
  XCTAssertEqual(2, parent.maskedLayers.count);
  XCTAssertFalse(parent.isLocked);

  XCTAssertEqual(2, maskingLayer.maskedLayers.count);
  XCTAssertEqual(inserted, maskingLayer.maskedLayers[1]);

  XCTAssertEqual([flattened layerWithIdentifier:@10], inserted);
}

- (void)
  test_WithASingleSublayer_RemovingTheOnlySublayer_returnsTheTransformedEditScript_AndUpdatesTheLayerHierarchyProperty
{
  DERoot *const original =
    DTComposition(1).child(DTRectangle(2)).buildCompositionAndValues(self.patchLibrary).composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  DERoot *const updatedPatch = DTComposition(1).buildCompositionAndValues(self.patchLibrary).composition.root;

  NSArray<DELayerHierarchyEdit *> *editScript = @[ [DELayerHierarchyEdit deleteWithNode:2
                                                                             fromParent:1
                                                                              fromIndex:0
                                                                       fromMaskedLayers:NO] ];

  NSArray<DELayerHierarchyEdit *> *ee = [DELayerHierarchyDiff editScriptFrom:original.layerHierarchy.root
                                                                          to:updatedPatch.layerHierarchy.root];
  XCTAssertEqualObjects(ee, editScript);

  __block NSMutableArray<DELayerHierarchyEdit *> *result = [NSMutableArray array];
  [flattened applyEditScript:editScript
        withCurrentContainer:updatedPatch
                  mainLookup:OCMProtocolMock(@protocol(DEMainLookup))
                        each:^(DELayerHierarchyEdit *transformedEdit) {
                          [result addObject:transformedEdit];
                        }];

  NSArray<DELayerHierarchyEdit *> *expectedEditScript = @[ [DELayerHierarchyEdit deleteWithNode:2
                                                                                     fromParent:1
                                                                                      fromIndex:0
                                                                               fromMaskedLayers:NO] ];

  XCTAssertEqualObjects(expectedEditScript, result);
  XCTAssertEqualObjects([updatedPatch.layerHierarchy reversed], flattened.layerHierarchy);
  XCTAssertEqual(0, flattened.layer.sublayers.count);

  XCTAssertNil([flattened layerWithIdentifier:@2]);
}

- (void)
  test_WithAComplexScenario_RemovingASublayerFromIndexZero_returnsTheTransformedEditScript_AndUpdatesTheLayerHierarchyProperty
{
  DERoot *const original = DTComposition(1)
                             .child(DTGroup(2)
                                      .child(DTRectangle(10)) // to remove
                                      .child(DTRectangle(3).mask(DTRectangle(7)))
                                      .child(DTRectangle(4).mask(DTRectangle(8)))
                                      .mask(DTRectangle(5))
                                      .mask(DTRectangle(6)))
                             .buildCompositionAndValues(self.patchLibrary)
                             .composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  DERoot *const updatedPatch = DTComposition(1)
                                 .child(DTGroup(2)
                                          .child(DTRectangle(3).mask(DTRectangle(7)))
                                          .child(DTRectangle(4).mask(DTRectangle(8)))
                                          .mask(DTRectangle(5))
                                          .mask(DTRectangle(6)))
                                 .buildCompositionAndValues(self.patchLibrary)
                                 .composition.root;

  NSArray<DELayerHierarchyEdit *> *editScript = @[ [DELayerHierarchyEdit deleteWithNode:10
                                                                             fromParent:2
                                                                              fromIndex:2
                                                                       fromMaskedLayers:NO] ];

  NSArray<DELayerHierarchyEdit *> *ee = [DELayerHierarchyDiff editScriptFrom:original.layerHierarchy.root
                                                                          to:updatedPatch.layerHierarchy.root];
  XCTAssertEqualObjects(ee, editScript);

  __block NSMutableArray<DELayerHierarchyEdit *> *result = [NSMutableArray array];
  [flattened applyEditScript:editScript
        withCurrentContainer:updatedPatch
                  mainLookup:OCMProtocolMock(@protocol(DEMainLookup))
                        each:^(DELayerHierarchyEdit *transformedEdit) {
                          [result addObject:transformedEdit];
                        }];
  NSArray<DELayerHierarchyEdit *> *expectedEditScript = @[ [DELayerHierarchyEdit deleteWithNode:10
                                                                                     fromParent:2
                                                                                      fromIndex:0
                                                                               fromMaskedLayers:NO] ];

  XCTAssertEqualObjects(expectedEditScript, result);
  XCTAssertEqualObjects([updatedPatch.layerHierarchy reversed], flattened.layerHierarchy);
  XCTAssertEqual(3, flattened.layer.sublayers.count);

  DEFlattenedLayerHierarchyLayer *parent = [flattened layerWithIdentifier:@2];
  XCTAssertEqual(4, parent.sublayers.count);
  XCTAssertEqualObjects(@7, parent.sublayers[0].identifier);
  XCTAssertEqualObjects(@3, parent.sublayers[1].identifier);
  XCTAssertEqualObjects(@8, parent.sublayers[2].identifier);
  XCTAssertEqualObjects(@4, parent.sublayers[3].identifier);

  XCTAssertNil([flattened layerWithIdentifier:@10]);
}

- (void)
  test_WithAComplexScenario_RemovingASublayerFromTheEnd_returnsTheTransformedEditScript_AndUpdatesTheLayerHierarchyProperty
{
  DERoot *const original = DTComposition(1)
                             .child(DTGroup(2)
                                      .child(DTRectangle(3).mask(DTRectangle(7)))
                                      .child(DTRectangle(4).mask(DTRectangle(8)))
                                      .child(DTRectangle(10)) // to remove
                                      .mask(DTRectangle(5))
                                      .mask(DTRectangle(6)))
                             .buildCompositionAndValues(self.patchLibrary)
                             .composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  DERoot *const updatedPatch = DTComposition(1)
                                 .child(DTGroup(2)
                                          .child(DTRectangle(3).mask(DTRectangle(7)))
                                          .child(DTRectangle(4).mask(DTRectangle(8)))
                                          .mask(DTRectangle(5))
                                          .mask(DTRectangle(6)))
                                 .buildCompositionAndValues(self.patchLibrary)
                                 .composition.root;

  NSArray<DELayerHierarchyEdit *> *editScript = @[ [DELayerHierarchyEdit deleteWithNode:10
                                                                             fromParent:2
                                                                              fromIndex:0
                                                                       fromMaskedLayers:NO] ];

  NSArray<DELayerHierarchyEdit *> *ee = [DELayerHierarchyDiff editScriptFrom:original.layerHierarchy.root
                                                                          to:updatedPatch.layerHierarchy.root];
  XCTAssertEqualObjects(ee, editScript);

  __block NSMutableArray<DELayerHierarchyEdit *> *result = [NSMutableArray array];
  [flattened applyEditScript:editScript
        withCurrentContainer:updatedPatch
                  mainLookup:OCMProtocolMock(@protocol(DEMainLookup))
                        each:^(DELayerHierarchyEdit *transformedEdit) {
                          [result addObject:transformedEdit];
                        }];

  NSArray<DELayerHierarchyEdit *> *expectedEditScript = @[ [DELayerHierarchyEdit deleteWithNode:10
                                                                                     fromParent:2
                                                                                      fromIndex:4
                                                                               fromMaskedLayers:NO] ];

  XCTAssertEqualObjects(expectedEditScript, result);
  XCTAssertEqualObjects([updatedPatch.layerHierarchy reversed], flattened.layerHierarchy);
  XCTAssertEqual(3, flattened.layer.sublayers.count);

  DEFlattenedLayerHierarchyLayer *parent = [flattened layerWithIdentifier:@2];
  XCTAssertEqual(4, parent.sublayers.count);
  XCTAssertEqualObjects(@7, parent.sublayers[0].identifier);
  XCTAssertEqualObjects(@3, parent.sublayers[1].identifier);
  XCTAssertEqualObjects(@8, parent.sublayers[2].identifier);
  XCTAssertEqualObjects(@4, parent.sublayers[3].identifier);

  XCTAssertNil([flattened layerWithIdentifier:@10]);
}

- (void)
  test_WithAComplexScenario_RemovingASublayerFromTheMiddle_returnsTheTransformedEditScript_AndUpdatesTheLayerHierarchyProperty
{
  DERoot *const original = DTComposition(1)
                             .child(DTGroup(2)
                                      .child(DTRectangle(3).mask(DTRectangle(7)))
                                      .child(DTRectangle(10)) // to remove
                                      .child(DTRectangle(4).mask(DTRectangle(8)))
                                      .mask(DTRectangle(5))
                                      .mask(DTRectangle(6)))
                             .buildCompositionAndValues(self.patchLibrary)
                             .composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  DERoot *const updatedPatch = DTComposition(1)
                                 .child(DTGroup(2)
                                          .child(DTRectangle(3).mask(DTRectangle(7)))
                                          .child(DTRectangle(4).mask(DTRectangle(8)))
                                          .mask(DTRectangle(5))
                                          .mask(DTRectangle(6)))
                                 .buildCompositionAndValues(self.patchLibrary)
                                 .composition.root;

  NSArray<DELayerHierarchyEdit *> *editScript = @[ [DELayerHierarchyEdit deleteWithNode:10
                                                                             fromParent:2
                                                                              fromIndex:1
                                                                       fromMaskedLayers:NO] ];

  NSArray<DELayerHierarchyEdit *> *ee = [DELayerHierarchyDiff editScriptFrom:original.layerHierarchy.root
                                                                          to:updatedPatch.layerHierarchy.root];
  XCTAssertEqualObjects(ee, editScript);

  __block NSMutableArray<DELayerHierarchyEdit *> *result = [NSMutableArray array];
  [flattened applyEditScript:editScript
        withCurrentContainer:updatedPatch
                  mainLookup:OCMProtocolMock(@protocol(DEMainLookup))
                        each:^(DELayerHierarchyEdit *transformedEdit) {
                          [result addObject:transformedEdit];
                        }];

  NSArray<DELayerHierarchyEdit *> *expectedEditScript = @[ [DELayerHierarchyEdit deleteWithNode:10
                                                                                     fromParent:2
                                                                                      fromIndex:2
                                                                               fromMaskedLayers:NO] ];

  XCTAssertEqualObjects(expectedEditScript, result);
  XCTAssertEqualObjects([updatedPatch.layerHierarchy reversed], flattened.layerHierarchy);
  XCTAssertEqual(3, flattened.layer.sublayers.count);

  DEFlattenedLayerHierarchyLayer *parent = [flattened layerWithIdentifier:@2];
  XCTAssertEqual(4, parent.sublayers.count);
  XCTAssertEqualObjects(@7, parent.sublayers[0].identifier);
  XCTAssertEqualObjects(@3, parent.sublayers[1].identifier);
  XCTAssertEqualObjects(@8, parent.sublayers[2].identifier);
  XCTAssertEqualObjects(@4, parent.sublayers[3].identifier);

  XCTAssertNil([flattened layerWithIdentifier:@10]);
}

- (void)
  test_WithAComplexScenario_RemovingAMaskedLayerFromTheIndexZero_returnsTheTransformedEditScript_AndUpdatesTheLayerHierarchyProperty
{
  DERoot *const original = DTComposition(1)
                             .child(DTGroup(2)
                                      .child(DTRectangle(3).mask(DTRectangle(7)))
                                      .child(DTRectangle(4)
                                               .mask(DTRectangle(10)) // to remove
                                               .mask(DTRectangle(8)))
                                      .mask(DTRectangle(5))
                                      .mask(DTRectangle(6)))
                             .buildCompositionAndValues(self.patchLibrary)
                             .composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  DERoot *const updatedPatch = DTComposition(1)
                                 .child(DTGroup(2)
                                          .child(DTRectangle(3).mask(DTRectangle(7)))
                                          .child(DTRectangle(4).mask(DTRectangle(8)))
                                          .mask(DTRectangle(5))
                                          .mask(DTRectangle(6)))
                                 .buildCompositionAndValues(self.patchLibrary)
                                 .composition.root;

  NSArray<DELayerHierarchyEdit *> *editScript = @[ [DELayerHierarchyEdit deleteWithNode:10
                                                                             fromParent:4
                                                                              fromIndex:1
                                                                       fromMaskedLayers:YES] ];

  NSArray<DELayerHierarchyEdit *> *ee = [DELayerHierarchyDiff editScriptFrom:original.layerHierarchy.root
                                                                          to:updatedPatch.layerHierarchy.root];
  XCTAssertEqualObjects(ee, editScript);

  __block NSMutableArray<DELayerHierarchyEdit *> *result = [NSMutableArray array];
  [flattened applyEditScript:editScript
        withCurrentContainer:updatedPatch
                  mainLookup:OCMProtocolMock(@protocol(DEMainLookup))
                        each:^(DELayerHierarchyEdit *transformedEdit) {
                          [result addObject:transformedEdit];
                        }];

  NSArray<DELayerHierarchyEdit *> *expectedEditScript = @[ [DELayerHierarchyEdit deleteWithNode:10
                                                                                     fromParent:2
                                                                                      fromIndex:2
                                                                               fromMaskedLayers:YES] ];

  XCTAssertEqualObjects(expectedEditScript, result);
  XCTAssertEqualObjects([updatedPatch.layerHierarchy reversed], flattened.layerHierarchy);
  XCTAssertEqual(3, flattened.layer.sublayers.count);

  DEFlattenedLayerHierarchyLayer *parent = [flattened layerWithIdentifier:@2];
  XCTAssertEqual(4, parent.sublayers.count);
  XCTAssertEqualObjects(@7, parent.sublayers[0].identifier);
  XCTAssertEqualObjects(@3, parent.sublayers[1].identifier);
  XCTAssertEqualObjects(@8, parent.sublayers[2].identifier);
  XCTAssertEqualObjects(@4, parent.sublayers[3].identifier);

  DEFlattenedLayerHierarchyLayer *maskingLayer = [flattened layerWithIdentifier:@4];
  XCTAssertEqual(1, maskingLayer.maskedLayers.count);
  XCTAssertEqualObjects(@8, maskingLayer.maskedLayers[0].identifier);

  XCTAssertNil([flattened layerWithIdentifier:@10]);
}

- (void)
  test_WithAComplexScenario_RemovingAMaskedLayerFromTheEnd_returnsTheTransformedEditScript_AndUpdatesTheLayerHierarchyProperty
{
  DERoot *const original = DTComposition(1)
                             .child(DTGroup(2)
                                      .child(DTRectangle(3).mask(DTRectangle(7)))
                                      .child(DTRectangle(4).mask(DTRectangle(8)).mask(DTRectangle(10))) // to remove
                                      .mask(DTRectangle(5))
                                      .mask(DTRectangle(6)))
                             .buildCompositionAndValues(self.patchLibrary)
                             .composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  DERoot *const updatedPatch = DTComposition(1)
                                 .child(DTGroup(2)
                                          .child(DTRectangle(3).mask(DTRectangle(7)))
                                          .child(DTRectangle(4).mask(DTRectangle(8)))
                                          .mask(DTRectangle(5))
                                          .mask(DTRectangle(6)))
                                 .buildCompositionAndValues(self.patchLibrary)
                                 .composition.root;

  NSArray<DELayerHierarchyEdit *> *editScript = @[ [DELayerHierarchyEdit deleteWithNode:10
                                                                             fromParent:4
                                                                              fromIndex:0
                                                                       fromMaskedLayers:YES] ];

  NSArray<DELayerHierarchyEdit *> *ee = [DELayerHierarchyDiff editScriptFrom:original.layerHierarchy.root
                                                                          to:updatedPatch.layerHierarchy.root];
  XCTAssertEqualObjects(ee, editScript);

  __block NSMutableArray<DELayerHierarchyEdit *> *result = [NSMutableArray array];
  [flattened applyEditScript:editScript
        withCurrentContainer:updatedPatch
                  mainLookup:OCMProtocolMock(@protocol(DEMainLookup))
                        each:^(DELayerHierarchyEdit *transformedEdit) {
                          [result addObject:transformedEdit];
                        }];

  NSArray<DELayerHierarchyEdit *> *expectedEditScript = @[ [DELayerHierarchyEdit deleteWithNode:10
                                                                                     fromParent:2
                                                                                      fromIndex:3
                                                                               fromMaskedLayers:YES] ];

  XCTAssertEqualObjects(expectedEditScript, result);
  XCTAssertEqualObjects([updatedPatch.layerHierarchy reversed], flattened.layerHierarchy);
  XCTAssertEqual(3, flattened.layer.sublayers.count);

  DEFlattenedLayerHierarchyLayer *parent = [flattened layerWithIdentifier:@2];
  XCTAssertEqual(4, parent.sublayers.count);
  XCTAssertEqualObjects(@7, parent.sublayers[0].identifier);
  XCTAssertEqualObjects(@3, parent.sublayers[1].identifier);
  XCTAssertEqualObjects(@8, parent.sublayers[2].identifier);
  XCTAssertEqualObjects(@4, parent.sublayers[3].identifier);

  DEFlattenedLayerHierarchyLayer *maskingLayer = [flattened layerWithIdentifier:@4];
  XCTAssertEqual(1, maskingLayer.maskedLayers.count);
  XCTAssertEqualObjects(@8, maskingLayer.maskedLayers[0].identifier);

  XCTAssertNil([flattened layerWithIdentifier:@10]);
}

- (void)test_WithAComplexScenario_RemovingTheLastMaskedLayer_returnsTheTransformedEditScript_AndUpdatesTheMaskingLayer
{
  DERoot *const original = DTComposition(1)
                             .child(DTGroup(2)
                                      .child(DTRectangle(3).mask(DTRectangle(7))) // to remove
                                      .child(DTRectangle(4).mask(DTRectangle(8)).mask(DTRectangle(10)))
                                      .mask(DTRectangle(5))
                                      .mask(DTRectangle(6)))
                             .buildCompositionAndValues(self.patchLibrary)
                             .composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  DERoot *const updatedPatch = DTComposition(1)
                                 .child(DTGroup(2)
                                          .child(DTRectangle(3))
                                          .child(DTRectangle(4).mask(DTRectangle(8)).mask(DTRectangle(10)))
                                          .mask(DTRectangle(5))
                                          .mask(DTRectangle(6)))
                                 .buildCompositionAndValues(self.patchLibrary)
                                 .composition.root;

  NSArray<DELayerHierarchyEdit *> *editScript = @[ [DELayerHierarchyEdit deleteWithNode:7
                                                                             fromParent:3
                                                                              fromIndex:0
                                                                       fromMaskedLayers:YES] ];

  NSArray<DELayerHierarchyEdit *> *ee = [DELayerHierarchyDiff editScriptFrom:original.layerHierarchy.root
                                                                          to:updatedPatch.layerHierarchy.root];
  XCTAssertEqualObjects(ee, editScript);

  __block NSMutableArray<DELayerHierarchyEdit *> *result = [NSMutableArray array];
  [flattened applyEditScript:editScript
        withCurrentContainer:updatedPatch
                  mainLookup:OCMProtocolMock(@protocol(DEMainLookup))
                        each:^(DELayerHierarchyEdit *transformedEdit) {
                          [result addObject:transformedEdit];
                        }];

  NSArray<DELayerHierarchyEdit *> *expectedEditScript = @[
    [DELayerHierarchyEdit deleteWithNode:7 fromParent:2 fromIndex:0 fromMaskedLayers:YES],
    [DELayerHierarchyEdit updateWithNode:3 inParent:2 atIndex:NSNotFound inMaskedLayers:NO]
  ];

  XCTAssertEqualObjects(expectedEditScript, result);
  XCTAssertEqualObjects([updatedPatch.layerHierarchy reversed], flattened.layerHierarchy);
  XCTAssertEqual(3, flattened.layer.sublayers.count);

  DEFlattenedLayerHierarchyLayer *parent = [flattened layerWithIdentifier:@2];
  XCTAssertEqual(4, parent.sublayers.count);
  XCTAssertEqualObjects(@3, parent.sublayers[0].identifier);
  XCTAssertEqualObjects(@8, parent.sublayers[1].identifier);
  XCTAssertEqualObjects(@10, parent.sublayers[2].identifier);
  XCTAssertEqualObjects(@4, parent.sublayers[3].identifier);

  DEFlattenedLayerHierarchyLayer *maskingLayer = [flattened layerWithIdentifier:@4];
  XCTAssertEqual(2, maskingLayer.maskedLayers.count);
  XCTAssertEqualObjects(@8, maskingLayer.maskedLayers[0].identifier);
  XCTAssertEqualObjects(@10, maskingLayer.maskedLayers[1].identifier);

  XCTAssertNil([flattened layerWithIdentifier:@7]);
}

- (void)
  test_ACoupleOfSublayers_MovingALayerToTheTopOfTheSameParent_returnsTheTransformedEditScript_AndUpdatesTheLayerHierarchyProperty
{
  DERoot *const original = DTComposition(1)
                             .child(DTRectangle(2))
                             .child(DTRectangle(3))
                             .child(DTRectangle(4)) // moving
                             .child(DTRectangle(5))
                             .buildCompositionAndValues(self.patchLibrary)
                             .composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  DERoot *const updatedPatch = DTComposition(1)
                                 .child(DTRectangle(4))
                                 .child(DTRectangle(2))
                                 .child(DTRectangle(3))
                                 .child(DTRectangle(5))
                                 .buildCompositionAndValues(self.patchLibrary)
                                 .composition.root;

  NSArray<DELayerHierarchyEdit *> *editScript = @[ [DELayerHierarchyEdit moveWithNode:4
                                                                           fromParent:1
                                                                            fromIndex:1
                                                                     fromMaskedLayers:NO
                                                                             toParent:1
                                                                              toIndex:3
                                                                       toMaskedLayers:NO] ];

  NSArray<DELayerHierarchyEdit *> *ee = [DELayerHierarchyDiff editScriptFrom:original.layerHierarchy.root
                                                                          to:updatedPatch.layerHierarchy.root];
  XCTAssertEqualObjects(ee, editScript);

  __block NSMutableArray<DELayerHierarchyEdit *> *result = [NSMutableArray array];
  [flattened applyEditScript:editScript
        withCurrentContainer:updatedPatch
                  mainLookup:OCMProtocolMock(@protocol(DEMainLookup))
                        each:^(DELayerHierarchyEdit *transformedEdit) {
                          [result addObject:transformedEdit];
                        }];

  NSArray<DELayerHierarchyEdit *> *expectedEditScript = @[ [DELayerHierarchyEdit moveWithNode:4
                                                                                   fromParent:1
                                                                                    fromIndex:2
                                                                             fromMaskedLayers:NO
                                                                                     toParent:1
                                                                                      toIndex:0
                                                                               toMaskedLayers:NO] ];

  XCTAssertEqualObjects(expectedEditScript, result);
  XCTAssertEqualObjects([updatedPatch.layerHierarchy reversed], flattened.layerHierarchy);
  XCTAssertEqual(4, flattened.layer.sublayers.count);

  DEFlattenedLayerHierarchyLayer *parent = [flattened layerWithIdentifier:@1];
  XCTAssertEqual(4, parent.sublayers.count);
  XCTAssertEqualObjects(@4, parent.sublayers[0].identifier);
  XCTAssertEqualObjects(@2, parent.sublayers[1].identifier);
  XCTAssertEqualObjects(@3, parent.sublayers[2].identifier);
  XCTAssertEqualObjects(@5, parent.sublayers[3].identifier);
}

- (void)
  test_ACoupleOfSublayers_MovingALayerToTheBottomOfTheSameParent_returnsTheTransformedEditScript_AndUpdatesTheLayerHierarchyProperty
{
  DERoot *const original = DTComposition(1)
                             .child(DTRectangle(2))
                             .child(DTRectangle(3))
                             .child(DTRectangle(4)) // moving
                             .child(DTRectangle(5))
                             .buildCompositionAndValues(self.patchLibrary)
                             .composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  DERoot *const updatedPatch = DTComposition(1)
                                 .child(DTRectangle(2))
                                 .child(DTRectangle(3))
                                 .child(DTRectangle(5))
                                 .child(DTRectangle(4))
                                 .buildCompositionAndValues(self.patchLibrary)
                                 .composition.root;

  NSArray<DELayerHierarchyEdit *> *editScript = @[ [DELayerHierarchyEdit moveWithNode:4
                                                                           fromParent:1
                                                                            fromIndex:1
                                                                     fromMaskedLayers:NO
                                                                             toParent:1
                                                                              toIndex:0
                                                                       toMaskedLayers:NO] ];

  NSArray<DELayerHierarchyEdit *> *ee = [DELayerHierarchyDiff editScriptFrom:original.layerHierarchy.root
                                                                          to:updatedPatch.layerHierarchy.root];
  XCTAssertEqualObjects(ee, editScript);

  __block NSMutableArray<DELayerHierarchyEdit *> *result = [NSMutableArray array];
  [flattened applyEditScript:editScript
        withCurrentContainer:updatedPatch
                  mainLookup:OCMProtocolMock(@protocol(DEMainLookup))
                        each:^(DELayerHierarchyEdit *transformedEdit) {
                          [result addObject:transformedEdit];
                        }];

  NSArray<DELayerHierarchyEdit *> *expectedEditScript = @[ [DELayerHierarchyEdit moveWithNode:4
                                                                                   fromParent:1
                                                                                    fromIndex:2
                                                                             fromMaskedLayers:NO
                                                                                     toParent:1
                                                                                      toIndex:3
                                                                               toMaskedLayers:NO] ];

  XCTAssertEqualObjects(expectedEditScript, result);
  XCTAssertEqualObjects([updatedPatch.layerHierarchy reversed], flattened.layerHierarchy);
  XCTAssertEqual(4, flattened.layer.sublayers.count);

  DEFlattenedLayerHierarchyLayer *parent = [flattened layerWithIdentifier:@1];
  XCTAssertEqual(4, parent.sublayers.count);
  XCTAssertEqualObjects(@2, parent.sublayers[0].identifier);
  XCTAssertEqualObjects(@3, parent.sublayers[1].identifier);
  XCTAssertEqualObjects(@5, parent.sublayers[2].identifier);
  XCTAssertEqualObjects(@4, parent.sublayers[3].identifier);
}

- (void)
  test_ACoupleOfSublayers_MovingALayerFromTheBottomToIndexOneOfTheSameParent_returnsTheTransformedEditScript_AndUpdatesTheLayerHierarchyProperty
{
  DERoot *const original = DTComposition(1)
                             .child(DTRectangle(2))
                             .child(DTRectangle(3))
                             .child(DTRectangle(4))
                             .child(DTRectangle(5)) // moving
                             .buildCompositionAndValues(self.patchLibrary)
                             .composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  DERoot *const updatedPatch = DTComposition(1)
                                 .child(DTRectangle(2))
                                 .child(DTRectangle(5))
                                 .child(DTRectangle(3))
                                 .child(DTRectangle(4))
                                 .buildCompositionAndValues(self.patchLibrary)
                                 .composition.root;

  NSArray<DELayerHierarchyEdit *> *editScript = @[ [DELayerHierarchyEdit moveWithNode:5
                                                                           fromParent:1
                                                                            fromIndex:0
                                                                     fromMaskedLayers:NO
                                                                             toParent:1
                                                                              toIndex:2
                                                                       toMaskedLayers:NO] ];

  NSArray<DELayerHierarchyEdit *> *ee = [DELayerHierarchyDiff editScriptFrom:original.layerHierarchy.root
                                                                          to:updatedPatch.layerHierarchy.root];
  XCTAssertEqualObjects(ee, editScript);

  __block NSMutableArray<DELayerHierarchyEdit *> *result = [NSMutableArray array];
  [flattened applyEditScript:editScript
        withCurrentContainer:updatedPatch
                  mainLookup:OCMProtocolMock(@protocol(DEMainLookup))
                        each:^(DELayerHierarchyEdit *transformedEdit) {
                          [result addObject:transformedEdit];
                        }];

  NSArray<DELayerHierarchyEdit *> *expectedEditScript = @[ [DELayerHierarchyEdit moveWithNode:5
                                                                                   fromParent:1
                                                                                    fromIndex:3
                                                                             fromMaskedLayers:NO
                                                                                     toParent:1
                                                                                      toIndex:1
                                                                               toMaskedLayers:NO] ];

  XCTAssertEqualObjects(expectedEditScript, result);
  XCTAssertEqualObjects([updatedPatch.layerHierarchy reversed], flattened.layerHierarchy);
  XCTAssertEqual(4, flattened.layer.sublayers.count);

  DEFlattenedLayerHierarchyLayer *parent = [flattened layerWithIdentifier:@1];
  XCTAssertEqual(4, parent.sublayers.count);
  XCTAssertEqualObjects(@2, parent.sublayers[0].identifier);
  XCTAssertEqualObjects(@5, parent.sublayers[1].identifier);
  XCTAssertEqualObjects(@3, parent.sublayers[2].identifier);
  XCTAssertEqualObjects(@4, parent.sublayers[3].identifier);
}

- (void)
  test_ACoupleOfSublayersAndAMaskedLayer_MovingAMaskFromTheTopToTheBottomOfTheSameParent_itMovesTheMaskedLayersWithIt
{
  DERoot *const original = DTComposition(1)
                             .child(DTRectangle(2) // moving
                                      .mask(DTRectangle(3))
                                      .mask(DTRectangle(5)))
                             .child(DTRectangle(4))
                             .buildCompositionAndValues(self.patchLibrary)
                             .composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  DERoot *const updatedPatch = DTComposition(1)
                                 .child(DTRectangle(4))
                                 .child(DTRectangle(2).mask(DTRectangle(3)).mask(DTRectangle(5)))
                                 .buildCompositionAndValues(self.patchLibrary)
                                 .composition.root;

  NSArray<DELayerHierarchyEdit *> *editScript = @[ [DELayerHierarchyEdit moveWithNode:2
                                                                           fromParent:1
                                                                            fromIndex:1
                                                                     fromMaskedLayers:NO
                                                                             toParent:1
                                                                              toIndex:0
                                                                       toMaskedLayers:NO] ];

  NSArray<DELayerHierarchyEdit *> *ee = [DELayerHierarchyDiff editScriptFrom:original.layerHierarchy.root
                                                                          to:updatedPatch.layerHierarchy.root];
  XCTAssertEqualObjects(ee, editScript);

  DEFlattenedLayerHierarchyLayer *parent = [flattened layerWithIdentifier:@1];
  XCTAssertEqual(4, parent.sublayers.count);
  XCTAssertEqualObjects(@3, parent.sublayers[0].identifier);
  XCTAssertEqualObjects(@5, parent.sublayers[1].identifier);
  XCTAssertEqualObjects(@2, parent.sublayers[2].identifier);
  XCTAssertEqualObjects(@4, parent.sublayers[3].identifier);

  __block NSMutableArray<DELayerHierarchyEdit *> *result = [NSMutableArray array];
  [flattened applyEditScript:editScript
        withCurrentContainer:updatedPatch
                  mainLookup:OCMProtocolMock(@protocol(DEMainLookup))
                        each:^(DELayerHierarchyEdit *transformedEdit) {
                          [result addObject:transformedEdit];
                        }];

  NSArray<DELayerHierarchyEdit *> *expectedEditScript = @[
    [DELayerHierarchyEdit moveWithNode:2
                            fromParent:1
                             fromIndex:2
                      fromMaskedLayers:NO
                              toParent:1
                               toIndex:3
                        toMaskedLayers:NO],
    [DELayerHierarchyEdit moveWithNode:5
                            fromParent:1
                             fromIndex:1
                      fromMaskedLayers:YES
                              toParent:1
                               toIndex:2
                        toMaskedLayers:YES],
    [DELayerHierarchyEdit moveWithNode:3
                            fromParent:1
                             fromIndex:0
                      fromMaskedLayers:YES
                              toParent:1
                               toIndex:1
                        toMaskedLayers:YES]
  ];

  XCTAssertEqualObjects(expectedEditScript, result);
  XCTAssertEqualObjects([updatedPatch.layerHierarchy reversed], flattened.layerHierarchy);
  XCTAssertEqual(4, flattened.layer.sublayers.count);

  parent = [flattened layerWithIdentifier:@1];
  XCTAssertEqual(4, parent.sublayers.count);
  XCTAssertEqualObjects(@4, parent.sublayers[0].identifier);
  XCTAssertEqualObjects(@3, parent.sublayers[1].identifier);
  XCTAssertEqualObjects(@5, parent.sublayers[2].identifier);
  XCTAssertEqualObjects(@2, parent.sublayers[3].identifier);
}

- (void)
  test_ACoupleOfSublayersAndAMaskedLayer_MovingAMaskFromTheBottomToTheTopOfTheSameParent_itMovesTheMaskedLayersWithIt
{
  DERoot *const original = DTComposition(1)
                             .child(DTRectangle(4))
                             .child(DTRectangle(6))
                             .child(DTRectangle(2) // moving
                                      .mask(DTRectangle(3))
                                      .mask(DTRectangle(5)))
                             .buildCompositionAndValues(self.patchLibrary)
                             .composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  DERoot *const updatedPatch = DTComposition(1)
                                 .child(DTRectangle(2).mask(DTRectangle(3)).mask(DTRectangle(5)))
                                 .child(DTRectangle(4))
                                 .child(DTRectangle(6))
                                 .buildCompositionAndValues(self.patchLibrary)
                                 .composition.root;

  NSArray<DELayerHierarchyEdit *> *editScript = @[ [DELayerHierarchyEdit moveWithNode:2
                                                                           fromParent:1
                                                                            fromIndex:0
                                                                     fromMaskedLayers:NO
                                                                             toParent:1
                                                                              toIndex:2
                                                                       toMaskedLayers:NO] ];

  NSArray<DELayerHierarchyEdit *> *ee = [DELayerHierarchyDiff editScriptFrom:original.layerHierarchy.root
                                                                          to:updatedPatch.layerHierarchy.root];
  XCTAssertEqualObjects(ee, editScript);

  DEFlattenedLayerHierarchyLayer *parent = [flattened layerWithIdentifier:@1];
  XCTAssertEqual(5, parent.sublayers.count);
  XCTAssertEqualObjects(@4, parent.sublayers[0].identifier);
  XCTAssertEqualObjects(@6, parent.sublayers[1].identifier);
  XCTAssertEqualObjects(@3, parent.sublayers[2].identifier);
  XCTAssertEqualObjects(@5, parent.sublayers[3].identifier);
  XCTAssertEqualObjects(@2, parent.sublayers[4].identifier);

  __block NSMutableArray<DELayerHierarchyEdit *> *result = [NSMutableArray array];
  [flattened applyEditScript:editScript
        withCurrentContainer:updatedPatch
                  mainLookup:OCMProtocolMock(@protocol(DEMainLookup))
                        each:^(DELayerHierarchyEdit *transformedEdit) {
                          [result addObject:transformedEdit];
                        }];

  NSArray<DELayerHierarchyEdit *> *expectedEditScript = @[
    [DELayerHierarchyEdit moveWithNode:2
                            fromParent:1
                             fromIndex:4
                      fromMaskedLayers:NO
                              toParent:1
                               toIndex:0
                        toMaskedLayers:NO],
    [DELayerHierarchyEdit moveWithNode:5
                            fromParent:1
                             fromIndex:4
                      fromMaskedLayers:YES
                              toParent:1
                               toIndex:0
                        toMaskedLayers:YES],
    [DELayerHierarchyEdit moveWithNode:3
                            fromParent:1
                             fromIndex:4
                      fromMaskedLayers:YES
                              toParent:1
                               toIndex:0
                        toMaskedLayers:YES]
  ];

  XCTAssertEqualObjects(expectedEditScript, result);
  XCTAssertEqualObjects([updatedPatch.layerHierarchy reversed], flattened.layerHierarchy);
  XCTAssertEqual(5, flattened.layer.sublayers.count);

  parent = [flattened layerWithIdentifier:@1];
  XCTAssertEqual(5, parent.sublayers.count);
  XCTAssertEqualObjects(@3, parent.sublayers[0].identifier);
  XCTAssertEqualObjects(@5, parent.sublayers[1].identifier);
  XCTAssertEqualObjects(@2, parent.sublayers[2].identifier);
  XCTAssertEqualObjects(@4, parent.sublayers[3].identifier);
  XCTAssertEqualObjects(@6, parent.sublayers[4].identifier);
}

- (void)test_ACoupleOfSublayersAndAMaskedLayer_MovingAMaskToTheBottomOfADifferentParent_itMovesTheMaskedLayersWithIt
{
  DERoot *const original = DTComposition(1)
                             .child(DTRectangle(2) // moving
                                      .mask(DTRectangle(3))
                                      .mask(DTRectangle(5)))
                             .child(DTGroup(4).child(DTRectangle(7)))
                             .buildCompositionAndValues(self.patchLibrary)
                             .composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  DERoot *const updatedPatch =
    DTComposition(1)
      .child(DTGroup(4).child(DTRectangle(7)).child(DTRectangle(2).mask(DTRectangle(3)).mask(DTRectangle(5))))
      .buildCompositionAndValues(self.patchLibrary)
      .composition.root;

  NSArray<DELayerHierarchyEdit *> *editScript = @[ [DELayerHierarchyEdit moveWithNode:2
                                                                           fromParent:1
                                                                            fromIndex:1
                                                                     fromMaskedLayers:NO
                                                                             toParent:4
                                                                              toIndex:0
                                                                       toMaskedLayers:NO] ];

  NSArray<DELayerHierarchyEdit *> *ee = [DELayerHierarchyDiff editScriptFrom:original.layerHierarchy.root
                                                                          to:updatedPatch.layerHierarchy.root];
  XCTAssertEqualObjects(ee, editScript);

  __block NSMutableArray<DELayerHierarchyEdit *> *result = [NSMutableArray array];
  [flattened applyEditScript:editScript
        withCurrentContainer:updatedPatch
                  mainLookup:OCMProtocolMock(@protocol(DEMainLookup))
                        each:^(DELayerHierarchyEdit *transformedEdit) {
                          [result addObject:transformedEdit];
                        }];

  NSArray<DELayerHierarchyEdit *> *expectedEditScript = @[
    [DELayerHierarchyEdit moveWithNode:2
                            fromParent:1
                             fromIndex:2
                      fromMaskedLayers:NO
                              toParent:4
                               toIndex:1
                        toMaskedLayers:NO],
    [DELayerHierarchyEdit moveWithNode:5
                            fromParent:1
                             fromIndex:1
                      fromMaskedLayers:YES
                              toParent:4
                               toIndex:1
                        toMaskedLayers:YES],
    [DELayerHierarchyEdit moveWithNode:3
                            fromParent:1
                             fromIndex:0
                      fromMaskedLayers:YES
                              toParent:4
                               toIndex:1
                        toMaskedLayers:YES]
  ];

  XCTAssertEqualObjects(expectedEditScript, result);
  XCTAssertEqualObjects([updatedPatch.layerHierarchy reversed], flattened.layerHierarchy);
  XCTAssertEqual(1, flattened.layer.sublayers.count);

  DEFlattenedLayerHierarchyLayer *from = [flattened layerWithIdentifier:@1];
  XCTAssertEqual(1, from.sublayers.count);
  XCTAssertEqualObjects(@4, from.sublayers[0].identifier);
  DEFlattenedLayerHierarchyLayer *to = [flattened layerWithIdentifier:@4];
  XCTAssertEqual(4, to.sublayers.count);
  XCTAssertEqualObjects(@7, to.sublayers[0].identifier);
  XCTAssertEqualObjects(@3, to.sublayers[1].identifier);
  XCTAssertEqualObjects(@5, to.sublayers[2].identifier);
  XCTAssertEqualObjects(@2, to.sublayers[3].identifier);
}

- (void)test_ACoupleOfSublayersAndAMaskedLayer_MovingAMaskToTheTopOfADifferentParent_itMovesTheMaskedLayersWithIt
{
  DERoot *const original = DTComposition(1)
                             .child(DTRectangle(2) // moving
                                      .mask(DTRectangle(3))
                                      .mask(DTRectangle(5)))
                             .child(DTGroup(4).child(DTRectangle(7)))
                             .buildCompositionAndValues(self.patchLibrary)
                             .composition.root;

  DEFlattenedLayerHierarchyModel *flattened = [self convertToFlattened:original];

  DERoot *const updatedPatch =
    DTComposition(1)
      .child(DTGroup(4).child(DTRectangle(2).mask(DTRectangle(3)).mask(DTRectangle(5))).child(DTRectangle(7)))
      .buildCompositionAndValues(self.patchLibrary)
      .composition.root;

  NSArray<DELayerHierarchyEdit *> *editScript = @[ [DELayerHierarchyEdit moveWithNode:2
                                                                           fromParent:1
                                                                            fromIndex:1
                                                                     fromMaskedLayers:NO
                                                                             toParent:4
                                                                              toIndex:1
                                                                       toMaskedLayers:NO] ];

  NSArray<DELayerHierarchyEdit *> *ee = [DELayerHierarchyDiff editScriptFrom:original.layerHierarchy.root
                                                                          to:updatedPatch.layerHierarchy.root];
  XCTAssertEqualObjects(ee, editScript);

  __block NSMutableArray<DELayerHierarchyEdit *> *result = [NSMutableArray array];
  [flattened applyEditScript:editScript
        withCurrentContainer:updatedPatch
                  mainLookup:OCMProtocolMock(@protocol(DEMainLookup))
                        each:^(DELayerHierarchyEdit *transformedEdit) {
                          [result addObject:transformedEdit];
                        }];

  NSArray<DELayerHierarchyEdit *> *expectedEditScript = @[
    [DELayerHierarchyEdit moveWithNode:2
                            fromParent:1
                             fromIndex:2
                      fromMaskedLayers:NO
                              toParent:4
                               toIndex:0
                        toMaskedLayers:NO],
    [DELayerHierarchyEdit moveWithNode:5
                            fromParent:1
                             fromIndex:1
                      fromMaskedLayers:YES
                              toParent:4
                               toIndex:0
                        toMaskedLayers:YES],
    [DELayerHierarchyEdit moveWithNode:3
                            fromParent:1
                             fromIndex:0
                      fromMaskedLayers:YES
                              toParent:4
                               toIndex:0
                        toMaskedLayers:YES]
  ];

  XCTAssertEqualObjects(expectedEditScript, result);
  XCTAssertEqualObjects([updatedPatch.layerHierarchy reversed], flattened.layerHierarchy);
  XCTAssertEqual(1, flattened.layer.sublayers.count);

  DEFlattenedLayerHierarchyLayer *from = [flattened layerWithIdentifier:@1];
  XCTAssertEqual(1, from.sublayers.count);
  XCTAssertEqualObjects(@4, from.sublayers[0].identifier);
  DEFlattenedLayerHierarchyLayer *to = [flattened layerWithIdentifier:@4];
  XCTAssertEqual(4, to.sublayers.count);
  XCTAssertEqualObjects(@3, to.sublayers[0].identifier);
  XCTAssertEqualObjects(@5, to.sublayers[1].identifier);
  XCTAssertEqualObjects(@2, to.sublayers[2].identifier);
  XCTAssertEqualObjects(@7, to.sublayers[3].identifier);
}

#pragma mark - Helpers

- (DEFlattenedLayerHierarchyModel *)convertToFlattened:(DERoot *)originalRoot
{
  DELayerHierarchy *layerHierarchy = originalRoot.layerHierarchy;

  // none of the tests use component instances so no need for the main lookup.
  DEFlattenedLayerHierarchyModel *flattened =
    [[DEFlattenedLayerHierarchyModel alloc] initWithLayerHierarchyModel:layerHierarchy
                                                             patchGraph:originalRoot.patchGraph
                                                           lockedLayers:[NSSet set]
                                                             mainLookup:OCMProtocolMock(@protocol(DEMainLookup))];
  return flattened;
}

@end
