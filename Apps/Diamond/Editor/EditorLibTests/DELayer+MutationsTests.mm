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

#import <EditorRemodel/DEEditorFocus.h>
#import <EditorTestInfra/DEPatchLibrary+TestUtils.h>
#import <EditorTestInfra/DERealBuiltinTestCase.h>
#import <EditorTestInfra/DETestEditor.h>
#import <Model/DECommonPatches.h>
#import <Model/DELayer+Mutations.h>
#import <Model/DELayer+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEMainLookup.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Utils.h>
#import <Utils/DPair.h>
#import <diamond/foundation/builtins_generated.h>

@interface DELayer_MutationsTests : DERealBuiltinTestCase <DEMainLookup>

@end

@implementation DELayer_MutationsTests

static DERoot *_rootFrom(DTComposition c)
{
  return c.buildCompositionAndValues([DEPatchLibrary readOnlyTestPatchLibrary]).composition.root;
}

template <typename T> static DPair<DEPatchInstance *, DELayer *> *_layerInsertionFrom(T p)
{
  DTComposition c = DTComposition().child(p);
  auto root = _rootFrom(c);
  DEPatchInstance *instance = [root findPatchWithIdentifier:p.identifier()];
  DELayer *identifier = [root.layerHierarchy find:p.identifier()];
  if (!instance || !identifier) {
    XCTAssertThrows(@"instance or identifier can't be nil");
  }
  return [DPair newWithFirst:instance second:identifier];
}

static DPair<DERoot *, DELayer *> *_layerInsertionFrom(DTComposition c)
{
  auto root = _rootFrom(c);
  auto layerHierarchy = [[DELayer alloc] initWithIdentifier:DEIdentifierInvalid
                                                  sublayers:root.layerHierarchy.root.sublayers
                                               maskedLayers:root.layerHierarchy.root.maskedLayers];

  return [DPair newWithFirst:root second:layerHierarchy];
}

static NSArray<DEPatchInstance *> *allPatchInstances(DEPatchContainer *originalPatch, DEPatchInstance *insertionPatch)
{
  NSMutableArray<DEPatchInstance *> *patchInstances = [NSMutableArray new];
  [patchInstances addObjectsFromArray:originalPatch.patchGraph.patches];
  [patchInstances addObject:insertionPatch];
  return [patchInstances copy];
}

static NSArray<DEPatchInstance *> *allPatchInstances(DEPatchContainer *originalPatch, DEPatchContainer *container)
{
  NSMutableArray<DEPatchInstance *> *patchInstances = [NSMutableArray new];
  [patchInstances addObjectsFromArray:originalPatch.patchGraph.patches];
  [patchInstances addObjectsFromArray:container.patchGraph.patches];
  return [patchInstances copy];
}

#pragma mark - DEMainLookup

- (nullable DEComponentAndValues *)componentAndValuesForInstance:(DEComponentInstance *)componentInstance
{
  static DEComponentAndValues *screenMain = nil;
  if (screenMain == nil) {
    // Make a composition with a screen to grab the main and cache.
    DEComposition *composition = DTComposition(1)
                                   .child(DTScreen(1000))
                                   .buildCompositionAndValues([DEPatchLibrary readOnlyTestPatchLibrary])
                                   .composition;
    screenMain = [composition externalComponentWithPrototype:DEPatchPrototypeScreenTest];
  }

  // If the instance is a screen, return our main.
  if ([componentInstance.prototype isEqualToString:DEPatchPrototypeScreenTest]) {
    return screenMain;
  }
  return nil;
}

- (nullable DEComponent *)componentForInstance:(DEComponentInstance *)componentInstance
{
  static DEComponent *screenMain = nil;
  if (screenMain == nil) {
    // Make a composition with a screen to grab the main and cache.
    DEComposition *composition = DTComposition(1)
                                   .child(DTScreen(1000))
                                   .buildCompositionAndValues([DEPatchLibrary readOnlyTestPatchLibrary])
                                   .composition;
    screenMain = [composition externalComponentWithPrototype:DEPatchPrototypeScreenTest].component;
  }

  // If the instance is a screen, return our main.
  if ([componentInstance.prototype isEqualToString:DEPatchPrototypeScreenTest]) {
    return screenMain;
  }
  return nil;
}

#pragma mark - Insertion - Single Layer onto Single Layer

- (void)testInsertRectangleLayerIntoEmpty
{
  // Original: Empty
  DEPatchContainer *const original = _rootFrom(DTComposition(1));

  // Inserting: Single Rectangle onto Empty
  auto insertion = _layerInsertionFrom(DTRectangle(1000));

  NSArray<NSNumber *> *const selection = @[];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1).child(DTRectangle(1000)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Rectangle should insert INSIDE empty layer hierarchy.");
}

- (void)testInsertGroupLayerIntoEmpty
{
  // Original: Empty
  DEPatchContainer *const original = _rootFrom(DTComposition(1));

  // Inserting: Single Group onto Empty
  auto insertion = _layerInsertionFrom(DTGroup(1000));
  NSArray<NSNumber *> *const selection = @[];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1).child(DTGroup(1000)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Group should insert INSIDE empty layer hierarchy.");
}

- (void)testInsertArtboardLayerIntoEmpty
{
  // Original: Empty
  DEPatchContainer *const original = _rootFrom(DTComposition(1));

  // Inserting: Single Artboard onto Empty
  auto insertion = _layerInsertionFrom(DTScreen(1000));
  NSArray<NSNumber *> *const selection = @[];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1).child(DTScreen(1000)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Artboard should insert INSIDE empty layer hierarchy.");
}

