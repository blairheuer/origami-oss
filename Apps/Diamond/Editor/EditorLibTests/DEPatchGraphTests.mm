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

#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorTestInfra/DEPatchLibrary+TestUtils.h>
#import <EditorTestInfra/DETestEditor.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <DiamondPreferences/DEPreferences.h>

@interface DEPatchGraphTests : XCTestCase
@end

@implementation DEPatchGraphTests

#pragma mark - -[DEPatchGraph findAllInstancesOfMain:]

- (void)test_findingInstancesOfComponents
{
  DTComposition c =
    DTComposition(1)
      .mainComponent(DTBasicLayerComponent("MyComponent", 200).sublayer(DTRectangle()))
      .mainComponent(
        DTBasicLayerComponent("MyOtherComponent", 300).sublayer(DTLayerComponentInstance("MyComponent", 211)))
      .child(DTScreen()
               .child(DTLayerComponentInstance("MyComponent", 201))
               .child(DTLayerComponentInstance("MyComponent", 202))
               .child(DTLayerComponentInstance("MyOtherComponent", 301))
               .child(DTRectangle(3))
               .child(DTLayerComponentInstance("MyOtherComponent", 302))
               .child(DTGroup(50))
               .child(DTLayerComponentInstance("MyComponent", 203))
               .child(DTRectangle(4)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEModelController *modelController = testEditor.modelController;
  DEComposition *composition = modelController.composition;

  DERoot *root = composition.root;
  DEComponentInstance *first = [root findPatchWithIdentifier:201];
  DEComponentInstance *second = [root findPatchWithIdentifier:202];
  DEComponentInstance *third = [root findPatchWithIdentifier:203];

  DEPatchGraph *patchGraph = root.patchGraph;
  DEComponentAndValues *main = [[modelController mainLookup] componentAndValuesForInstance:first];
  NSArray<DEPatchInstance *> *result = [patchGraph findAllInstancesOfMain:main];

  NSArray<DEPatchInstance *> *expected = @[ first, second, third ];
  XCTAssertEqualObjects(expected, result);
}

- (void)test_findingInstancesOfBuiltins
{
  DTComposition c =
    DTComposition(1)
      .mainComponent(DTBasicLayerComponent("MyComponent", 200).sublayer(DTRectangle()))
      .mainComponent(
        DTBasicLayerComponent("MyOtherComponent", 300).sublayer(DTLayerComponentInstance("MyComponent", 211)))
      .child(DTScreen()
               .child(DTLayerComponentInstance("MyComponent", 201))
               .child(DTLayerComponentInstance("MyComponent", 202))
               .child(DTLayerComponentInstance("MyOtherComponent", 301))
               .child(DTRectangle(3))
               .child(DTGroup(50))
               .child(DTLayerComponentInstance("MyOtherComponent", 302))
               .child(DTLayerComponentInstance("MyComponent", 203))
               .child(DTRectangle(4)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEModelController *modelController = testEditor.modelController;
  DEComposition *composition = modelController.composition;

  DERoot *root = composition.root;
  DEComponentInstance *first = [root findPatchWithIdentifier:3];
  DEComponentInstance *second = [root findPatchWithIdentifier:4];

  DEPatchGraph *patchGraph = root.patchGraph;
  id<DEPatchMain> main = [testEditor.patchLibrary defaultMainForPrototype:DEPatchPrototypeRectangleLayer].main;
  NSArray<DEPatchInstance *> *result = [patchGraph findAllInstancesOfMain:main];

  NSArray<DEPatchInstance *> *expected = @[ first, second ];
  XCTAssertEqualObjects(expected, result);
}

#pragma mark - -[DEPatchGraph findAllInstancesWithMainReferenceUUID:]

- (void)test_findingInstancesOfComponentsUsingMainReference
{
  DTComposition c =
    DTComposition(1)
      .mainComponent(DTBasicLayerComponent("MyComponent", 200).sublayer(DTRectangle()))
      .mainComponent(
        DTBasicLayerComponent("MyOtherComponent", 300).sublayer(DTLayerComponentInstance("MyComponent", 211)))
      .child(DTScreen()
               .child(DTLayerComponentInstance("MyComponent", 201))
               .child(DTLayerComponentInstance("MyComponent", 202))
               .child(DTLayerComponentInstance("MyOtherComponent", 301))
               .child(DTRectangle(3))
               .child(DTLayerComponentInstance("MyOtherComponent", 302))
               .child(DTGroup(50))
               .child(DTLayerComponentInstance("MyComponent", 203))
               .child(DTRectangle(4)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEModelController *modelController = testEditor.modelController;
  DEComposition *composition = modelController.composition;

  DERoot *root = composition.root;
  DEComponentInstance *first = [root findPatchWithIdentifier:201];
  DEComponentInstance *second = [root findPatchWithIdentifier:202];
  DEComponentInstance *third = [root findPatchWithIdentifier:203];

  DEPatchGraph *patchGraph = root.patchGraph;

  NSArray<DEPatchInstance *> *result = [patchGraph findAllInstancesOfMainComponentReference:first.componentReference];

  NSArray<DEPatchInstance *> *expected = @[ first, second, third ];
  XCTAssertEqualObjects(expected, result);
}

@end
