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

#include <array>

#import <OCMock/OCMock.h>
#import <XCTest/XCTest.h>

#import <EditorTestInfra/DETestEditor.h>
#import <LayerHierarchyLib/DELayerSearchManager.h>
#import <Model/DELayer+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Utils/NSArray+DAdditions.h>

using namespace diamond::engine;

#pragma mark - Constants

static const DEIdentifier kCompositionId = DEIdentifierCreate();
static const DEIdentifier kScreenId = DEIdentifierCreate();
static const DEIdentifier kOneId = DEIdentifierCreate();
static const DEIdentifier kTwoId = DEIdentifierCreate();
static const DEIdentifier kThreeId = DEIdentifierCreate();
static const DEIdentifier kFourId = DEIdentifierCreate();
static const DEIdentifier kFiveId = DEIdentifierCreate();
static const DEIdentifier kSixId = DEIdentifierCreate();
static const DEIdentifier kUnoId = DEIdentifierCreate();
static const DEIdentifier kDosId = DEIdentifierCreate();
static const DEIdentifier kCompUnoId = DEIdentifierCreate();
static const DEIdentifier kCompDosId = DEIdentifierCreate();

#pragma mark - DEFakeLayerSearchObserver

@interface DEFakeLayerSearchObserver : NSObject <DELayerSearchObserver, DELayerSearchManagerDelegate>
@property (nonatomic, readonly, strong) NSArray<NSNumber *> *layerIdentifiers;
@property (nonatomic, readonly, strong) NSArray<DEPatchContainer *> *components;
@property (nonatomic, readonly) NSInteger currentIndex;
@property (nonatomic, readonly) NSInteger totalResults;

// Set the editor to update focus state.
@property (nonatomic, weak) DEEditor *editor;

@end

@implementation DEFakeLayerSearchObserver

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _layerIdentifiers = @[];
  _components = @[];
  _totalResults = 0;
  _currentIndex = 0;
  return self;
}

- (void)processedLayerSectionResults:(NSArray<NSNumber *> *)identifiers
                            forQuery:(NSString *)query
                       withCatergory:(FilterCategory)filter
{
  _layerIdentifiers = identifiers;
}

- (void)processedComponentsResults:(NSArray<DEPatchContainer *> *)results
                          forQuery:(NSString *)query
                     withCatergory:(FilterCategory)filter
{
  _components = results;
}

- (void)setFocusForResult:(NSNumber *)identifier
{
  [self.editor setFocus:[DEEditorFocus layerSearchWithSelectedLayerPatch:identifier.deIdentifierValue]];
}

- (void)cancelSearch
{
}

- (BOOL)canProcessComponentsResults
{
  return YES;
}

- (BOOL)canProcessLayerSectionResults
{
  return YES;
}

- (void)updateSearchViewHintWithCurrentIndex:(NSInteger)currentIndex outOf:(NSInteger)totalResults
{
  _currentIndex = currentIndex;
  _totalResults = totalResults;
}

@end

@interface LayerSearchTests : XCTestCase
@end

@implementation LayerSearchTests