- (void)testInsertRectangleLayerWithoutSelection
{
  // Original: List of Rectangles
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTRectangle(2000)).child(DTRectangle(2001)).child(DTRectangle(2002)));

  // Inserting: Single Rectangle 1000
  auto insertion = _layerInsertionFrom(DTRectangle(1000));
  NSArray<NSNumber *> *const selection = @[];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTRectangle(1000)) // Insertion
                                                 .child(DTRectangle(2000))
                                                 .child(DTRectangle(2001))
                                                 .child(DTRectangle(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Rectangle should insert ABOVE selected Rectangle.");
}

- (void)testInsertGroupLayerWithoutSelection
{
  // Original: List of Rectangles
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTRectangle(2000)).child(DTRectangle(2001)).child(DTRectangle(2002)));

  // Inserting: Single Group 1000
  auto insertion = _layerInsertionFrom(DTGroup(1000));
  NSArray<NSNumber *> *const selection = @[];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTGroup(1000)) // Insertion
                                                 .child(DTRectangle(2000))
                                                 .child(DTRectangle(2001))
                                                 .child(DTRectangle(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Group should insert ABOVE selected Rectangle.");
}

- (void)testInsertArtboardLayerWithoutSelection
{
  // Original: List of Rectangles
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTRectangle(2000)).child(DTRectangle(2001)).child(DTRectangle(2002)));

  // Inserting: Single Artboard 1000
  auto insertion = _layerInsertionFrom(DTScreen(1000));
  NSArray<NSNumber *> *const selection = @[];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTScreen(1000)) // Insertion
                                                 .child(DTRectangle(2000))
                                                 .child(DTRectangle(2001))
                                                 .child(DTRectangle(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Artboard should insert ABOVE selected Rectangle.");
}

- (void)testInsertRectangleLayerOntoRectangleLayer
{
  // Original: List of Rectangles
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTRectangle(2000)).child(DTRectangle(2001)).child(DTRectangle(2002)));

  // Inserting: Single Rectangle 1000 onto Rectangle 2001
  auto insertion = _layerInsertionFrom(DTRectangle(1000));
  NSArray<NSNumber *> *const selection = @[ @2001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTRectangle(2000))
                                                 .child(DTRectangle(1000)) // Insertion
                                                 .child(DTRectangle(2001)) // Selection
                                                 .child(DTRectangle(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Rectangle should insert ABOVE selected Rectangle.");
}

- (void)testInsertGroupLayerOntoRectangleLayer
{
  // Original: List of Rectangles
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTRectangle(2000)).child(DTRectangle(2001)).child(DTRectangle(2002)));

  // Inserting: Single Group 1000 onto Rectangle 2001
  auto insertion = _layerInsertionFrom(DTGroup(1000));
  NSArray<NSNumber *> *const selection = @[ @2001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTRectangle(2000))
                                                 .child(DTGroup(1000)) // Insertion
                                                 .child(DTRectangle(2001)) // Selection
                                                 .child(DTRectangle(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Group should insert ABOVE selected Rectangle.");
}

- (void)testInsertArtboardLayerOntoRectangleLayer
{
  // Original: List of Rectangles
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTRectangle(2000)).child(DTRectangle(2001)).child(DTRectangle(2002)));

  // Inserting: Single Artboard 1000 onto Rectangle 2001
  auto insertion = _layerInsertionFrom(DTScreen(1000));
  NSArray<NSNumber *> *const selection = @[ @2001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTRectangle(2000))
                                                 .child(DTScreen(1000)) // Insertion
                                                 .child(DTRectangle(2001)) // Selection
                                                 .child(DTRectangle(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Artboard should insert ABOVE selected Rectangle.");
}

- (void)testInsertRectangleLayerOntoGroupLayer
{
  // Original: List of Groups
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTGroup(2000)).child(DTGroup(2001)).child(DTGroup(2002)));

  // Inserting: Single Rectangle 1000 onto Group 2001
  auto insertion = _layerInsertionFrom(DTRectangle(1000));
  NSArray<NSNumber *> *const selection = @[ @2001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTGroup(2000))
                                                 .child(DTGroup(2001) // Selection
                                                          .child(DTRectangle(1000)) // Insertion
                                                        )
                                                 .child(DTGroup(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Rectangle should insert ABOVE selected Group.");
}

- (void)testInsertGroupLayerOntoGroupLayer
{
  // Original: List of Groups
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTGroup(2000)).child(DTGroup(2001)).child(DTGroup(2002)));

  // Inserting: Single Group 1000 onto Group 2001
  auto insertion = _layerInsertionFrom(DTGroup(1000));
  NSArray<NSNumber *> *const selection = @[ @2001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTGroup(2000))
                                                 .child(DTGroup(2001) // Selection
                                                          .child(DTGroup(1000)) // Insertion
                                                        )
                                                 .child(DTGroup(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Group should insert ABOVE selected Group.");
}

- (void)testInsertArtboardLayerOntoGroupLayer
{
  // Original: List of Groups
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTGroup(2000)).child(DTGroup(2001)).child(DTGroup(2002)));

  // Inserting: Single Artboard 1000 onto Group 2001
  auto insertion = _layerInsertionFrom(DTScreen(1000));
  NSArray<NSNumber *> *const selection = @[ @2001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTGroup(2000))
                                                 .child(DTScreen(1000)) // Insertion
                                                 .child(DTGroup(2001)) // Selection
                                                 .child(DTGroup(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Artboard should insert ABOVE selected Group.");
}

- (void)testInsertRectangleLayerOntoArtboardLayer
{
  // Original: List of Artboards
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTScreen(2000)).child(DTScreen(2001)).child(DTScreen(2002)));

  // Inserting: Single Rectangle 1000 onto Artboard 2001
  auto insertion = _layerInsertionFrom(DTRectangle(1000));
  NSArray<NSNumber *> *const selection = @[ @2001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTScreen(2000))
                                                 .child(DTScreen(2001) // Selection
                                                          .child(DTScreen(1000))) // Insertion
                                                 .child(DTScreen(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Rectangle should insert INSIDE selected Artboard.");
}

- (void)testInsertGroupLayerOntoArtboardLayer
{
  // Original: List of Artboards
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTScreen(2000)).child(DTScreen(2001)).child(DTScreen(2002)));

  // Inserting: Single Group 1000 onto Artboard 2001
  auto insertion = _layerInsertionFrom(DTGroup(1000));
  NSArray<NSNumber *> *const selection = @[ @2001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTScreen(2000))
                                                 .child(DTScreen(2001) // Selection
                                                          .child(DTGroup(1000))) // Insertion
                                                 .child(DTScreen(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Group should insert INSIDE selected Artboard.");
}

- (void)testInsertArtboardLayerOntoArtboardLayer
{
  // Original: List of Artboards
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTScreen(2000)).child(DTScreen(2001)).child(DTScreen(2002)));

  // Inserting: Single Artboard 1000 onto Artboard 2001
  auto insertion = _layerInsertionFrom(DTScreen(1000));
  NSArray<NSNumber *> *const selection = @[ @2001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTScreen(2000))
                                                 .child(DTScreen(1000)) // Insertion
                                                 .child(DTScreen(2001)) // Selection
                                                 .child(DTScreen(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Artboard should insert ABOVE selected Artboard.");
}

- (void)testInsertRectangleLayerOntoMaskRectangleLayer
{
  // Original: List of Rectangles with one as mask
  DEPatchContainer *const original = _rootFrom(DTComposition(1)
                                                 .child(DTRectangle(2000))
                                                 .child(DTRectangle(2001).mask(DTRectangle(3000))) // Masked Layer
                                                 .child(DTRectangle(2002)));

  // Inserting: Single Rectangle 1000 onto Mask Rectangle 2001
  auto insertion = _layerInsertionFrom(DTRectangle(1000));
  NSArray<NSNumber *> *const selection = @[ @2001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTRectangle(2000))
                                                 .child(DTRectangle(1000)) // Insertion
                                                 .child(DTRectangle(2001) // Selection
                                                          .mask(DTRectangle(3000))) // Masked Layer
                                                 .child(DTRectangle(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(
    result, expected.layerHierarchy.root, @"Rectangle should insert ABOVE selected Mask Rectangle.");
}

- (void)testInsertGroupLayerOntoMaskRectangleLayer
{
  // Original: List of Rectangles with one as mask
  DEPatchContainer *const original = _rootFrom(DTComposition(1)
                                                 .child(DTRectangle(2000))
                                                 .child(DTRectangle(2001).mask(DTRectangle(3000))) // Masked Layer
                                                 .child(DTRectangle(2002)));

  // Inserting: Single Group 1000 onto Mask Rectangle 2001
  auto insertion = _layerInsertionFrom(DTGroup(1000));
  NSArray<NSNumber *> *const selection = @[ @2001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTRectangle(2000))
                                                 .child(DTGroup(1000)) // Insertion
                                                 .child(DTRectangle(2001) // Selection
                                                          .mask(DTRectangle(3000))) // Masked Layer
                                                 .child(DTRectangle(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Group should insert ABOVE selected Mask Rectangle.");
}

- (void)testInsertArtboardLayerOntoMaskRectangleLayer
{
  // Original: List of Rectangles with one as mask
  DEPatchContainer *const original = _rootFrom(DTComposition(1)
                                                 .child(DTRectangle(2000))
                                                 .child(DTRectangle(2001).mask(DTRectangle(3000))) // Masked Layer
                                                 .child(DTRectangle(2002)));

  // Inserting: Single Artboard 1000 onto Mask Rectangle 2001
  auto insertion = _layerInsertionFrom(DTScreen(1000));
  NSArray<NSNumber *> *const selection = @[ @2001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTRectangle(2000))
                                                 .child(DTScreen(1000)) // Insertion
                                                 .child(DTRectangle(2001) // Selection
                                                          .mask(DTRectangle(3000))) // Masked Layer
                                                 .child(DTRectangle(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Artboard should insert ABOVE selected Mask Rectangle.");
}

- (void)testInsertRectangleLayerOntoMaskGroupLayer
{
  // Original: List of Groups with one as mask
  DEPatchContainer *const original = _rootFrom(DTComposition(1)
                                                 .child(DTGroup(2000))
                                                 .child(DTGroup(2001).mask(DTRectangle(3000))) // Masked Layer
                                                 .child(DTGroup(2002)));

  // Inserting: Single Rectangle 1000 onto Mask Group 2001
  auto insertion = _layerInsertionFrom(DTRectangle(1000));
  NSArray<NSNumber *> *const selection = @[ @2001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTGroup(2000))
                                                 .child(DTGroup(2001) // Selection
                                                          .child(DTRectangle(1000)) // Insertion
                                                          .mask(DTRectangle(3000))) // Masked Layer
                                                 .child(DTGroup(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Rectangle should insert ABOVE selected Mask Group.");
}

- (void)testInsertGroupLayerOntoMaskGroupLayer
{
  // Original: List of Groups with one as mask
  DEPatchContainer *const original = _rootFrom(DTComposition(1)
                                                 .child(DTGroup(2000))
                                                 .child(DTGroup(2001).mask(DTRectangle(3000))) // Masked Layer
                                                 .child(DTGroup(2002)));

  // Inserting: Single Group 1000 onto Mask Group 2001
  auto insertion = _layerInsertionFrom(DTGroup(1000));
  NSArray<NSNumber *> *const selection = @[ @2001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTGroup(2000))
                                                 .child(DTGroup(2001) // Selection
                                                          .child(DTGroup(1000)) // Insertion
                                                          .mask(DTRectangle(3000))) // Masked Layer
                                                 .child(DTGroup(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Group should insert ABOVE selected Mask Group.");
}

- (void)testInsertArtboardLayerOntoMaskGroupLayer
{
  // Original: List of Groups with one as mask
  DEPatchContainer *const original = _rootFrom(DTComposition(1)
                                                 .child(DTGroup(2000))
                                                 .child(DTGroup(2001).mask(DTRectangle(3000))) // Masked Layer
                                                 .child(DTGroup(2002)));

  // Inserting: Single Artboard 1000 onto Mask Group 2001
  auto insertion = _layerInsertionFrom(DTScreen(1000));
  NSArray<NSNumber *> *const selection = @[ @2001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTGroup(2000))
                                                 .child(DTScreen(1000)) // Insertion
                                                 .child(DTGroup(2001) // Selection
                                                          .mask(DTRectangle(3000))) // Masked Layer
                                                 .child(DTGroup(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Artboard should insert ABOVE selected Mask Group.");
}

- (void)testInsertRectangleLayerOntoMaskArtboardLayer
{
  // Original: List of Artboards with one as mask
  DEPatchContainer *const original = _rootFrom(DTComposition(1)
                                                 .child(DTScreen(2000))
                                                 .child(DTScreen(2001).mask(DTRectangle(3000))) // Masked Layer
                                                 .child(DTScreen(2002)));

  // Inserting: Single Rectangle 1000 onto Mask Artboard 2001
  auto insertion = _layerInsertionFrom(DTRectangle(1000));
  NSArray<NSNumber *> *const selection = @[ @2001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTScreen(2000))
                                                 .child(DTScreen(2001) // Selection
                                                          .child(DTRectangle(1000)) // Insertion
                                                          .mask(DTRectangle(3000))) // Masked Layer
                                                 .child(DTScreen(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(
    result, expected.layerHierarchy.root, @"Rectangle should insert INSIDE selected Mask Artboard.");
}

- (void)testInsertGroupLayerOntoMaskArtboardLayer
{
  // Original: List of Artboards with one as mask
  DEPatchContainer *const original = _rootFrom(DTComposition(1)
                                                 .child(DTScreen(2000))
                                                 .child(DTScreen(2001).mask(DTRectangle(3000))) // Masked Layer
                                                 .child(DTScreen(2002)));

  // Inserting: Single Group 1000 onto Mask Artboard 2001
  auto insertion = _layerInsertionFrom(DTGroup(1000));
  NSArray<NSNumber *> *const selection = @[ @2001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTScreen(2000))
                                                 .child(DTScreen(2001) // Selection
                                                          .child(DTGroup(1000)) // Insertion
                                                          .mask(DTRectangle(3000))) // Masked Layer
                                                 .child(DTScreen(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Group should insert INSIDE selected Mask Artboard.");
}

- (void)testInsertArtboardLayerOntoMaskArtboardLayer
{
  // Original: List of Artboards with one as mask
  DEPatchContainer *const original = _rootFrom(DTComposition(1)
                                                 .child(DTScreen(2000))
                                                 .child(DTScreen(2001).mask(DTRectangle(3000))) // Masked Layer
                                                 .child(DTScreen(2002)));

  // Inserting: Single Artboard 1000 onto Mask Artboard 2001
  auto insertion = _layerInsertionFrom(DTScreen(1000));
  NSArray<NSNumber *> *const selection = @[ @2001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTScreen(2000))
                                                 .child(DTScreen(1000)) // Insertion
                                                 .child(DTScreen(2001) // Selection
                                                          .mask(DTRectangle(3000))) // Masked Layer
                                                 .child(DTScreen(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Artboard should insert ABOVE selected Mask Artboard.");
}

- (void)testInsertRectangleLayerOntoMaskedRectangleLayer
{
  // Original: List of masked rectangles
  DEPatchContainer *const original = _rootFrom(
    DTComposition(1).child(DTRectangle(2000).mask(DTRectangle(3000)).mask(DTRectangle(3001)).mask(DTRectangle(3002))));

  // Inserting: Single Rectangle 1000 onto Masked Rectangle 3001
  auto insertion = _layerInsertionFrom(DTRectangle(1000));
  NSArray<NSNumber *> *const selection = @[ @3001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1).child(DTRectangle(2000)
                                                                        .mask(DTRectangle(3000))
                                                                        .mask(DTRectangle(1000)) // Insertion
                                                                        .mask(DTRectangle(3001)) // Selection
                                                                        .mask(DTRectangle(3002))));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(
    result, expected.layerHierarchy.root, @"Rectangle should insert ABOVED selected Masked Rectangle.");
}

- (void)testInsertGroupLayerOntoMaskedRectangleLayer
{
  // Original: List of masked rectangles
  DEPatchContainer *const original = _rootFrom(
    DTComposition(1).child(DTRectangle(2000).mask(DTRectangle(3000)).mask(DTRectangle(3001)).mask(DTRectangle(3002))));

  // Inserting: Single Group 1000 onto Masked Rectangle 3001
  auto insertion = _layerInsertionFrom(DTGroup(1000));
  NSArray<NSNumber *> *const selection = @[ @3001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1).child(DTRectangle(2000)
                                                                        .mask(DTRectangle(3000))
                                                                        .mask(DTGroup(1000)) // Insertion
                                                                        .mask(DTRectangle(3001)) // Selection
                                                                        .mask(DTRectangle(3002))));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Group should insert INSIDE selected Masked Rectangle.");
}

- (void)testInsertArtboardLayerOntoMaskedRectangleLayer
{
  // Original: List of masked rectangles
  DEPatchContainer *const original = _rootFrom(
    DTComposition(1).child(DTRectangle(2000).mask(DTRectangle(3000)).mask(DTRectangle(3001)).mask(DTRectangle(3002))));

  // Inserting: Single Artboard 1000 onto Masked Rectangle 3001
  auto insertion = _layerInsertionFrom(DTScreen(1000));
  NSArray<NSNumber *> *const selection = @[ @3001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1).child(DTRectangle(2000)
                                                                        .mask(DTRectangle(3000))
                                                                        .mask(DTScreen(1000)) // Insertion
                                                                        .mask(DTRectangle(3001)) // Selection
                                                                        .mask(DTRectangle(3002))));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(
    result, expected.layerHierarchy.root, @"Artboard should insert ABOVE selected Masked Rectangle.");
}

- (void)testInsertRectangleLayerOntoMaskedGroupLayer
{
  // Original: List of masked groups
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTRectangle(2000).mask(DTGroup(3000)).mask(DTGroup(3001)).mask(DTGroup(3002))));

  // Inserting: Single Rectangle 1000 onto Masked Group 3001
  auto insertion = _layerInsertionFrom(DTRectangle(1000));
  NSArray<NSNumber *> *const selection = @[ @3001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1).child(DTRectangle(2000)
                                                                        .mask(DTGroup(3000))
                                                                        .mask(DTGroup(3001) // Selection
                                                                                .child(DTRectangle(1000)) // Insertion
                                                                              )
                                                                        .mask(DTGroup(3002))));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Rectangle should insert ABOVED selected Masked Group.");
}

- (void)testInsertGroupLayerOntoMaskedGroupLayer
{
  // Original: List of masked groups
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTRectangle(2000).mask(DTGroup(3000)).mask(DTGroup(3001)).mask(DTGroup(3002))));

  // Inserting: Single Group 1000 onto Masked Group 3001
  auto insertion = _layerInsertionFrom(DTGroup(1000));
  NSArray<NSNumber *> *const selection = @[ @3001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1).child(DTRectangle(2000)
                                                                        .mask(DTGroup(3000))
                                                                        .mask(DTGroup(3001) // Selection
                                                                                .child(DTGroup(1000)) // Insertion
                                                                              )
                                                                        .mask(DTGroup(3002))));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Group should insert INSIDE selected Masked Group.");
}

- (void)testInsertArtboardLayerOntoMaskedGroupLayer
{
  // Original: List of masked groups
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTRectangle(2000).mask(DTGroup(3000)).mask(DTGroup(3001)).mask(DTGroup(3002))));

  // Inserting: Single Artboard 1000 onto Masked Group 3001
  auto insertion = _layerInsertionFrom(DTScreen(1000));
  NSArray<NSNumber *> *const selection = @[ @3001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1).child(DTRectangle(2000)
                                                                        .mask(DTGroup(3000))
                                                                        .mask(DTScreen(1000)) // Insertion
                                                                        .mask(DTGroup(3001)) // Selection
                                                                        .mask(DTGroup(3002))));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Artboard should insert ABOVE selected Masked Group.");
}

- (void)testInsertRectangleLayerOntoMaskedArtboardLayer
{
  // Original: List of masked artboards
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTRectangle(2000).mask(DTScreen(3000)).mask(DTScreen(3001)).mask(DTScreen(3002))));

  // Inserting: Single Rectangle 1000 onto Masked Artboard 3001
  auto insertion = _layerInsertionFrom(DTRectangle(1000));
  NSArray<NSNumber *> *const selection = @[ @3001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1).child(DTRectangle(2000)
                                                                        .mask(DTScreen(3000))
                                                                        .mask(DTScreen(3001) // Selection
                                                                                .child(DTRectangle(1000))) // Insertion
                                                                        .mask(DTScreen(3002))));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(
    result, expected.layerHierarchy.root, @"Rectangle should insert INSIDE selected Masked Artboard.");
}

- (void)testInsertGroupLayerOntoMaskedArtboardLayer
{
  // Original: List of masked artboards
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTRectangle(2000).mask(DTScreen(3000)).mask(DTScreen(3001)).mask(DTScreen(3002))));

  // Inserting: Single Group 1000 onto Masked Artboard 3001
  auto insertion = _layerInsertionFrom(DTGroup(1000));
  NSArray<NSNumber *> *const selection = @[ @3001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1).child(DTRectangle(2000)
                                                                        .mask(DTScreen(3000))
                                                                        .mask(DTScreen(3001) // Selection
                                                                                .child(DTGroup(1000))) // Insertion
                                                                        .mask(DTScreen(3002))));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Group should insert INSIDE selected Masked Artboard.");
}

- (void)testInsertArtboardLayerOntoMaskedArtboardLayer
{
  // Original: List of masked artboards
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTRectangle(2000).mask(DTScreen(3000)).mask(DTScreen(3001)).mask(DTScreen(3002))));

  // Inserting: Single Artboard 1000 onto Masked Artboard 3001
  auto insertion = _layerInsertionFrom(DTScreen(1000));
  NSArray<NSNumber *> *const selection = @[ @3001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1).child(DTRectangle(2000)
                                                                        .mask(DTScreen(3000))
                                                                        .mask(DTScreen(1000))
                                                                        .mask(DTScreen(3001)) // Selection
                                                                        .mask(DTScreen(3002))));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(
    result, expected.layerHierarchy.root, @"Artboard should insert ABOVE selected Masked Artboard.");
}

