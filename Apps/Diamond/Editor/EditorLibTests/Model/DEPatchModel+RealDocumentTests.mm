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

#import <EditorTestInfra/DEPatchLibrary+TestUtils.h>
#import <EditorTestInfra/DETestEditor.h>
#import <Model/DECommonPatches.h>
#import <Model/DEComponentUpgradeResult.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/core/didentifier_component_mapping.h>
#import <diamond/foundation/builtins.h>

using namespace diamond::engine;

@interface DEPatchModelRealDocumentTests : XCTestCase
@end

@implementation DEPatchModelRealDocumentTests

- (void)testDeconstructingNormalPatchesWithPublishedInputsAndOutputs
{
  const PatchID mainComponentID = DEIdentifierCreate();
  const PatchID mainSplitterID = DEIdentifierCreate();
  const PortID mainInputID = DEIdentifierCreate();
  const PortID mainOutputID = DEIdentifierCreate();
  const PatchID instanceID = DEIdentifierCreate();
  const PatchID inputSplitterID = DEIdentifierCreate();
  const PatchID outputSplitterID = DEIdentifierCreate();

  DTComposition initialComposition =
    DTComposition()
      .mainComponent(DTMainComponent("New Group", mainComponentID)
                       .input({.name = "Input", .tag = 101, .type = Type::FLOAT, .groupPatchID = mainInputID})
                       .output({.name = "Output", .tag = 201, .type = Type::FLOAT, .groupPatchID = mainOutputID})
                       .child(DTSplitter(Type::FLOAT, "Splitter", mainSplitterID))
                       .connect({.from = {.patch = mainInputID, .tag = DESplitterPortTagResult},
                                 .to = {.patch = mainSplitterID, .tag = DESplitterPortTagInput}})
                       .connect({.from = {.patch = mainSplitterID, .tag = DESplitterPortTagResult},
                                 .to = {.patch = mainOutputID, .tag = DESplitterPortTagInput}}))
      .child(DTPatchComponentInstance("New Group", instanceID))
      .child(DTSplitter(Type::FLOAT, "Splitter", inputSplitterID))
      .child(DTSplitter(Type::FLOAT, "Splitter", outputSplitterID))
      .connect(
        {.from = {.patch = inputSplitterID, .tag = DESplitterPortTagResult}, .to = {.patch = instanceID, .tag = 101}})
      .connect({
        .from = {.patch = instanceID, .tag = 201},
        .to = {.patch = outputSplitterID, .tag = DESplitterPortTagInput},
      });

  NSError *error;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:initialComposition test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DERoot *root = testEditor.modelController.composition.root;

  DEPatchInstance *group = [self findFirstSubpatchIn:root named:@"New Group"];
  XCTAssertNotNil(group);

  const PatchID splitterInsideGroupID =
    DIdentifierComponentMapToInstance(group.identifier, mainComponentID, mainSplitterID);
  XCTAssertNotEqual(IDInvalid, splitterInsideGroupID);

  // Deconstruct the instance
  DERoot *newModel = [root modelByDeconstructingInstanceWithIdentifier:group.identifier
                                                            mainLookup:testEditor.modelController.mainLookup
                                                     staticValueReader:testEditor.modelController.portValuesManager
                                                      outAddedPatchIDs:nil]
                       .upgradedRootPatch;
  XCTAssertNotNil(newModel);
  XCTAssertEqual(newModel.patchGraph.patches.count, 3, @"Expected 3 subpatches after ungrouping");

  // Make sure input/output patches were removed during ungrouping
  XCTAssertNil([self findFirstSubpatchIn:newModel ofPrototype:DEPatchPrototypeGroupInput]);
  XCTAssertNil([self findFirstSubpatchIn:newModel ofPrototype:DEPatchPrototypeGroupOutput]);

  // Make sure we still have the patch from the group
  DEPatchInstance *ungroupedPatch = [self findFirstSubpatchIn:newModel identifier:splitterInsideGroupID];
  XCTAssertNotNil(ungroupedPatch);

  // Make sure everything is connected OK
  DEConnectionModel *toUngroupedPatch = [newModel findConnectionToInputPort:ungroupedPatch.firstInputPortID];
  XCTAssertNotNil(toUngroupedPatch);

  NSArray<DEConnectionModel *> *fromUngroupedPatch =
    [newModel findConnectionsFromOutputPort:ungroupedPatch.firstOutputPortID];
  XCTAssertNotNil(fromUngroupedPatch);
  XCTAssertEqual(fromUngroupedPatch.count, 1, @"Only expected 1 output connection");
}

#pragma mark - Helpers

- (DEPatchInstance *)findFirstSubpatchIn:(DEPatchContainer *)parent named:(NSString *)name
{
  return [parent.patchGraph.patches
    de_firstObjectPassingTest:^BOOL(DEPatchInstance *_Nonnull subpatch, NSUInteger idx, BOOL *stop) {
      return [subpatch.name isEqualToString:name];
    }];
}

- (DEPatchInstance *)findFirstSubpatchIn:(DEPatchContainer *)parent identifier:(DEIdentifier)identifier
{
  return [parent.patchGraph.patches
    de_firstObjectPassingTest:^BOOL(DEPatchInstance *_Nonnull subpatch, NSUInteger idx, BOOL *stop) {
      return subpatch.identifier == identifier;
    }];
}

- (DEPatchInstance *)findFirstSubpatchIn:(DEPatchContainer *)parent ofPrototype:(NSString *)prototype
{
  return [parent.patchGraph.patches
    de_firstObjectPassingTest:^BOOL(DEPatchInstance *_Nonnull subpatch, NSUInteger idx, BOOL *stop) {
      return [subpatch.prototype isEqualToString:prototype];
    }];
}

@end
