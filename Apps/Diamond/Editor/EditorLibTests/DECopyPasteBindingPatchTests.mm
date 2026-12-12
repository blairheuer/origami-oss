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

#import <EditorLib/DEPastePatchInfo.h>
#import <EditorTestInfra/DETestEditor.h>
#import <Model/DECommonPatches.h>
#import <Model/DEComposition.h>
#import <Model/DEConnectionModel.h>
#import <Model/DELayer+Utils.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchPasteboard.h>
#import <Model/DEPortBindingsState.h>
#import <Model/DEPortModel.h>
#import <Utils/NSArray+DAdditions.h>

/*
 * Tests creates a document with the following structure:
                                     +-------------------+
                                     | Layer1            |
   +--------------+                  |                   |
   | Opacity      +------------------+ * Opacity         |
   | Binding      |                  |                   |
   |              |              +---+ * PosX  * PosY    |
   +--------------+              |   |                   |
                                 |   |                   |
   +--------------+    +---------+   |                   |
   | PosX         |    |        ||   |                   |
   | Binding      +----+ * X   *++   |                   |
   |              |    |        |    |                   |
   +--------------+    | * Y    |    |                   |
                       |        |    |                   |
                       | * Z    |    |                   |
                       |        |    |                   |
                       |        |    |                   |
                       | Hidden |    +-------------------------+
                       +--------+          | Sublayer1         |
                                           |                   |
                               +-----------+ * Color           |
                +--------------+           |                   |
                | Color       ||           |                   |
                | Binding     ++           |                   |
                |             |            |                   |
                +-------------+            |                   |
                                           |                   |
                                           |                   |
                                           |                   |
                                           |                   |
                                           |                   |
                                           |                   |
                                           |                   |
                                           |                   |
                                           +-------------------+
 */

static const DEIdentifier kTestLayer1 = 15421;
static const DEIdentifier kTestSublayer1 = 17883;

@interface DECopyPasteBindingPatchTests : XCTestCase

@end

@implementation DECopyPasteBindingPatchTests {
  DETestEditor *_testEditor;
}

- (DEComposition *)composition
{
  return _testEditor.editor.modelController.composition;
}

- (void)setUp
{
  [super setUp];

  DTComposition c = DTComposition()
                      .child(DTGroup(kTestLayer1).size(DTSize(375., 667.)).child(DTRectangle(kTestSublayer1)))
                      .child(DTBinding({.patch = kTestLayer1, .port = "Position", .componentIndex = 0}))
                      .child(DTBinding({.patch = kTestLayer1, .port = "Opacity"}))
                      .child(DTBinding({.patch = kTestSublayer1, .port = "Color"}));

  NSError *error = nil;
  _testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
}

- (void)testCopyingLayer1WithOpacityBindingShouldCopyBinding
{
  DEPatchInstance *layer = [self.composition.root findPatchWithIdentifier:kTestLayer1];
  DEPatchInstance *sublayer = [self.composition.root findPatchWithIdentifier:kTestSublayer1];
  DEPatchInstance *binding = [self findBindingForLayer:layer bindingPortName:@"Opacity"];
  NSArray *identifiersToCopy = @[ @(layer.identifier), @(binding.identifier) ];

  DEPastePatchInfo *copyInfo = [_testEditor.editor copy:identifiersToCopy];

  NSSet<NSNumber *> *identifiers =
    [copyInfo.patchPasteboard.graph.patches mapToSet:^id _Nullable(DEPatchInstance *_Nonnull instance) {
      return @(instance.identifier);
    }];

  NSSet *expected = [NSSet setWithObjects:@(layer.identifier), @(sublayer.identifier), @(binding.identifier), nil];
  XCTAssertNotNil(layer);
  XCTAssertNotNil(sublayer);
  XCTAssertNotNil(binding);
  XCTAssertEqualObjects(identifiers, expected);
}

- (void)testCopyingLayer1WithPosXBindingShouldCopyBindingAndHiddenVectorPatch
{
  DEPatchInstance *layer = [self.composition.root findPatchWithIdentifier:kTestLayer1];
  DEPatchInstance *sublayer = [self.composition.root findPatchWithIdentifier:kTestSublayer1];
  DEPatchInstance *binding = [self findBindingForLayer:layer bindingPortName:@"Position X"];
  DEPatchInstance *hiddenVecPatch = [self findHiddenVectorPatchForBinding:binding];
  NSArray<NSNumber *> *identifiersToCopy = @[ @(layer.identifier), @(binding.identifier) ];

  DEPastePatchInfo *copyInfo = [_testEditor.editor copy:identifiersToCopy];

  NSSet<NSNumber *> *identifiers =
    [copyInfo.patchPasteboard.graph.patches mapToSet:^id _Nullable(DEPatchInstance *_Nonnull instance) {
      return @(instance.identifier);
    }];

  NSSet<NSNumber *> *expected = [NSSet
    setWithArray:@[ @(layer.identifier), @(binding.identifier), @(hiddenVecPatch.identifier), @(sublayer.identifier) ]];
  XCTAssertNotNil(layer);
  XCTAssertNotNil(sublayer);
  XCTAssertNotNil(binding);
  XCTAssertNotNil(hiddenVecPatch);
  XCTAssertEqualObjects(identifiers, expected);
}