#pragma mark - Insertion - Multiple Layers onto Single Layer

- (void)testInsertMultipleLayersIntoEmpty
{
  // Original: Empty
  DEPatchContainer *const original = _rootFrom(DTComposition(1));

  // Inserting: Multiple onto Empty
  auto insertion =
    _layerInsertionFrom(DTComposition().child(DTRectangle(1000)).child(DTGroup(1001)).child(DTScreen(1002)));
  NSArray<NSNumber *> *const selection = @[];

  DEPatchContainer *const expected =
    _rootFrom(DTComposition(1).child(DTRectangle(1000)).child(DTGroup(1001)).child(DTScreen(1002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Multiple should insert INSIDE when Empty.");
}

- (void)testInsertMultipleLayersWithoutSelection
{
  // Original: List of rectangles
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTRectangle(2000)).child(DTRectangle(2001)).child(DTRectangle(2002)));

  // Inserting: Multiple
  auto insertion =
    _layerInsertionFrom(DTComposition().child(DTRectangle(1000)).child(DTGroup(1001)).child(DTScreen(1002)));

  NSArray<NSNumber *> *const selection = @[];

  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTRectangle(1000)) // Insertion
                                                 .child(DTGroup(1001)) // Insertion
                                                 .child(DTScreen(1002)) // Insertion
                                                 .child(DTRectangle(2000))
                                                 .child(DTRectangle(2001))
                                                 .child(DTRectangle(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(
    result, expected.layerHierarchy.root, @"Multiple should insert INSIDE root when not selection.");
}

- (void)testInsertMultipleLayersOntoRectangleLayer
{
  // Original: List of rectangles
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTRectangle(2000)).child(DTRectangle(2001)).child(DTRectangle(2002)));

  // Inserting: Multiple onto Rectangle
  auto insertion =
    _layerInsertionFrom(DTComposition().child(DTRectangle(1000)).child(DTGroup(1001)).child(DTScreen(1002)));
  NSArray<NSNumber *> *const selection = @[ @2001 ];

  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTRectangle(2000))
                                                 .child(DTRectangle(1000)) // Insertion
                                                 .child(DTGroup(1001)) // Insertion
                                                 .child(DTScreen(1002)) // Insertion
                                                 .child(DTRectangle(2001)) // Selection
                                                 .child(DTRectangle(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Multiple should insert ABOVE selected Rectangle.");
}

- (void)testInsertMultipleLayersOntoGroupLayer
{
  // Original: List of groups
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTGroup(2000)).child(DTGroup(2001)).child(DTGroup(2002)));

  // Inserting: Multiple onto Group
  auto insertion =
    _layerInsertionFrom(DTComposition().child(DTRectangle(1000)).child(DTGroup(1001)).child(DTScreen(1002)));
  NSArray<NSNumber *> *const selection = @[ @2001 ];

  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTGroup(2000))
                                                 .child(DTGroup(2001) // Selection
                                                          .child(DTRectangle(1000)) // Insertion
                                                          .child(DTGroup(1001)) // Insertion
                                                          .child(DTScreen(1002)) // Insertion
                                                        )
                                                 .child(DTGroup(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Multiple should insert ABOVE selected Group.");
}

- (void)testInsertMultipleLayersOntoArtboardLayer
{
  // Original: List of artboards
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTScreen(2000)).child(DTScreen(2001)).child(DTScreen(2002)));

  // Inserting: Multiple onto Artboard
  auto insertion =
    _layerInsertionFrom(DTComposition().child(DTRectangle(1000)).child(DTGroup(1001)).child(DTScreen(1002)));
  NSArray<NSNumber *> *const selection = @[ @2001 ];

  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTScreen(2000))
                                                 .child(DTScreen(2001) // Selection
                                                          .child(DTRectangle(1000)) // Insertion
                                                          .child(DTGroup(1001)) // Insertion
                                                          .child(DTScreen(1002))) // Insertion
                                                 .child(DTScreen(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Multiple should insert INSIDE selected Artboard.");
}

- (void)testInsertMultipleLayersOntoMaskRectangleLayer
{
  // Original: List of rectangles with mask
  DEPatchContainer *const original = _rootFrom(DTComposition(1)
                                                 .child(DTRectangle(2000))
                                                 .child(DTRectangle(2001).mask(DTRectangle(3000)))
                                                 .child(DTRectangle(2002)));

  // Inserting: Multiple onto Mask Rectangle
  auto insertion =
    _layerInsertionFrom(DTComposition().child(DTRectangle(1000)).child(DTGroup(1001)).child(DTScreen(1002)));
  NSArray<NSNumber *> *const selection = @[ @2001 ];

  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTRectangle(2000))
                                                 .child(DTRectangle(1000)) // Insertion
                                                 .child(DTGroup(1001)) // Insertion
                                                 .child(DTScreen(1002)) // Insertion
                                                 .child(DTRectangle(2001) // Selection
                                                          .mask(DTRectangle(3000)))
                                                 .child(DTRectangle(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Multiple should insert ABOVE selected Mask Rectangle.");
}

- (void)testInsertMultipleLayersOntoMaskGroupLayer
{
  // Original: List of groups with mask
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTGroup(2000)).child(DTGroup(2001).mask(DTRectangle(3000))).child(DTGroup(2002)));

  // Inserting: Multiple onto Mask Group
  auto insertion =
    _layerInsertionFrom(DTComposition().child(DTRectangle(1000)).child(DTGroup(1001)).child(DTScreen(1002)));
  NSArray<NSNumber *> *const selection = @[ @2001 ];

  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTGroup(2000))
                                                 .child(DTGroup(2001) // Selection
                                                          .child(DTRectangle(1000)) // Insertion
                                                          .child(DTGroup(1001)) // Insertion
                                                          .child(DTScreen(1002)) // Insertion
                                                          .mask(DTRectangle(3000)))
                                                 .child(DTGroup(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Multiple should insert ABOVE selected Mask Group.");
}

- (void)testInsertMultipleLayersOntoMaskArtboardLayer
{
  // Original: List of artboards with mask
  DEPatchContainer *const original = _rootFrom(
    DTComposition(1).child(DTScreen(2000)).child(DTScreen(2001).mask(DTRectangle(3000))).child(DTScreen(2002)));

  // Inserting: Multiple onto Mask Artboard
  auto insertion =
    _layerInsertionFrom(DTComposition().child(DTRectangle(1000)).child(DTGroup(1001)).child(DTScreen(1002)));
  NSArray<NSNumber *> *const selection = @[ @2001 ];

  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTScreen(2000))
                                                 .child(DTScreen(2001) // Selection
                                                          .child(DTScreen(1000)) // Insertion
                                                          .child(DTGroup(1001)) // Insertion
                                                          .child(DTScreen(1002)) // Insertion
                                                          .mask(DTRectangle(3000)))
                                                 .child(DTScreen(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Multiple should insert INSIDE selected Mask Artboard.");
}

- (void)testInsertMultipleLayersOntoMaskedRectangleLayer
{
  // Original: List of masked rectangles
  DEPatchContainer *const original = _rootFrom(
    DTComposition(1).child(DTRectangle(2000).mask(DTRectangle(3000)).mask(DTRectangle(3001)).mask(DTRectangle(3002))));

  // Inserting: Multiple onto Masked Rectangle
  auto insertion =
    _layerInsertionFrom(DTComposition().child(DTRectangle(1000)).child(DTGroup(1001)).child(DTScreen(1002)));
  NSArray<NSNumber *> *const selection = @[ @3001 ];

  DEPatchContainer *const expected = _rootFrom(DTComposition(1).child(DTRectangle(2000)
                                                                        .mask(DTRectangle(3000))
                                                                        .mask(DTRectangle(1000)) // Insertion
                                                                        .mask(DTGroup(1001)) // Insertion
                                                                        .mask(DTScreen(1002)) // Insertion
                                                                        .mask(DTRectangle(3001)) // Selection
                                                                        .mask(DTRectangle(3002))));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(
    result, expected.layerHierarchy.root, @"Multiple should insert ABOVE selected Masked Rectangle.");
}

- (void)testInsertMultipleLayersOntoMaskedGroupLayer
{
  // Original: List of masked groups
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTRectangle(2000).mask(DTGroup(3000)).mask(DTGroup(3001)).mask(DTGroup(3002))));
  // Inserting: Multiple onto Masked Group
  auto insertion =
    _layerInsertionFrom(DTComposition().child(DTRectangle(1000)).child(DTGroup(1001)).child(DTScreen(1002)));
  NSArray<NSNumber *> *const selection = @[ @3001 ];

  DEPatchContainer *const expected = _rootFrom(DTComposition(1).child(DTRectangle(2000)
                                                                        .mask(DTGroup(3000))
                                                                        .mask(DTGroup(3001) // Selection
                                                                                .child(DTRectangle(1000)) // Insertion
                                                                                .child(DTGroup(1001)) // Insertion
                                                                                .child(DTScreen(1002)) // Insertion
                                                                              )
                                                                        .mask(DTGroup(3002))));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Multiple should insert ABOVE selected Masked Group.");
}