- (void)test_basicLayerSearch
{
  // Load the Data.
  NSError *error = nil;
  auto testEditor = [self _createTestEditorFromBaseCompositionWithError:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Initialize & Configure the Search manager.
  auto searchManager = [DELayerSearchManager new];
  searchManager.dataSource = (id<DELayerSearchManagerDataSource>)testEditor.editor;
  auto layerObserver = [DEFakeLayerSearchObserver new];
  [searchManager addObserver:layerObserver];

  // Search something.
  [searchManager searchQueryChanged:@"dos" withFilterCategory:NoneFilterCategory];

  {
    // Check the results from the fake observer.
    auto expectedLayers = @[ @(kCompDosId), @(kDosId) ];
    XCTAssertEqualObjects(expectedLayers, layerObserver.layerIdentifiers);

    auto expectedComponents = @[ @"component Dos" ];
    XCTAssertEqualObjects(expectedComponents, [layerObserver.components valueForKey:@"name"]);

    // Check the layer hierarchy. Which gives you all the details of what is shown in the UI.
    auto filteredLayerHierarchy = searchManager.searchFlattenedHierarchy.layerHierarchy;
    auto testingLayerHierarchy =
      [self _flatLayerHierachyFromTestLayer:DTScreen(kScreenId)
                                              .child(DTLayerComponentInstance("component Dos", kCompDosId))
                                              .child(DTGroup(kUnoId, "Uno").child(DTGroup(kDosId, "Dos")))]
        .layerHierarchy;
    XCTAssertEqualObjects(testingLayerHierarchy.root, filteredLayerHierarchy.root);
  }
}

- (void)test_searchAndMovingThroughResults
{
  // Load the Data.
  NSError *error = nil;
  auto testEditor = [self _createTestEditorFromBaseCompositionWithError:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Initialize & Configure the Search manager.
  auto searchManager = [DELayerSearchManager new];
  searchManager.dataSource = (id<DELayerSearchManagerDataSource>)testEditor.editor;
  auto layerObserver = [DEFakeLayerSearchObserver new];
  layerObserver.editor = testEditor.editor;
  [searchManager addObserver:layerObserver];
  searchManager.delegate = layerObserver;

  // Search something.
  [searchManager searchQueryChanged:@"dos" withFilterCategory:NoneFilterCategory];

  // We should have three results and currently being on result 1
  // Which should be the component
  XCTAssertEqual(layerObserver.currentIndex, 1);
  XCTAssertEqual(layerObserver.totalResults, 3);
  NSNumber *currentFocus = testEditor.editor.focus.selectedPatches.firstObject;
  DEComponentInstance *instanceComponent =
    [testEditor.editor.modelController.composition.root findPatchWithIdentifier:kCompDosId];
  auto componentIdentifier =
    [testEditor.modelController.composition documentComponentWithPrototype:instanceComponent.prototype].identifier;
  XCTAssertTrue([currentFocus isEqual:@(componentIdentifier)]);

  // Then the second result should be the component instance for component dos
  [searchManager nextButtonClicked];
  XCTAssertEqual(layerObserver.currentIndex, 2);
  XCTAssertEqual(layerObserver.totalResults, 3);
  currentFocus = testEditor.editor.focus.selectedPatches.firstObject;
  XCTAssertTrue([currentFocus isEqual:@(kCompDosId)]);

  // The last result should be the layer Dos
  [searchManager nextButtonClicked];
  XCTAssertEqual(layerObserver.currentIndex, 3);
  XCTAssertEqual(layerObserver.totalResults, 3);
  currentFocus = testEditor.editor.focus.selectedPatches.firstObject;
  XCTAssertTrue([currentFocus isEqual:@(kDosId)]);

  // We should cycle in the next one.
  [searchManager nextButtonClicked];
  XCTAssertEqual(layerObserver.currentIndex, 1);
  XCTAssertEqual(layerObserver.totalResults, 3);
  currentFocus = testEditor.editor.focus.selectedPatches.firstObject;
  XCTAssertTrue([currentFocus isEqual:@(componentIdentifier)]);
}

- (void)test_searchWithFilter
{
  // Load the Data.
  NSError *error = nil;
  auto testEditor = [self _createTestEditorFromBaseCompositionWithError:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Initialize & Configure the Search manager.
  auto searchManager = [DELayerSearchManager new];
  searchManager.dataSource = (id<DELayerSearchManagerDataSource>)testEditor.editor;
  auto layerObserver = [DEFakeLayerSearchObserver new];
  [searchManager addObserver:layerObserver];

  // Search only components
  [searchManager searchQueryChanged:@"do" withFilterCategory:ComponentFilterCategory];

  {
    // Check the results from the fake observer.
    auto expectedLayers = @[ @(kCompDosId) ];
    XCTAssertEqualObjects(expectedLayers, layerObserver.layerIdentifiers);

    auto expectedComponents = @[ @"component Dos" ];
    XCTAssertEqualObjects(expectedComponents, [layerObserver.components valueForKey:@"name"]);

    // Check the layer hierarchy. Which gives you all the details of what is shown in the UI.
    auto filteredLayerHierarchy = searchManager.searchFlattenedHierarchy.layerHierarchy;
    auto testingLayerHierarchy =
      [self _flatLayerHierachyFromTestLayer:DTScreen(kScreenId).child(
                                              DTLayerComponentInstance("component Dos", kCompDosId))]
        .layerHierarchy;
    XCTAssertEqualObjects(testingLayerHierarchy.root, filteredLayerHierarchy.root);
  }

  // Change filter to only groups
  [searchManager searchQueryChanged:@"do" withFilterCategory:GroupFilterCategory];

  {
    // Check the results from the fake observer.
    auto expectedLayers = @[ @(kDosId) ];
    XCTAssertEqualObjects(expectedLayers, layerObserver.layerIdentifiers);

    auto expectedComponents = @[];
    XCTAssertEqualObjects(expectedComponents, [layerObserver.components valueForKey:@"name"]);

    // Check the layer hierarchy. Which gives you all the details of what is shown in the UI.
    auto filteredLayerHierarchy = searchManager.searchFlattenedHierarchy.layerHierarchy;
    auto testingLayerHierarchy =
      [self
        _flatLayerHierachyFromTestLayer:DTScreen(kScreenId).child(DTGroup(kUnoId, "Uno").child(DTGroup(kDosId, "Dos")))]
        .layerHierarchy;
    XCTAssertEqualObjects(testingLayerHierarchy.root, filteredLayerHierarchy.root);
  }
}

- (void)test_searchWhenChangingContainer
{
  // Load the Data.
  NSError *error = nil;
  auto testEditor = [self _createTestEditorFromBaseCompositionWithError:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Initialize & Configure the Search manager.
  auto searchManager = [DELayerSearchManager new];
  searchManager.dataSource = (id<DELayerSearchManagerDataSource>)testEditor.editor;
  auto layerObserver = [DEFakeLayerSearchObserver new];
  [searchManager addObserver:layerObserver];
  searchManager.delegate = layerObserver;

  // Enter an instance
  DEComponentInstance *instanceComponent =
    [testEditor.editor.modelController.composition.root findPatchWithIdentifier:kCompDosId];
  DEPatchContainer *mainComponent =
    [testEditor.modelController.composition documentComponentWithPrototype:instanceComponent.prototype];
  [testEditor.editor editMainComponentAndPushOnStack:mainComponent observingInstance:kCompDosId];

  // Search for something
  [searchManager searchQueryChanged:@"one" withFilterCategory:NoneFilterCategory];

  {
    // Inside the component we should have 0 results matching that search.
    XCTAssertEqual(layerObserver.totalResults, 0);

    auto expectedLayers = @[];
    XCTAssertEqualObjects(expectedLayers, layerObserver.layerIdentifiers);

    auto expectedComponents = @[];
    XCTAssertEqualObjects(expectedComponents, [layerObserver.components valueForKey:@"name"]);
  }

  // Exit the component and notify the search manager.
  [testEditor.editor exitComponent];
  [searchManager searchWithNewContainerWithoutFocus];

  {
    // Outside the component we should have 5 results matching that search.
    XCTAssertEqual(layerObserver.totalResults, 5);

    // Check the results from the fake observer.
    auto expectedLayers = @[ @(kCompUnoId), @(kCompDosId), @(kOneId) ];
    XCTAssertEqualObjects(expectedLayers, layerObserver.layerIdentifiers);

    auto expectedComponents = @[ @"component Uno", @"component Dos" ];
    XCTAssertEqualObjects(expectedComponents, [layerObserver.components valueForKey:@"name"]);

    // Check the layer hierarchy. Which gives you all the details of what is shown in the UI.
    auto filteredLayerHierarchy = searchManager.searchFlattenedHierarchy.layerHierarchy;
    auto testingLayerHierarchy =
      [self _flatLayerHierachyFromTestLayer:DTScreen(kScreenId)
                                              .child(DTLayerComponentInstance("component Uno", kCompUnoId))
                                              .child(DTLayerComponentInstance("component Dos", kCompDosId))
                                              .child(DTRectangle(kOneId, "One"))]
        .layerHierarchy;
    XCTAssertEqualObjects(testingLayerHierarchy.root, filteredLayerHierarchy.root);
  }
}

- (void)test_layerMaskSearch
{
  // Load the Data.
  NSError *error = nil;
  auto testEditor = [self _createTestEditorFromBaseCompositionWithError:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Initialize & Configure the Search manager.
  auto searchManager = [DELayerSearchManager new];
  searchManager.dataSource = (id<DELayerSearchManagerDataSource>)testEditor.editor;
  auto layerObserver = [DEFakeLayerSearchObserver new];
  [searchManager addObserver:layerObserver];
  searchManager.delegate = layerObserver;

  // Search something.
  [searchManager searchQueryChanged:@"x" withFilterCategory:NoneFilterCategory];

  {
    // Check the results from the fake observer.
    auto expectedLayers = @[ @(kSixId) ];
    XCTAssertEqualObjects(expectedLayers, layerObserver.layerIdentifiers);

    auto expectedComponents = @[];
    XCTAssertEqualObjects(expectedComponents, [layerObserver.components valueForKey:@"name"]);

    // Check the layer hierarchy contains the mask and the masked layer
    auto filteredLayerHierarchy = searchManager.searchFlattenedHierarchy.layerHierarchy;
    auto testingLayerHierarchy =
      [self
        _flatLayerHierachyFromTestLayer:DTScreen(kScreenId).child(
                                          DTGroup(kUnoId, "Uno")
                                            .child(
                                              DTGroup(kDosId, "Dos")
                                                .child(DTRectangle(kSixId, "Six").mask(DTRectangle(kFiveId, "Five")))))]
        .layerHierarchy;
    XCTAssertEqualObjects(testingLayerHierarchy.root, filteredLayerHierarchy.root);
  }
}

#pragma mark - Utilities

- (nullable DETestEditor *)_createTestEditorFromBaseCompositionWithError:(NSError **)error
{
  auto screen =
    DTScreen(kScreenId)
      .child(DTLayerComponentInstance("component Uno", kCompUnoId))
      .child(DTLayerComponentInstance("component Dos", kCompDosId))
      .child(DTRectangle(kOneId, "One"))
      .child(DTRectangle(kTwoId, "Two"))
      .child(DTGroup(kUnoId, "Uno")
               .child(DTRectangle(kThreeId, "Three"))
               .child(DTRectangle(kFourId, "Four"))
               .child(DTGroup(kDosId, "Dos").child(DTRectangle(kSixId, "Six").mask(DTRectangle(kFiveId, "Five")))));

  return [self _createTestEditorFromBaseCompositionWithScreen:screen andError:error];
}

- (nullable DETestEditor *)_createTestEditorFromBaseCompositionWithScreen:(DTScreen)layer andError:(NSError **)error
{
  DTComposition c = DTComposition(kCompositionId)
                      .mainComponent(DTBasicLayerComponent("component Uno").sublayer(DTRectangle()))
                      .mainComponent(DTBasicLayerComponent("component Dos").sublayer(DTRectangle()))
                      .mainComponent(DTMainComponent("Plus One"))
                      .child(DTSplitter(Type::FLOAT, "Dos"))
                      .child(layer)
                      .child(DTPatchComponentInstance("Plus One"));
  return [DETestEditor editorFromTestComposition:c test:self error:error];
}

- (nullable DEFlattenedLayerHierarchyModel *)_flatLayerHierachyFromTestLayer:(DTScreen)layer
{
  NSError *error = nil;
  auto checkEditor = [self _createTestEditorFromBaseCompositionWithScreen:layer andError:&error];

  if (error || !checkEditor) {
    return nil;
  }

  return [[DEFlattenedLayerHierarchyModel alloc]
    initWithLayerHierarchyModel:checkEditor.modelController.composition.root.layerHierarchy
                     patchGraph:checkEditor.modelController.composition.root.patchGraph
                   lockedLayers:[NSSet set]
                     mainLookup:checkEditor.modelController.mainLookup];
}

@end