// If you copy a binding without the actual layer selected then the copyable set should be empty.
- (void)testCopyingBindingWithoutLayerShouldNotCopyBinding
{
  DEPatchInstance *layer = [self.composition.root findPatchWithIdentifier:kTestLayer1];
  DEPatchInstance *binding = [self findBindingForLayer:layer bindingPortName:@"Opacity"];
  NSArray<NSNumber *> *identifiersToCopy = @[ @(binding.identifier) ];

  DEPastePatchInfo *copyInfo = [_testEditor.editor copy:identifiersToCopy];

  NSSet<NSNumber *> *identifiers =
    [copyInfo.patchPasteboard.graph.patches mapToSet:^id _Nullable(DEPatchInstance *_Nonnull instance) {
      return @(instance.identifier);
    }];

  NSSet<NSNumber *> *expected = [NSSet new];
  XCTAssertNotNil(layer);
  XCTAssertNotNil(binding);
  XCTAssertEqualObjects(identifiers, expected);
}

- (void)testCopyingLayerAndSublayerAndSublayerBindingShouldCopy
{
  DEPatchInstance *layer = [self.composition.root findPatchWithIdentifier:kTestLayer1];
  DEPatchInstance *sublayer = [self.composition.root findPatchWithIdentifier:kTestSublayer1];
  DEPatchInstance *opacityBinding = [self findBindingForLayer:layer bindingPortName:@"Opacity"];
  DEPatchInstance *colorBinding = [self findBindingForLayer:sublayer bindingPortName:@"Color"];
  NSArray<NSNumber *> *identifiersToCopy =
    @[ @(layer.identifier), @(sublayer.identifier), @(opacityBinding.identifier), @(colorBinding.identifier) ];

  DEPastePatchInfo *copyInfo = [_testEditor.editor copy:identifiersToCopy];

  NSSet<NSNumber *> *identifiers =
    [copyInfo.patchPasteboard.graph.patches mapToSet:^id _Nullable(DEPatchInstance *_Nonnull instance) {
      return @(instance.identifier);
    }];
  NSSet<NSNumber *> *expected = [NSSet setWithObjects:@(layer.identifier),
                                                      @(sublayer.identifier),
                                                      @(opacityBinding.identifier),
                                                      @(colorBinding.identifier),
                                                      nil];
  XCTAssertNotNil(layer);
  XCTAssertNotNil(sublayer);
  XCTAssertNotNil(opacityBinding);
  XCTAssertNotNil(colorBinding);
  XCTAssertEqualObjects(identifiers, expected);
}

#pragma mark - Helpers

- (DEPatchInstance *)findBindingForLayer:(DEPatchInstance *)layer bindingPortName:(NSString *)bindingPortName
{
  return [self.composition.root.patchGraph.patches
    de_firstObjectPassingTest:^BOOL(DEPatchInstance *patchInstance, NSUInteger idx, BOOL *stop) {
      return patchInstance.type == DEPatchTypeNormal &&
        [patchInstance.prototype isEqualToString:DEPatchPrototypeLayerBinding] &&
        patchInstance.editorData.layerId == layer.identifier &&
        [[patchInstance.inputs.firstObject name] isEqualToString:bindingPortName];
    }];
}

- (DEPatchInstance *)findHiddenVectorPatchForBinding:(DEPatchInstance *)binding
{
  DEPatchInstance *vecPatch = [self.composition.root.patchGraph.patches
    de_firstObjectPassingTest:^BOOL(DEPatchInstance *patchInstance, NSUInteger idx, BOOL *stop) {
      BOOL isVectorPatch = patchInstance.type == DEPatchTypeNormal && [patchInstance isHiddenVecBindingPatch];
      if (!isVectorPatch) {
        return NO;
      }
      // Check if this is connected to our binding
      DEConnectionModel *connectionFromBinding =
        [self.composition.root findConnectionsFromOutputPort:binding.firstOutputPortID].firstObject;
      return (connectionFromBinding && connectionFromBinding.toPatch == patchInstance.identifier);
    }];
  return vecPatch;
}

@end