- (void)testInsertMultipleLayersOntoMaskedArtboardLayer
{
  // Original: List of masked artboards
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTRectangle(2000).mask(DTScreen(3000)).mask(DTScreen(3001)).mask(DTScreen(3002))));

  // Inserting: Multiple onto Masked Artboard
  auto insertion =
    _layerInsertionFrom(DTComposition().child(DTRectangle(1000)).child(DTGroup(1001)).child(DTScreen(1002)));
  NSArray<NSNumber *> *const selection = @[ @3001 ];

  DEPatchContainer *const expected = _rootFrom(DTComposition(1).child(DTRectangle(2000)
                                                                        .mask(DTScreen(3000))
                                                                        .mask(DTScreen(3001) // Selection
                                                                                .child(DTRectangle(1000)) // Insertion
                                                                                .child(DTGroup(1001)) // Insertion
                                                                                .child(DTScreen(1002))) // Insertion
                                                                        .mask(DTScreen(3002))));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceUnknown
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(
    result, expected.layerHierarchy.root, @"Multiple should insert INSIDE selected Masked Artboard.");
}

#pragma mark - Insertion - Single Layer onto Multiple Layers

- (void)testInsertSingleLayerOntoMultipleLayers
{
  // Original: Complex layer hierarchy
  DTComposition orig = DTComposition(1)
                         .child(DTScreen(2000)
                                  .child(DTRectangle(3000))
                                  .child(DTRectangle(3001).mask(DTRectangle(5000)))
                                  .child(DTGroup(3002).child(DTRectangle(4000))))
                         .child(DTGroup(2001)
                                  .child(DTRectangle(6000))
                                  .child(DTRectangle(6001))
                                  .child(DTRectangle(6002))
                                  .child(DTRectangle(6003)));

  DEPatchContainer *const original = _rootFrom(orig);
  auto insertion = _layerInsertionFrom(DTRectangle(1000));

  NSArray<NSNumber *> *selection = nil;
  DEPatchContainer *expected = nil;
  DELayer *result = nil;

  // Inserting: Single Rectangle 1000 onto Multiple Selection
  selection = @[ @2000, @2001 ];
  expected = _rootFrom(DTComposition(1)
                         .child(DTScreen(2000) // Selection (top-most)
                                  .child(DTRectangle(1000)) // Insertion
                                  .child(DTRectangle(3000))
                                  .child(DTRectangle(3001).mask(DTRectangle(5000)))
                                  .child(DTGroup(3002).child(DTRectangle(4000))))
                         .child(DTGroup(2001) // Selection
                                  .child(DTRectangle(6000))
                                  .child(DTRectangle(6001))
                                  .child(DTRectangle(6002))
                                  .child(DTRectangle(6003))));

  result = [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                                   withSelectedPatchIDs:selection
                                                      allPatchInstances:allPatchInstances(original, insertion.first)
                                                         mutationSource:DEMutationSourceUnknown
                                                 insertInsideIfPossible:YES
                                                             mainLookup:self];
  XCTAssertEqualObjects(
    result, expected.layerHierarchy.root, @"Rectangle should insert INSIDE top-most selected Artboard.");

  // Inserting: Single Rectangle 1000 onto Multiple Selection
  selection = @[ @3000, @4000 ];
  expected = _rootFrom(DTComposition(1)
                         .child(DTScreen(2000)
                                  .child(DTRectangle(1000)) // Insertion
                                  .child(DTRectangle(3000)) // Selection (top-most)
                                  .child(DTRectangle(3001).mask(DTRectangle(5000)))
                                  .child(DTGroup(3002).child(DTRectangle(4000))))
                         .child(DTGroup(2001)
                                  .child(DTRectangle(6000))
                                  .child(DTRectangle(6001))
                                  .child(DTRectangle(6002))
                                  .child(DTRectangle(6003))));

  result = [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                                   withSelectedPatchIDs:selection
                                                      allPatchInstances:allPatchInstances(original, insertion.first)
                                                         mutationSource:DEMutationSourceUnknown
                                                 insertInsideIfPossible:YES
                                                             mainLookup:self];
  XCTAssertEqualObjects(
    result, expected.layerHierarchy.root, @"Rectangle should insert ABOVE top-most selected Rectangle.");

  // Inserting: Single Rectangle 1000 onto Multiple Selection
  selection = @[ @6001, @6003 ];
  expected = _rootFrom(DTComposition(1)
                         .child(DTScreen(2000)
                                  .child(DTRectangle(3000))
                                  .child(DTRectangle(3001).mask(DTRectangle(5000)))
                                  .child(DTGroup(3002).child(DTRectangle(4000))))
                         .child(DTGroup(2001)
                                  .child(DTRectangle(6000))
                                  .child(DTRectangle(1000)) // Insertion
                                  .child(DTRectangle(6001)) // Selection (top-most)
                                  .child(DTRectangle(6002))
                                  .child(DTRectangle(6003)))); // Selection

  result = [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                                   withSelectedPatchIDs:selection
                                                      allPatchInstances:allPatchInstances(original, insertion.first)
                                                         mutationSource:DEMutationSourceUnknown
                                                 insertInsideIfPossible:YES
                                                             mainLookup:self];
  XCTAssertEqualObjects(
    result, expected.layerHierarchy.root, @"Rectangle should insert ABOVE top-most selected Rectangle.");

  // Inserting: Single Rectangle 1000 onto Multiple Selection
  selection = @[ @3002, @4000 ];
  expected = _rootFrom(DTComposition(1)
                         .child(DTScreen(2000)
                                  .child(DTRectangle(3000))
                                  .child(DTRectangle(3001).mask(DTRectangle(5000)))
                                  .child(DTGroup(3002) // Selection (top-most)
                                           .child(DTRectangle(1000)) // Insertion
                                           .child(DTRectangle(4000)))) // Selection
                         .child(DTGroup(2001)
                                  .child(DTRectangle(6000))
                                  .child(DTRectangle(6001))
                                  .child(DTRectangle(6002))
                                  .child(DTRectangle(6003))));

  result = [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                                   withSelectedPatchIDs:selection
                                                      allPatchInstances:allPatchInstances(original, insertion.first)
                                                         mutationSource:DEMutationSourceUnknown
                                                 insertInsideIfPossible:YES
                                                             mainLookup:self];
  XCTAssertEqualObjects(
    result, expected.layerHierarchy.root, @"Rectangle should insert ABOVE top-most selected Group.");

  // Inserting: Single Rectangle 1000 onto Multiple Selection
  selection = @[ @5000, @6003 ];
  expected = _rootFrom(DTComposition(1)
                         .child(DTScreen(2000)
                                  .child(DTRectangle(3000))
                                  .child(DTRectangle(3001)
                                           .mask(DTRectangle(1000)) // Insertion
                                           .mask(DTRectangle(5000))) // Selection (top-most)
                                  .child(DTGroup(3002).child(DTRectangle(4000))))
                         .child(DTGroup(2001)
                                  .child(DTRectangle(6000))
                                  .child(DTRectangle(6001))
                                  .child(DTRectangle(6002))
                                  .child(DTRectangle(6003)))); // Selection

  result = [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                                   withSelectedPatchIDs:selection
                                                      allPatchInstances:allPatchInstances(original, insertion.first)
                                                         mutationSource:DEMutationSourceUnknown
                                                 insertInsideIfPossible:YES
                                                             mainLookup:self];
  XCTAssertEqualObjects(
    result, expected.layerHierarchy.root, @"Rectangle should insert ABOVE top-most selected Masked Rectangle.");
}

#pragma mark - Insertion - Multiple Layers onto Multiple Layers

- (void)testInsertMultipleLayersOntoMultipleLayers
{
  // Original: Complex layer hierarchy
  DTComposition orig = DTComposition(1)
                         .child(DTScreen(2000)
                                  .child(DTRectangle(3000))
                                  .child(DTRectangle(3001).mask(DTRectangle(5000)))
                                  .child(DTGroup(3002).child(DTRectangle(4000))))
                         .child(DTGroup(2001)
                                  .child(DTRectangle(6000))
                                  .child(DTRectangle(6001))
                                  .child(DTRectangle(6002))
                                  .child(DTRectangle(6003)));

  DEPatchContainer *const original = _rootFrom(orig);

  auto insertion =
    _layerInsertionFrom(DTComposition().child(DTRectangle(1000)).child(DTGroup(1001)).child(DTScreen(1002)));

  NSArray<NSNumber *> *selection = nil;
  DEPatchContainer *expected = nil;
  DELayer *result = nil;

  // Inserting: Multiple Layers onto Multiple Selection
  selection = @[ @2000, @2001 ];
  expected = _rootFrom(DTComposition(1)
                         .child(DTScreen(2000) // Selection (top-most)
                                  .child(DTRectangle(1000)) // Insertion
                                  .child(DTGroup(1001)) // Insertion
                                  .child(DTScreen(1002)) // Insertion
                                  .child(DTRectangle(3000))
                                  .child(DTRectangle(3001).mask(DTRectangle(5000)))
                                  .child(DTGroup(3002).child(DTRectangle(4000))))
                         .child(DTGroup(2001) // Selection
                                  .child(DTRectangle(6000))
                                  .child(DTRectangle(6001))
                                  .child(DTRectangle(6002))
                                  .child(DTRectangle(6003))));

  result = [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                                   withSelectedPatchIDs:selection
                                                      allPatchInstances:allPatchInstances(original, insertion.first)
                                                         mutationSource:DEMutationSourceUnknown
                                                 insertInsideIfPossible:YES
                                                             mainLookup:self];
  XCTAssertEqualObjects(
    result, expected.layerHierarchy.root, @"Layers should insert INSIDE top-most selected Artboard.");

  // Inserting: Multiple Layers onto Multiple Selection
  selection = @[ @3000, @4000 ];
  expected = _rootFrom(DTComposition(1)
                         .child(DTScreen(2000)
                                  .child(DTRectangle(1000)) // Insertion
                                  .child(DTGroup(1001)) // Insertion
                                  .child(DTScreen(1002)) // Insertion
                                  .child(DTRectangle(3000)) // Selection (top-most)
                                  .child(DTRectangle(3001).mask(DTRectangle(5000)))
                                  .child(DTGroup(3002).child(DTRectangle(4000)))) // Selection
                         .child(DTGroup(2001)
                                  .child(DTRectangle(6000))
                                  .child(DTRectangle(6001))
                                  .child(DTRectangle(6002))
                                  .child(DTRectangle(6003))));

  result = [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                                   withSelectedPatchIDs:selection
                                                      allPatchInstances:allPatchInstances(original, insertion.first)
                                                         mutationSource:DEMutationSourceUnknown
                                                 insertInsideIfPossible:YES
                                                             mainLookup:self];
  XCTAssertEqualObjects(
    result, expected.layerHierarchy.root, @"Layers should insert ABOVE top-most selected Rectangle.");

  // Inserting: Multiple Layers onto Multiple Selection
  selection = @[ @6001, @6003 ];
  expected = _rootFrom(DTComposition(1)
                         .child(DTScreen(2000)
                                  .child(DTRectangle(3000))
                                  .child(DTRectangle(3001).mask(DTRectangle(5000)))
                                  .child(DTGroup(3002).child(DTRectangle(4000))))
                         .child(DTGroup(2001)
                                  .child(DTRectangle(6000))
                                  .child(DTRectangle(1000)) // Insertion
                                  .child(DTGroup(1001)) // Insertion
                                  .child(DTScreen(1002)) // Insertion
                                  .child(DTRectangle(6001)) // Selection (top-most)
                                  .child(DTRectangle(6002))
                                  .child(DTRectangle(6003)))); // Selection

  result = [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                                   withSelectedPatchIDs:selection
                                                      allPatchInstances:allPatchInstances(original, insertion.first)
                                                         mutationSource:DEMutationSourceUnknown
                                                 insertInsideIfPossible:YES
                                                             mainLookup:self];
  XCTAssertEqualObjects(
    result, expected.layerHierarchy.root, @"Layers should insert ABOVE top-most selected Rectangle.");

  // Inserting: Multiple Layers onto Multiple Selection
  selection = @[ @3002, @4000 ];
  expected = _rootFrom(DTComposition(1)
                         .child(DTScreen(2000)
                                  .child(DTRectangle(3000))
                                  .child(DTRectangle(3001).mask(DTRectangle(5000)))
                                  .child(DTGroup(3002) // Selection (top-most)
                                           .child(DTRectangle(1000)) // Insertion
                                           .child(DTGroup(1001)) // Insertion
                                           .child(DTScreen(1002)) // Insertion
                                           .child(DTRectangle(4000)))) // Selection
                         .child(DTGroup(2001)
                                  .child(DTRectangle(6000))
                                  .child(DTRectangle(6001))
                                  .child(DTRectangle(6002))
                                  .child(DTRectangle(6003))));

  result = [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                                   withSelectedPatchIDs:selection
                                                      allPatchInstances:allPatchInstances(original, insertion.first)
                                                         mutationSource:DEMutationSourceUnknown
                                                 insertInsideIfPossible:YES
                                                             mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Layers should insert ABOVE top-most selected Group.");

  // Inserting: Multiple Layers onto Multiple Selection
  selection = @[ @5000, @6003 ];
  expected = _rootFrom(DTComposition(1)
                         .child(DTScreen(2000)
                                  .child(DTRectangle(3000))
                                  .child(DTRectangle(3001)
                                           .mask(DTRectangle(1000)) // Insertion
                                           .mask(DTGroup(1001)) // Insertion
                                           .mask(DTScreen(1002)) // Insertion
                                           .mask(DTRectangle(5000))) // Selection (top-most)
                                  .child(DTGroup(3002).child(DTRectangle(4000))))
                         .child(DTGroup(2001)
                                  .child(DTRectangle(6000))
                                  .child(DTRectangle(6001))
                                  .child(DTRectangle(6002))
                                  .child(DTRectangle(6003)))); // Selection

  result = [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                                   withSelectedPatchIDs:selection
                                                      allPatchInstances:allPatchInstances(original, insertion.first)
                                                         mutationSource:DEMutationSourceUnknown
                                                 insertInsideIfPossible:YES
                                                             mainLookup:self];
  XCTAssertEqualObjects(
    result, expected.layerHierarchy.root, @"Layers should insert ABOVE top-most selected Masked Rectangle.");
}

#pragma mark - Insertion - Drawing

- (void)testDrawRectangleLayerOntoRectangleLayer
{
  // Original: List of rectangles
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTRectangle(2000)).child(DTRectangle(2001)).child(DTRectangle(2002)));

  // Drawing: Single Rectangle 1000 onto Rectangle 2001
  auto insertion = _layerInsertionFrom(DTRectangle(1000));

  NSArray<NSNumber *> *const selection = @[ @2001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTRectangle(2000))
                                                 .child(DTRectangle(1000)) // Insertion
                                                 .child(DTRectangle(2001)) // Selection
                                                 .child(DTRectangle(2002)));
  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceCanvasDrawing
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Rectangle should draw ABOVE selected Rectangle.");
}

- (void)testDrawGroupLayerOntoRectangleLayer
{
  // Original: List of rectangles
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTRectangle(2000)).child(DTRectangle(2001)).child(DTRectangle(2002)));

  // Drawing: Single Group 1000 onto Rectangle 2001
  auto insertion = _layerInsertionFrom(DTGroup(1000));
  NSArray<NSNumber *> *const selection = @[ @2001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTRectangle(2000))
                                                 .child(DTGroup(1000)) // Insertion
                                                 .child(DTRectangle(2001)) // Selection
                                                 .child(DTRectangle(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceCanvasDrawing
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Group should draw ABOVE selected Rectangle.");
}

- (void)testDrawRectangleLayerOntoGroupLayer
{
  // Original: List of groups
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTGroup(2000)).child(DTGroup(2001)).child(DTGroup(2002)));

  // Drawing: Single Rectangle 1000 onto Group 2001
  auto insertion = _layerInsertionFrom(DTRectangle(1000));
  NSArray<NSNumber *> *const selection = @[ @2001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTGroup(2000))
                                                 .child(DTGroup(2001) // Selection
                                                          .child(DTRectangle(1000))) // Insertion
                                                 .child(DTGroup(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceCanvasDrawing
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Rectangle should draw INSIDE selected Group.");
}

- (void)testDrawGroupLayerOntoGroupLayer
{
  // Original: List of groups
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTGroup(2000)).child(DTGroup(2001)).child(DTGroup(2002)));

  // Drawing: Single Group 1000 onto Group 2001
  auto insertion = _layerInsertionFrom(DTGroup(1000));
  NSArray<NSNumber *> *const selection = @[ @2001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTGroup(2000))
                                                 .child(DTGroup(2001) // Selection
                                                          .child(DTGroup(1000))) // Insertion
                                                 .child(DTGroup(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceCanvasDrawing
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Group should draw INSIDE selected Group.");
}

- (void)testDrawRectangleLayerOntoArtboardLayer
{
  // Original: List of artboards
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTScreen(2000)).child(DTScreen(2001)).child(DTScreen(2002)));

  // Drawing: Single Rectangle 1000 onto Artboard 2001
  auto insertion = _layerInsertionFrom(DTRectangle(1000));
  NSArray<NSNumber *> *const selection = @[ @2001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTScreen(2000))
                                                 .child(DTScreen(2001) // Selection
                                                          .child(DTRectangle(1000))) // Insertion
                                                 .child(DTScreen(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceCanvasDrawing
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Rectangle should draw INSIDE selected Artboard.");
}

- (void)testDrawGroupLayerOntoArtboardLayer
{
  // Original: List of artboards
  DEPatchContainer *const original =
    _rootFrom(DTComposition(1).child(DTScreen(2000)).child(DTScreen(2001)).child(DTScreen(2002)));

  // Drawing: Single Group 1000 onto Artboard 2001
  auto insertion = _layerInsertionFrom(DTGroup(1000));
  NSArray<NSNumber *> *const selection = @[ @2001 ];
  DEPatchContainer *const expected = _rootFrom(DTComposition(1)
                                                 .child(DTScreen(2000))
                                                 .child(DTScreen(2001) // Selection
                                                          .child(DTGroup(1000))) // Insertion
                                                 .child(DTScreen(2002)));

  DELayer *const result =
    [original.layerHierarchy.root modelByInsertingLayerHierarchy:insertion.second
                                            withSelectedPatchIDs:selection
                                               allPatchInstances:allPatchInstances(original, insertion.first)
                                                  mutationSource:DEMutationSourceCanvasDrawing
                                          insertInsideIfPossible:YES
                                                      mainLookup:self];
  XCTAssertEqualObjects(result, expected.layerHierarchy.root, @"Group should draw INSIDE selected Artboard.");
}

#pragma mark - determineInsertRelative

- (void)test_determineInsertRelative_DEMutationSourceUnknown
{
  // No referenceLayerID, will go INSIDE root.
  XCTAssertEqual(DELayerHierarchyInsertRelativeInside,
                 deLayerHierarchyDetermineInsertRelative(DEIdentifierInvalid, // referenceLayerID
                                                         DEMutationSourceUnknown, // mutationSource
                                                         NO, // insertionIsArtboard,
                                                         NO, // referenceLayerIsRoot,
                                                         NO, // referenceLayerCanContainChildLayers
                                                         YES // insertInsideIfPossible
                                                         ));

  // Reference layer, but no other flags set, will go ABOVE reference layer.
  XCTAssertEqual(DELayerHierarchyInsertRelativeAbove,
                 deLayerHierarchyDetermineInsertRelative(1000, // referenceLayerID
                                                         DEMutationSourceUnknown, // mutationSource
                                                         NO, // insertionIsArtboard,
                                                         NO, // referenceLayerIsRoot,
                                                         NO, // referenceLayerCanContainChildLayers
                                                         YES // insertInsideIfPossible
                                                         ));

  // Insertion is an artboard, so should go ABOVE reference layer.
  XCTAssertEqual(DELayerHierarchyInsertRelativeAbove,
                 deLayerHierarchyDetermineInsertRelative(1000, // referenceLayerID
                                                         DEMutationSourceUnknown, // mutationSource
                                                         YES, // insertionIsArtboard,
                                                         NO, // referenceLayerIsRoot,
                                                         NO, // referenceLayerCanContainChildLayers
                                                         YES // insertInsideIfPossible
                                                         ));

  // Reference layer is root, will go INSIDE that root.
  XCTAssertEqual(DELayerHierarchyInsertRelativeInside,
                 deLayerHierarchyDetermineInsertRelative(1000, // referenceLayerID
                                                         DEMutationSourceUnknown, // mutationSource
                                                         NO, // insertionIsArtboard,
                                                         YES, // referenceLayerIsRoot,
                                                         NO, // referenceLayerCanContainChildLayers
                                                         YES // insertInsideIfPossible
                                                         ));

  // Reference layer can contain children, should go INSIDE with unknown source.
  XCTAssertEqual(DELayerHierarchyInsertRelativeInside,
                 deLayerHierarchyDetermineInsertRelative(1000, // referenceLayerID
                                                         DEMutationSourceUnknown, // mutationSource
                                                         NO, // insertionIsArtboard,
                                                         NO, // referenceLayerIsRoot,
                                                         YES, // referenceLayerCanContainChildLayers
                                                         YES // insertInsideIfPossible
                                                         ));
}

- (void)test_determineInsertRelative_DEMutationSourceCanvasDrawing
{
  // No referenceLayerID, will go INSIDE root.
  XCTAssertEqual(DELayerHierarchyInsertRelativeInside,
                 deLayerHierarchyDetermineInsertRelative(DEIdentifierInvalid, // referenceLayerID
                                                         DEMutationSourceCanvasDrawing, // mutationSource
                                                         NO, // insertionIsArtboard,
                                                         NO, // referenceLayerIsRoot,
                                                         NO, // referenceLayerCanContainChildLayers
                                                         YES // insertInsideIfPossible
                                                         ));

  // Reference layer, but no other flags set, will go ABOVE reference layer.
  XCTAssertEqual(DELayerHierarchyInsertRelativeAbove,
                 deLayerHierarchyDetermineInsertRelative(1000, // referenceLayerID
                                                         DEMutationSourceCanvasDrawing, // mutationSource
                                                         NO, // insertionIsArtboard,
                                                         NO, // referenceLayerIsRoot,
                                                         NO, // referenceLayerCanContainChildLayers
                                                         YES // insertInsideIfPossible
                                                         ));

  // Insertion is an artboard, so should go ABOVE reference layer.
  XCTAssertEqual(DELayerHierarchyInsertRelativeAbove,
                 deLayerHierarchyDetermineInsertRelative(1000, // referenceLayerID
                                                         DEMutationSourceCanvasDrawing, // mutationSource
                                                         YES, // insertionIsArtboard,
                                                         NO, // referenceLayerIsRoot,
                                                         NO, // referenceLayerCanContainChildLayers
                                                         YES // insertInsideIfPossible
                                                         ));

  // Reference layer is root, will go INSIDE that root.
  XCTAssertEqual(DELayerHierarchyInsertRelativeInside,
                 deLayerHierarchyDetermineInsertRelative(1000, // referenceLayerID
                                                         DEMutationSourceCanvasDrawing, // mutationSource
                                                         NO, // insertionIsArtboard,
                                                         YES, // referenceLayerIsRoot,
                                                         NO, // referenceLayerCanContainChildLayers
                                                         YES // insertInsideIfPossible
                                                         ));

  // Reference layer can contain children, should go INSIDE with canvas drawing source.
  XCTAssertEqual(DELayerHierarchyInsertRelativeInside,
                 deLayerHierarchyDetermineInsertRelative(1000, // referenceLayerID
                                                         DEMutationSourceCanvasDrawing, // mutationSource
                                                         NO, // insertionIsArtboard,
                                                         NO, // referenceLayerIsRoot,
                                                         YES, // referenceLayerCanContainChildLayers
                                                         YES // insertInsideIfPossible
                                                         ));
}

- (void)test_determineInsertRelative_DEMutationSourceDragAndDrop
{
  // No referenceLayerID, will go INSIDE root.
  XCTAssertEqual(DELayerHierarchyInsertRelativeInside,
                 deLayerHierarchyDetermineInsertRelative(DEIdentifierInvalid, // referenceLayerID
                                                         DEMutationSourceDragAndDrop, // mutationSource
                                                         NO, // insertionIsArtboard,
                                                         NO, // referenceLayerIsRoot,
                                                         NO, // referenceLayerCanContainChildLayers
                                                         YES // insertInsideIfPossible
                                                         ));

  // Reference layer, but no other flags set, will go ABOVE reference layer.
  XCTAssertEqual(DELayerHierarchyInsertRelativeAbove,
                 deLayerHierarchyDetermineInsertRelative(1000, // referenceLayerID
                                                         DEMutationSourceDragAndDrop, // mutationSource
                                                         NO, // insertionIsArtboard,
                                                         NO, // referenceLayerIsRoot,
                                                         NO, // referenceLayerCanContainChildLayers
                                                         YES // insertInsideIfPossible
                                                         ));

  // Insertion is an artboard, so should go ABOVE reference layer.
  XCTAssertEqual(DELayerHierarchyInsertRelativeAbove,
                 deLayerHierarchyDetermineInsertRelative(1000, // referenceLayerID
                                                         DEMutationSourceDragAndDrop, // mutationSource
                                                         YES, // insertionIsArtboard,
                                                         NO, // referenceLayerIsRoot,
                                                         NO, // referenceLayerCanContainChildLayers
                                                         YES // insertInsideIfPossible
                                                         ));

  // Reference layer is root, will go INSIDE that root.
  XCTAssertEqual(DELayerHierarchyInsertRelativeInside,
                 deLayerHierarchyDetermineInsertRelative(1000, // referenceLayerID
                                                         DEMutationSourceDragAndDrop, // mutationSource
                                                         NO, // insertionIsArtboard,
                                                         YES, // referenceLayerIsRoot,
                                                         NO, // referenceLayerCanContainChildLayers
                                                         YES // insertInsideIfPossible
                                                         ));

  // Reference layer can contain children, should go INSIDE with drag and drop source.
  XCTAssertEqual(DELayerHierarchyInsertRelativeInside,
                 deLayerHierarchyDetermineInsertRelative(1000, // referenceLayerID
                                                         DEMutationSourceDragAndDrop, // mutationSource
                                                         NO, // insertionIsArtboard,
                                                         NO, // referenceLayerIsRoot,
                                                         YES, // referenceLayerCanContainChildLayers
                                                         YES // insertInsideIfPossible
                                                         ));
}

- (void)test_determineInsertRelative_DEMutationSourcePastingPatchesAndLayers
{
  // No referenceLayerID, will go INSIDE root.
  XCTAssertEqual(DELayerHierarchyInsertRelativeInside,
                 deLayerHierarchyDetermineInsertRelative(DEIdentifierInvalid, // referenceLayerID
                                                         DEMutationSourcePastingPatchesAndLayers, // mutationSource
                                                         NO, // insertionIsArtboard,
                                                         NO, // referenceLayerIsRoot,
                                                         NO, // referenceLayerCanContainChildLayers
                                                         YES // insertInsideIfPossible
                                                         ));

  // Reference layer, but no other flags set, will go ABOVE reference layer.
  XCTAssertEqual(DELayerHierarchyInsertRelativeAbove,
                 deLayerHierarchyDetermineInsertRelative(1000, // referenceLayerID
                                                         DEMutationSourcePastingPatchesAndLayers, // mutationSource
                                                         NO, // insertionIsArtboard,
                                                         NO, // referenceLayerIsRoot,
                                                         NO, // referenceLayerCanContainChildLayers
                                                         YES // insertInsideIfPossible
                                                         ));

  // Insertion is an artboard, so should go ABOVE reference layer.
  XCTAssertEqual(DELayerHierarchyInsertRelativeAbove,
                 deLayerHierarchyDetermineInsertRelative(1000, // referenceLayerID
                                                         DEMutationSourcePastingPatchesAndLayers, // mutationSource
                                                         YES, // insertionIsArtboard,
                                                         NO, // referenceLayerIsRoot,
                                                         NO, // referenceLayerCanContainChildLayers
                                                         YES // insertInsideIfPossible
                                                         ));

  // Reference layer is root, will go INSIDE that root.
  XCTAssertEqual(DELayerHierarchyInsertRelativeInside,
                 deLayerHierarchyDetermineInsertRelative(1000, // referenceLayerID
                                                         DEMutationSourcePastingPatchesAndLayers, // mutationSource
                                                         NO, // insertionIsArtboard,
                                                         YES, // referenceLayerIsRoot,
                                                         NO, // referenceLayerCanContainChildLayers
                                                         YES // insertInsideIfPossible
                                                         ));

  // Reference layer can contain children, should go INSIDE with pasting source.
  XCTAssertEqual(DELayerHierarchyInsertRelativeInside,
                 deLayerHierarchyDetermineInsertRelative(1000, // referenceLayerID
                                                         DEMutationSourcePastingPatchesAndLayers, // mutationSource
                                                         NO, // insertionIsArtboard,
                                                         NO, // referenceLayerIsRoot,
                                                         YES, // referenceLayerCanContainChildLayers
                                                         YES // insertInsideIfPossible
                                                         ));
}

#pragma mark - Move

- (void)testMoveLayerHierarchy
{
  DEPatchContainer *before = DTComposition(100)
                               .child(DTGroup(1001))
                               .child(DTGroup(1002))
                               .child(DTGroup(1003))
                               .child(DTGroup(1004))
                               .buildCompositionAndValues(self.patchLibrary)
                               .composition.root;

  DEPatchContainer *expected = DTComposition(100)
                                 .child(DTGroup(1003))
                                 .child(DTGroup(1001))
                                 .child(DTGroup(1002))
                                 .child(DTGroup(1004))
                                 .buildCompositionAndValues(self.patchLibrary)
                                 .composition.root;

  DELayer *result = [before.layerHierarchy.root modelByMovingSublayer:1003 toIndex:3];

  XCTAssertEqualObjects(result, expected.layerHierarchy.root);
}

@end
