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

#import <OCMock/OCMock.h>
#import <XCTest/XCTest.h>

#import <EditorLib/DEInsertionModel+UpgradePatches.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorTestInfra/DEPatchLibrary+TestUtils.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTUtils.h>
#import <Model/DComponentReference+CustomSources.h>
#import <Model/DComponentReference+Mutations.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DComponentReferenceMigrator.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEMainLookup.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/NSArray+DAdditions.h>

/// Helper to set setting to not generate component references so that our generated
/// components will need upgrade.
static DETestEditorSettings _settings(const BOOL value = NO)
{
  return {
    .shouldGenerateComponentReferences = value,
  };
}

@interface DComponentReferenceMigratorTests : XCTestCase <DEMainLookup>
@end

@implementation DComponentReferenceMigratorTests {
  NSMutableDictionary<NSString *, DEComponentAndValues *> *_mains;
}

- (void)setUp
{
  _mains = nil; // Reset so this does not affect other tests
}

#pragma mark - DEMainLookup

// Registers the main so that we can be the DEMainLookup for component insertions.
- (void)_registerForMainLookup:(DEComponentAndValues *)componentAndValues
{
  if (_mains == nil) {
    _mains = [NSMutableDictionary new];
  }
  _mains[componentAndValues.prototype] = componentAndValues;
}

- (nullable DEComponentAndValues *)componentAndValuesForInstance:(DEComponentInstance *)componentInstance
{
  return _mains[componentInstance.prototype];
}

- (nullable DEComponent *)componentForInstance:(DEComponentInstance *)componentInstance
{
  return [self componentAndValuesForInstance:componentInstance].component;
}

#pragma mark - Helpers

- (void)_insertComponentInstance:(DELibraryInstance)componentInstance
                     testLibrary:(DEPatchLibrary *const)testLibrary
                      testEditor:(DETestEditor *const)testEditor
{
  DEInsertionModel *const im = [[testEditor.editor rootInsertionModel] insertPatchFromLibrary:componentInstance
                                                                                 patchLibrary:testLibrary
                                                                      connectedToExistingPort:nil
                                                                   connectedToInsertedPortTag:nil
                                                    preventInsertionBetweenExistingConnection:NO
                                                                         baseStaticPortValues:@{}
                                                                       wirelessBroadcastState:nil
                                                                              parentHierarchy:nil
                                                                                        focus:nil
                                                                               mutationSource:DEMutationSourceUnknown
                                                                                   mainLookup:self];
  [testEditor.editor insertInsertionModel:im];
  [testEditor evaluateAndWaitEditorUpdate:self];
}

#pragma mark - Tests

- (void)test_componentWithGeneratedReferences
{
  auto settings = _settings(YES);

  NSString *const componentX_name = @"Component X";
  NSString *const systemID = @"com.diamond.tests";

  const DEIdentifier root_componentA_id = DEIdentifierCreate();
  const DEIdentifier root_componentX_id = DEIdentifierCreate();

  auto componentX = DTBasicLayerComponent(diamond::fromNSString(componentX_name));

  DTSystem s = DTSystem(diamond::fromNSString(systemID)).publicComponent(componentX);

  DTComposition c = DTComposition()
                      .mainComponent(DTMainComponent("Component A"))
                      .child(DTPatchComponentInstance("Component A", root_componentA_id))
                      .child(DTLayerComponentInstance(diamond::fromNSString(componentX_name), root_componentX_id)
                               .fromSystem(diamond::fromNSString(systemID)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                             systems:{s}
                                                            settings:settings
                                                                test:self
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  auto *composition = testEditor.modelController.composition;

  // Document main
  auto *const aComponentMain = [composition componentByTestName:@"Component A"];
  XCTAssertNotNil(aComponentMain);
  XCTAssertTrue(aComponentMain.componentReference.isDocumentComponentMain);

  // Document instance
  auto *const aComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentA_id];
  XCTAssertTrue(aComponentInstance.componentReference.isDocumentComponentInstance);
  XCTAssertTrue(
    [aComponentInstance.componentReference isInstanceForDocumentComponentMain:aComponentMain.componentReference]);

  // External main
  auto *const xExternalComponentMain = [composition externalComponentByTestName:componentX_name systemID:systemID];
  XCTAssertTrue(xExternalComponentMain.component.componentReference.isExternalComponent);

  // External instance
  auto *const xComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentX_id];
  XCTAssertTrue(xComponentInstance.componentReference.isExternalComponent);
  XCTAssertTrue([xComponentInstance.componentReference
    isInstanceForExternalComponentMain:xExternalComponentMain.component.componentReference]);
}

- (void)test_componentWithoutGeneratedReferences
{
  auto settings = _settings(NO);

  NSString *const componentX_name = @"Component X";
  NSString *const systemID = @"com.diamond.tests";

  const DEIdentifier root_componentA_id = DEIdentifierCreate();
  const DEIdentifier root_componentX_id = DEIdentifierCreate();

  auto componentX = DTBasicLayerComponent(diamond::fromNSString(componentX_name));

  DTSystem s = DTSystem(diamond::fromNSString(systemID)).publicComponent(componentX);

  DTComposition c = DTComposition()
                      .mainComponent(DTMainComponent("Component A"))
                      .child(DTPatchComponentInstance("Component A", root_componentA_id))
                      .child(DTLayerComponentInstance(diamond::fromNSString(componentX_name), root_componentX_id)
                               .fromSystem(diamond::fromNSString(systemID)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                             systems:{s}
                                                            settings:settings
                                                                test:self
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  auto *composition = testEditor.modelController.composition;

  // Document main
  auto *const aComponentMain = [composition componentByTestName:@"Component A"];
  XCTAssertNotNil(aComponentMain);
  XCTAssertTrue(aComponentMain.componentReference.isEmpty);

  // Document instance
  auto *const aComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentA_id];
  XCTAssertTrue(aComponentInstance.componentReference.isEmpty);

  // External main
  auto *const xExternalComponentMain = [composition externalComponentByTestName:componentX_name systemID:systemID];
  XCTAssertTrue(xExternalComponentMain.component.componentReference.isEmpty);

  // External instance
  auto *const xComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentX_id];
  XCTAssertTrue(xComponentInstance.componentReference.isEmpty);
}

#pragma mark - Migrations

- (void)test_migrateNoComponents
{
  DTComposition c = DTComposition();

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c settings:_settings() test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  auto *const compositionBefore = testEditor.modelController.composition;
  auto *const compositionAfter = [DComponentReferenceMigrator newWithComposition:compositionBefore].migratedComposition;
  XCTAssertEqual(compositionAfter, compositionBefore, @"Should return original composition if no changes made.");
}

- (void)test_migrateDocumentComponents
{
  const DIdentifier root_componentA_id = DIdentifierCreate();
  const DIdentifier root_componentB_id = DIdentifierCreate();
  const DIdentifier root_componentC_id = DIdentifierCreate();
  const DIdentifier componentB_componentA_id = DIdentifierCreate();
  const DIdentifier componentC_componentA_id = DIdentifierCreate();
  const DIdentifier componentC_componentB_id = DIdentifierCreate();

  DTComposition c =
    DTComposition()
      .mainComponent(DTMainComponent("Component A"))
      .mainComponent(
        DTMainComponent("Component B").child(DTPatchComponentInstance("Component A", componentB_componentA_id)))
      .mainComponent(DTMainComponent("Component C")
                       .child(DTPatchComponentInstance("Component A", componentC_componentA_id))
                       .child(DTPatchComponentInstance("Component B", componentC_componentB_id)))
      .child(DTPatchComponentInstance("Component A", root_componentA_id))
      .child(DTPatchComponentInstance("Component B", root_componentB_id))
      .child(DTPatchComponentInstance("Component C", root_componentC_id));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c settings:_settings() test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Before migration
  auto *composition = testEditor.modelController.composition;
  XCTAssertFalse([DComponentReferenceValidator validateComposition:composition]);
  {
    // Components
    auto *const aComponentMain = [composition componentByTestName:@"Component A"];
    XCTAssertTrue(aComponentMain.componentReference.isEmpty);
    auto *const bComponentMain = [composition componentByTestName:@"Component B"];
    XCTAssertTrue(bComponentMain.componentReference.isEmpty);
    auto *const cComponentMain = [composition componentByTestName:@"Component C"];
    XCTAssertTrue(cComponentMain.componentReference.isEmpty);
    {
      // Instances in Root
      auto *const aComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentA_id];
      XCTAssertTrue(aComponentInstance.componentReference.isEmpty);
      auto *const bComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentB_id];
      XCTAssertTrue(bComponentInstance.componentReference.isEmpty);
      auto *const cComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentC_id];
      XCTAssertTrue(cComponentInstance.componentReference.isEmpty);
    }
    {
      // Instances in Component B
      auto *const aComponentInstance = [bComponentMain.patchGraph findPatchWithIdentifier:componentB_componentA_id];
      XCTAssertTrue(aComponentInstance.componentReference.isEmpty);
    }
    {
      // Instances in Component C
      auto *const aComponentInstance = [cComponentMain.patchGraph findPatchWithIdentifier:componentC_componentA_id];
      XCTAssertTrue(aComponentInstance.componentReference.isEmpty);
      auto *const bComponentInstance = [cComponentMain.patchGraph findPatchWithIdentifier:componentC_componentB_id];
      XCTAssertTrue(bComponentInstance.componentReference.isEmpty);
    }
  }

  // After migration
  auto *const compositionBefore = composition;
  composition = [DComponentReferenceMigrator newWithComposition:compositionBefore].migratedComposition;
  XCTAssertNotEqual(composition, compositionBefore);
  XCTAssertTrue([DComponentReferenceValidator validateComposition:composition]);
  {
    // Components
    auto *const aComponentMain = [composition componentByTestName:@"Component A"];
    XCTAssertTrue(aComponentMain.componentReference.isDocumentComponentMain);
    auto *const bComponentMain = [composition componentByTestName:@"Component B"];
    XCTAssertTrue(bComponentMain.componentReference.isDocumentComponentMain);
    auto *const cComponentMain = [composition componentByTestName:@"Component C"];
    XCTAssertTrue(cComponentMain.componentReference.isDocumentComponentMain);

    XCTAssertNotEqual(aComponentMain.componentReference, bComponentMain.componentReference);
    XCTAssertNotEqual(aComponentMain.componentReference.mainUUID, bComponentMain.componentReference.mainUUID);
    XCTAssertNotEqual(bComponentMain.componentReference, cComponentMain.componentReference);
    XCTAssertNotEqual(bComponentMain.componentReference.mainUUID, cComponentMain.componentReference.mainUUID);

    {
      // Instances in Root
      auto *const aComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentA_id];
      XCTAssertTrue(
        [aComponentInstance.componentReference isInstanceForDocumentComponentMain:aComponentMain.componentReference]);
      auto *const bComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentB_id];
      XCTAssertTrue(
        [bComponentInstance.componentReference isInstanceForDocumentComponentMain:bComponentMain.componentReference]);
      auto *const cComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentC_id];
      XCTAssertTrue(
        [cComponentInstance.componentReference isInstanceForDocumentComponentMain:cComponentMain.componentReference]);
    }
    {
      // Instances in Component B
      auto *const aComponentInstance = [bComponentMain.patchGraph findPatchWithIdentifier:componentB_componentA_id];
      XCTAssertTrue(
        [aComponentInstance.componentReference isInstanceForDocumentComponentMain:aComponentMain.componentReference]);
    }
    {
      // Instances in Component C
      auto *const aComponentInstance = [cComponentMain.patchGraph findPatchWithIdentifier:componentC_componentA_id];
      XCTAssertTrue(
        [aComponentInstance.componentReference isInstanceForDocumentComponentMain:aComponentMain.componentReference]);
      auto *const bComponentInstance = [cComponentMain.patchGraph findPatchWithIdentifier:componentC_componentB_id];
      XCTAssertTrue(
        [bComponentInstance.componentReference isInstanceForDocumentComponentMain:bComponentMain.componentReference]);
    }
  }
}

- (void)test_insertedDocumentComponentGetsComponentReference
{
  // NOTE: Technically not a migration item, but putting here next to all the other component mutations.
  auto settings = _settings(YES); // Generate component references

  NSString *const componentA_name = @"Component A";
  const DIdentifier componentA_id1 = DIdentifierCreate();
  const DIdentifier componentA_id2 = DIdentifierCreate();

  DTComposition c = DTComposition();

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c settings:settings test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Initial setup
  auto *composition = testEditor.modelController.composition;
  XCTAssertTrue([DComponentReferenceValidator validateComposition:composition]);

  DEComponent *aComponentMain = nil;

  // Insert new document component with instance
  {
    aComponentMain = [DEComponent modelWithIdentifier:DIdentifierCreate()
                                              builtin:0
                                            prototype:DEDocumentComponentPrototypeWithName(componentA_name)
                                   componentReference:[DComponentReference emptyBecauseNewDocumentComponent]
                                                 type:DEPatchTypeNormal
                                                 name:componentA_name
                                               inputs:@[]
                                              outputs:@[]
                                           patchGraph:[DEPatchGraph empty]
                                       layerHierarchy:nil
                                           editorData:nil
                                  replaceableBuiltins:nil
                                     isPatchEphemeral:NO];
    auto *const componentAndValues = [[DEComponentAndValues alloc] initWithMain:aComponentMain
                                                                   staticValues:[DIdentifierDictionary new]
                                                                      resources:[DIdentifierDictionary new]];
    auto *const main = [[DEPatchLibraryMain alloc] initWithDocumentComponent:componentAndValues];
    [self _insertComponentInstance:[main newInstanceWithID:componentA_id1]
                       testLibrary:testEditor.patchLibrary
                        testEditor:testEditor];
  }

  // After initial insertion
  composition = testEditor.modelController.composition;
  XCTAssertTrue([DComponentReferenceValidator validateComposition:composition]);
  {
    // Components
    aComponentMain = [composition componentByTestName:componentA_name];
    XCTAssertNotNil(aComponentMain);
    XCTAssertTrue(aComponentMain.componentReference.isDocumentComponentMain);

    {
      // Instances in Root
      auto *const aComponentInstance1 = [composition.root.patchGraph findPatchWithIdentifier:componentA_id1];
      XCTAssertTrue(aComponentInstance1.componentReference.isDocumentComponentInstance);
      XCTAssertTrue(
        [aComponentInstance1.componentReference isInstanceForDocumentComponentMain:aComponentMain.componentReference]);
    }
  }

  // Insert another instance
  {
    auto *const componentAndValues = [[DEComponentAndValues alloc] initWithMain:aComponentMain
                                                                   staticValues:[DIdentifierDictionary new]
                                                                      resources:[DIdentifierDictionary new]];
    auto *const main = [[DEPatchLibraryMain alloc] initWithDocumentComponent:componentAndValues];
    [self _insertComponentInstance:[main newInstanceWithID:componentA_id2]
                       testLibrary:testEditor.patchLibrary
                        testEditor:testEditor];
  }

  // After insertion
  composition = testEditor.modelController.composition;
  XCTAssertTrue([DComponentReferenceValidator validateComposition:composition]);
  {
    // Components
    aComponentMain = [composition componentByTestName:@"Component A"];
    XCTAssertNotNil(aComponentMain);
    XCTAssertTrue(aComponentMain.componentReference.isDocumentComponentMain);

    {
      // Instances in Root
      auto *const aComponentInstance1 = [composition.root.patchGraph findPatchWithIdentifier:componentA_id1];
      XCTAssertNotNil(aComponentInstance1);
      XCTAssertTrue(
        [aComponentInstance1.componentReference isInstanceForDocumentComponentMain:aComponentMain.componentReference]);

      // Inserted instance
      auto *const aComponentInstance2 = [composition.root.patchGraph findPatchWithIdentifier:componentA_id2];
      XCTAssertNotNil(aComponentInstance2);
      XCTAssertTrue(
        [aComponentInstance2.componentReference isInstanceForDocumentComponentMain:aComponentMain.componentReference]);
    }
  }
}

- (void)test_migrateExternalComponents
{
  const DIdentifier root_componentA_id = DIdentifierCreate();
  const DIdentifier root_componentX_id = DIdentifierCreate();
  const DIdentifier root_componentY_id = DIdentifierCreate();
  const DIdentifier componentA_componentX_id = DIdentifierCreate();
  const DIdentifier componentA_componentY_id = DIdentifierCreate();
  const DIdentifier componentX_componentZ2B_id = DIdentifierCreate();
  const DIdentifier componentY_componentZ1_id = DIdentifierCreate();
  const DIdentifier componentY_componentZ2B_id = DIdentifierCreate();
  const DIdentifier componentZ1_componentZ2A_id = DIdentifierCreate();

  NSString *const componentX_name = @"Component X";
  NSString *const componentY_name = @"Component Y";
  NSString *const componentZ1_name = @"Component Z1";
  NSString *const componentZ2A_name = @"Component Z2"; // Same name so same prototype
  NSString *const componentZ2B_name = @"Component Z2"; // Same name so same prototype
  NSString *const systemID = @"com.diamond.tests";

  // Document looks like this:
  // - Component A
  // --- Component X
  // ----- Component Z2B
  // --- Component Y
  // ----- Component Z1
  // ------- Component Z2A
  // ----- Component Z2B

  auto componentZ2A = DTBasicLayerComponent(diamond::fromNSString(componentZ2A_name));
  auto componentZ2B = DTBasicLayerComponent(diamond::fromNSString(componentZ2B_name))
                        .sublayer(DTRectangle()); // Different contents so not equal to ZA2

  auto componentZ1 =
    DTBasicLayerComponent(diamond::fromNSString(componentZ1_name))
      .child(DTLayerComponentInstance(diamond::fromNSString(componentZ2A_name), componentZ1_componentZ2A_id)
               .fromSystem(diamond::fromNSString(systemID)));
  componentZ1.addChildComponent(componentZ2A);

  auto componentX =
    DTBasicLayerComponent(diamond::fromNSString(componentX_name))
      .child(DTLayerComponentInstance(diamond::fromNSString(componentZ2B_name), componentX_componentZ2B_id)
               .fromSystem(diamond::fromNSString(systemID)));
  componentX.addChildComponent(componentZ2B);

  auto componentY =
    DTBasicLayerComponent(diamond::fromNSString(componentY_name))
      .child(DTLayerComponentInstance(diamond::fromNSString(componentZ1_name), componentY_componentZ1_id)
               .fromSystem(diamond::fromNSString(systemID)))
      .child(DTLayerComponentInstance(diamond::fromNSString(componentZ2B_name), componentY_componentZ2B_id)
               .fromSystem(diamond::fromNSString(systemID)));
  componentY.addChildComponent(componentZ1);
  componentY.addChildComponent(componentZ2B);

  DTSystem s = DTSystem(diamond::fromNSString(systemID)).publicComponent(componentX).publicComponent(componentY);

  DTComposition c =
    DTComposition()
      .mainComponent(DTMainComponent("Component A")
                       .child(DTLayerComponentInstance(diamond::fromNSString(componentX_name), componentA_componentX_id)
                                .fromSystem(diamond::fromNSString(systemID)))
                       .child(DTLayerComponentInstance(diamond::fromNSString(componentY_name), componentA_componentY_id)
                                .fromSystem(diamond::fromNSString(systemID))))
      .child(DTLayerComponentInstance("Component A", root_componentA_id))
      .child(DTLayerComponentInstance(diamond::fromNSString(componentX_name), root_componentX_id)
               .fromSystem(diamond::fromNSString(systemID)))
      .child(DTLayerComponentInstance(diamond::fromNSString(componentY_name), root_componentY_id)
               .fromSystem(diamond::fromNSString(systemID)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                             systems:{s}
                                                            settings:_settings()
                                                                test:self
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Before migration
  auto *composition = testEditor.modelController.composition;
  XCTAssertFalse([DComponentReferenceValidator validateComposition:composition]);

  auto *tracker = [DComponentReferenceMigrator newWithComposition:composition];

  {
    // Document components
    XCTAssertEqual(composition.documentComponents.count, 1);
    auto *const aComponentMain = [composition componentByTestName:@"Component A"];
    XCTAssertTrue(aComponentMain.componentReference.isEmpty);

    // External components
    XCTAssertEqual(composition.externalComponents.count, 2);
    {
      // Cached external components
      auto *const xExternalComponentMain = [composition externalComponentByTestName:componentX_name systemID:systemID];
      XCTAssertTrue(xExternalComponentMain.component.componentReference.isEmpty);
      XCTAssertNil([tracker componentReferenceForTrackedExternalComponent:xExternalComponentMain]);

      auto *const yExternalComponentMain = [composition externalComponentByTestName:componentY_name systemID:systemID];
      XCTAssertTrue(yExternalComponentMain.component.componentReference.isEmpty);
      XCTAssertNil([tracker componentReferenceForTrackedExternalComponent:yExternalComponentMain]);

      // Instances in external component
      {
        // Component X
        auto *const z2bComponentInstance =
          [xExternalComponentMain.component.patchGraph findPatchWithIdentifier:componentX_componentZ2B_id];
        XCTAssertTrue(z2bComponentInstance.componentReference.isEmpty);
      }
      {
        // Component Y
        auto *const z1ComponentInstance =
          [yExternalComponentMain.component.patchGraph findPatchWithIdentifier:componentY_componentZ1_id];
        XCTAssertTrue(z1ComponentInstance.componentReference.isEmpty);
        auto *const z2bComponentInstance =
          [yExternalComponentMain.component.patchGraph findPatchWithIdentifier:componentY_componentZ2B_id];
        XCTAssertTrue(z2bComponentInstance.componentReference.isEmpty);
      }

      {
        // Direct dependencies of Component X
        XCTAssertEqual(xExternalComponentMain.directDependencies.count, 1);
        // Direct dependency of Z2B
        auto *const z2bExternalComponentMain =
          yExternalComponentMain.directDependencies[DEExternalComponentPrototypeWithName(componentZ2B_name, systemID)];
        XCTAssertNotNil(z2bExternalComponentMain);
        XCTAssertTrue(z2bExternalComponentMain.component.componentReference.isEmpty);
        XCTAssertNil([tracker componentReferenceForTrackedExternalComponent:z2bExternalComponentMain]);

        XCTAssertEqual(z2bExternalComponentMain.component.layerHierarchy.identifierSet.count,
                       3); // Root + group + rectangle (only in this one)
      }

      {
        // Direct dependencies of Component Y
        XCTAssertEqual(yExternalComponentMain.directDependencies.count, 2);

        {
          // Direct dependency of Z1
          auto *const z1ExternalComponentMain =
            yExternalComponentMain.directDependencies[DEExternalComponentPrototypeWithName(componentZ1_name, systemID)];
          XCTAssertNotNil(z1ExternalComponentMain);
          XCTAssertTrue(z1ExternalComponentMain.component.componentReference.isEmpty);
          XCTAssertNil([tracker componentReferenceForTrackedExternalComponent:z1ExternalComponentMain]);

          // Instances in direct dependency
          auto *const z2aComponentInstance =
            [z1ExternalComponentMain.component.patchGraph findPatchWithIdentifier:componentZ1_componentZ2A_id];
          XCTAssertTrue(z2aComponentInstance.componentReference.isEmpty);

          {
            // Recursive direct dependency of Z2A
            XCTAssertEqual(z1ExternalComponentMain.directDependencies.count, 1);
            auto *const z2aExternalComponentMain =
              z1ExternalComponentMain
                .directDependencies[DEExternalComponentPrototypeWithName(componentZ2A_name, systemID)];
            XCTAssertNotNil(z2aExternalComponentMain);
            XCTAssertTrue(z2aExternalComponentMain.component.componentReference.isEmpty);
            XCTAssertNil([tracker componentReferenceForTrackedExternalComponent:z1ExternalComponentMain]);

            XCTAssertEqual(z2aExternalComponentMain.component.layerHierarchy.identifierSet.count,
                           2); // Root + group (no rectangle in this one)
          }
        }

        {
          // Direct dependency of Z2B
          auto *const z2bExternalComponentMain =
            yExternalComponentMain
              .directDependencies[DEExternalComponentPrototypeWithName(componentZ2B_name, systemID)];
          XCTAssertNotNil(z2bExternalComponentMain);
          XCTAssertTrue(z2bExternalComponentMain.component.componentReference.isEmpty);
          XCTAssertNil([tracker componentReferenceForTrackedExternalComponent:z2bExternalComponentMain]);
        }
      }
    }

    {
      // Instances in Root
      auto *const aComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentA_id];
      XCTAssertTrue(aComponentInstance.componentReference.isEmpty);
      auto *const xComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentX_id];
      XCTAssertTrue(xComponentInstance.componentReference.isEmpty);
      auto *const yComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentY_id];
      XCTAssertTrue(yComponentInstance.componentReference.isEmpty);
    }
    {
      // Instances in Component A
      auto *const xComponentInstance = [aComponentMain.patchGraph findPatchWithIdentifier:componentA_componentX_id];
      XCTAssertTrue(xComponentInstance.componentReference.isEmpty);
      auto *const yComponentInstance = [aComponentMain.patchGraph findPatchWithIdentifier:componentA_componentY_id];
      XCTAssertTrue(yComponentInstance.componentReference.isEmpty);
    }
  }

  // After migration
  auto *const compositionBefore = composition;
  composition = [DComponentReferenceMigrator newWithComposition:compositionBefore].migratedComposition;
  XCTAssertNotEqual(composition, compositionBefore);
  XCTAssertTrue([DComponentReferenceValidator validateComposition:composition]);

  tracker = [DComponentReferenceMigrator newWithComposition:composition];

  {
    // Document components
    XCTAssertEqual(composition.documentComponents.count, 1);
    auto *const aComponentMain = [composition componentByTestName:@"Component A"];
    XCTAssertTrue(aComponentMain.componentReference.isDocumentComponentMain);

    // External components
    XCTAssertEqual(composition.externalComponents.count, 2);
    {
      // We collect these component references to compare them afterwards.
      DComponentReference *componentX_componentReference = nil;
      DComponentReference *componentX_componentZ2B_componentReference = nil;
      DComponentReference *componentY_componentReference = nil;
      DComponentReference *componentY_componentZ1_componentZ2A_componentReference = nil;
      DComponentReference *componentY_componentZ2B_componentReference = nil;

      {
        // Component X
        auto *const xExternalComponentMain = [composition externalComponentByTestName:componentX_name
                                                                             systemID:systemID];
        componentX_componentReference = xExternalComponentMain.component.componentReference;
        XCTAssertTrue(componentX_componentReference.isExternalComponent);
        XCTAssertEqualObjects(componentX_componentReference.sourceUUID,
                              DComponentReferenceMigratedExternalComponentSourceUUID());
        XCTAssertEqualObjects(componentX_componentReference.legacyPrototype,
                              DEExternalComponentPrototypeWithName(componentX_name, systemID));
        XCTAssertEqualObjects([tracker componentReferenceForTrackedExternalComponent:xExternalComponentMain],
                              componentX_componentReference);

        // Instances inside Component X
        auto *const z2bComponentInstance =
          [xExternalComponentMain.component.patchGraph findPatchWithIdentifier:componentX_componentZ2B_id];
        XCTAssertTrue(z2bComponentInstance.componentReference.isExternalComponent);

        // Direct dependencies of Component X
        XCTAssertEqual(xExternalComponentMain.directDependencies.count, 1);

        {
          // Direct dependency Z2B
          auto *const z2bExternalComponentMain =
            xExternalComponentMain
              .directDependencies[DEExternalComponentPrototypeWithName(componentZ2B_name, systemID)];
          XCTAssertNotNil(z2bExternalComponentMain);
          componentX_componentZ2B_componentReference = z2bExternalComponentMain.component.componentReference;
          XCTAssertNotNil(componentX_componentZ2B_componentReference);
          XCTAssertTrue(componentX_componentZ2B_componentReference.isExternalComponent);
          XCTAssertEqualObjects([tracker componentReferenceForTrackedExternalComponent:z2bExternalComponentMain],
                                componentX_componentZ2B_componentReference);
        }
      }

      {
        // Component Y
        auto *const yExternalComponentMain = [composition externalComponentByTestName:componentY_name
                                                                             systemID:systemID];
        componentY_componentReference = yExternalComponentMain.component.componentReference;
        XCTAssertTrue(componentY_componentReference.isExternalComponent);
        XCTAssertEqualObjects(componentY_componentReference.sourceUUID,
                              DComponentReferenceMigratedExternalComponentSourceUUID());
        XCTAssertEqualObjects(componentY_componentReference.legacyPrototype,
                              DEExternalComponentPrototypeWithName(componentY_name, systemID));
        XCTAssertEqualObjects([tracker componentReferenceForTrackedExternalComponent:yExternalComponentMain],
                              componentY_componentReference);

        // Instances inside Component Y
        auto *const z1ComponentInstance =
          [yExternalComponentMain.component.patchGraph findPatchWithIdentifier:componentY_componentZ1_id];
        XCTAssertTrue(z1ComponentInstance.componentReference.isExternalComponent);
        auto *const z2bComponentInstance =
          [yExternalComponentMain.component.patchGraph findPatchWithIdentifier:componentY_componentZ2B_id];
        XCTAssertTrue(z2bComponentInstance.componentReference.isExternalComponent);

        // Direct dependencies of Component Y
        XCTAssertEqual(yExternalComponentMain.directDependencies.count, 2);

        {
          // Direct dependency Z1
          auto *const z1ExternalComponentMain =
            yExternalComponentMain.directDependencies[DEExternalComponentPrototypeWithName(componentZ1_name, systemID)];
          XCTAssertNotNil(z1ExternalComponentMain);
          XCTAssertTrue(z1ExternalComponentMain.component.componentReference.isExternalComponent);
          XCTAssertEqualObjects([tracker componentReferenceForTrackedExternalComponent:z1ExternalComponentMain],
                                z1ExternalComponentMain.component.componentReference);

          // Instances in direct dependency
          auto *const z2aComponentInstance =
            [z1ExternalComponentMain.component.patchGraph findPatchWithIdentifier:componentZ1_componentZ2A_id];
          XCTAssertTrue(z2aComponentInstance.componentReference.isExternalComponent);

          // Recursive direct dependencies of Z1
          XCTAssertEqual(z1ExternalComponentMain.directDependencies.count, 1);

          {
            // Direct dependency Z2A
            auto *const z2aExternalComponentMain =
              z1ExternalComponentMain
                .directDependencies[DEExternalComponentPrototypeWithName(componentZ2A_name, systemID)];
            XCTAssertNotNil(z2aExternalComponentMain);
            componentY_componentZ1_componentZ2A_componentReference =
              z2aExternalComponentMain.component.componentReference;
            XCTAssertNotNil(componentY_componentZ1_componentZ2A_componentReference);
            XCTAssertTrue(componentY_componentZ1_componentZ2A_componentReference.isExternalComponent);
            XCTAssertEqualObjects([tracker componentReferenceForTrackedExternalComponent:z2aExternalComponentMain],
                                  componentY_componentZ1_componentZ2A_componentReference);
          }
        }

        {
          // Direct dependency Z2B
          auto *const z2bExternalComponentMain =
            yExternalComponentMain
              .directDependencies[DEExternalComponentPrototypeWithName(componentZ2B_name, systemID)];
          XCTAssertNotNil(z2bExternalComponentMain);
          componentY_componentZ2B_componentReference = z2bExternalComponentMain.component.componentReference;
          XCTAssertNotNil(componentY_componentZ2B_componentReference);
          XCTAssertTrue(componentY_componentZ2B_componentReference.isExternalComponent);
          XCTAssertEqualObjects([tracker componentReferenceForTrackedExternalComponent:z2bExternalComponentMain],
                                componentY_componentZ2B_componentReference);
        }
      }

      {
        // Compare the cached external components
        XCTAssertNotNil(componentX_componentReference);
        XCTAssertNotNil(componentY_componentReference);
        XCTAssertNotEqualObjects(componentX_componentReference, componentY_componentReference);
        XCTAssertNotEqualObjects(componentX_componentReference.mainUUID, componentY_componentReference.mainUUID);
      }

      {
        // Compare the variants of direct dependencies to confirm equality/inequality.
        XCTAssertNotNil(componentX_componentZ2B_componentReference);
        XCTAssertNotNil(componentY_componentZ1_componentZ2A_componentReference);
        XCTAssertNotNil(componentY_componentZ2B_componentReference);

        // Check Z2B are same
        XCTAssertEqualObjects(
          componentX_componentZ2B_componentReference,
          componentY_componentZ2B_componentReference,
          @"Same component with same versions in different external components should have same component reference.");

        // Check Z2A and Z2B are different only in VersionUUID
        XCTAssertNotEqualObjects(
          componentY_componentZ1_componentZ2A_componentReference,
          componentY_componentZ2B_componentReference,
          @"Same component with different versions in different external components should have different component reference.");
        XCTAssertEqualObjects(componentY_componentZ1_componentZ2A_componentReference.mainUUID,
                              componentY_componentZ2B_componentReference.mainUUID,
                              @"Same component but different versions should have the same mainUUID.");
        XCTAssertEqualObjects(componentY_componentZ1_componentZ2A_componentReference.sourceUUID,
                              componentY_componentZ2B_componentReference.sourceUUID,
                              @"Same component but different versions should have the same sourceUUID.");
        XCTAssertNotEqualObjects(componentY_componentZ1_componentZ2A_componentReference.versionUUID,
                                 componentY_componentZ2B_componentReference.versionUUID,
                                 @"Same component but different versions should have the different versionUUID.");
        XCTAssertEqualObjects(componentY_componentZ1_componentZ2A_componentReference.legacyPrototype,
                              componentY_componentZ2B_componentReference.legacyPrototype,
                              @"Same component but different versions should have the same legacyPrototype.");
      }
    }

    {
      // Instances in Root
      auto *const aComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentA_id];
      XCTAssertTrue(aComponentInstance.componentReference.isDocumentComponentInstance);
      auto *const xComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentX_id];
      XCTAssertTrue(xComponentInstance.componentReference.isExternalComponent);
      auto *const yComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentY_id];
      XCTAssertTrue(yComponentInstance.componentReference.isExternalComponent);
    }
    {
      // Instances in Component A
      auto *const xComponentInstance = [aComponentMain.patchGraph findPatchWithIdentifier:componentA_componentX_id];
      XCTAssertTrue(xComponentInstance.componentReference.isExternalComponent);
      auto *const yComponentInstance = [aComponentMain.patchGraph findPatchWithIdentifier:componentA_componentY_id];
      XCTAssertTrue(yComponentInstance.componentReference.isExternalComponent);
    }
  }
}

- (void)test_insertedExternalComponentGetsComponentReference
{
  // Insert the origami double tap component from the library. Note that this has recursive
  // dependencies, but also some unlinked components (which prevent us from proper validation).
  NSString *const componentPrototype = @"origami.DoubleTap";
  DEPatchLibrary *const testLibrary = [DEPatchLibrary loadTestPatchLibraryWithPatchesAtPaths:@[
    @"origami.origami-system/patches/origami.DoubleTap.diamond",
  ]];
  [self _registerForMainLookup:[testLibrary defaultMainForPrototype:componentPrototype].externalComponent];

  const DIdentifier componentID1 = DIdentifierCreate();
  const DIdentifier componentID2 = DIdentifierCreate();

  DTComposition c = DTComposition();

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c settings:_settings() test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  auto *const compositionBefore = testEditor.modelController.composition;
  XCTAssertTrue([DComponentReferenceValidator validateComposition:compositionBefore]); // Empty, so nothing invalid
  XCTAssertEqual(compositionBefore.externalComponents.count, 0);

  // Insert first instance of component which will bring in component main
  {
    auto componentInstance = [[testLibrary defaultMainForPrototype:componentPrototype] newInstanceWithID:componentID1];
    [self _insertComponentInstance:componentInstance testLibrary:testLibrary testEditor:testEditor];
  }

  {
    auto *const compositionAfter = testEditor.modelController.composition;
    // NOTE: We do not validate after because we currently do not fix up unlinked information
    // so that would fail. We do manually check all the component references below though.
    // XCTAssertTrue([DComponentReferenceValidator validateComposition:compositionAfter]);
    XCTAssertEqual(compositionAfter.externalComponents.count, 1);

    auto *const componentMain = [compositionAfter externalComponentWithPrototype:componentPrototype];
    XCTAssertNotNil(componentMain);
    XCTAssertTrue(componentMain.component.componentReference.isExternalComponent);

    // We need some dependencies or we cannot test that it worked.
    XCTAssertGreaterThan(componentMain.directDependencies.count, 0);
    [componentMain enumerateAllDirectAndTransitiveDependencies:^DEExternalComponentDependencyTraversalNext(
                     DEExternalComponent *_Nonnull dep) {
      XCTAssertTrue(dep.component.componentReference.isExternalComponent);
      return DEExternalComponentDependencyTraversalKeepTraversing;
    }];

    // Confirm instance has correct component reference
    {
      auto componentID = componentID1;
      auto *const instance = [compositionAfter.root.patchGraph findPatchWithIdentifier:componentID];
      XCTAssertNotNil(instance);
      XCTAssertTrue(instance.componentReference.isExternalComponent);
      XCTAssertEqualObjects(instance.componentReference, componentMain.component.componentReference);
    }
  }

  // Insert second instance of component which should not bring in a new component main
  {
    auto componentInstance = [[testLibrary defaultMainForPrototype:componentPrototype] newInstanceWithID:componentID2];
    [self _insertComponentInstance:componentInstance testLibrary:testLibrary testEditor:testEditor];
  }

  {
    auto *const compositionAfter = testEditor.modelController.composition;
    // NOTE: We do not validate after because we currently do not fix up unlinked information
    // so that would fail. We do manually check all the component references below though.
    // XCTAssertTrue([DComponentReferenceValidator validateComposition:compositionAfter]);
    XCTAssertEqual(compositionAfter.externalComponents.count, 1);

    auto *const componentMain = [compositionAfter externalComponentWithPrototype:componentPrototype];
    XCTAssertNotNil(componentMain);
    XCTAssertTrue(componentMain.component.componentReference.isExternalComponent);

    // We need some dependencies or we cannot test that it worked.
    XCTAssertGreaterThan(componentMain.directDependencies.count, 0);
    [componentMain enumerateAllDirectAndTransitiveDependencies:^DEExternalComponentDependencyTraversalNext(
                     DEExternalComponent *_Nonnull dep) {
      XCTAssertTrue(dep.component.componentReference.isExternalComponent);
      return DEExternalComponentDependencyTraversalKeepTraversing;
    }];

    // Confirm instances have correct component references
    {
      const auto componentID = componentID1;
      auto *const instance = [compositionAfter.root.patchGraph findPatchWithIdentifier:componentID];
      XCTAssertNotNil(instance);
      XCTAssertTrue(instance.componentReference.isExternalComponent);
      XCTAssertEqualObjects(instance.componentReference, componentMain.component.componentReference);
    }
    {
      const auto componentID = componentID2;
      auto *const instance = [compositionAfter.root.patchGraph findPatchWithIdentifier:componentID];
      XCTAssertNotNil(instance);
      XCTAssertTrue(instance.componentReference.isExternalComponent);
      XCTAssertEqualObjects(instance.componentReference, componentMain.component.componentReference);
    }
  }
}

/// Component in document has a component reference and in library component does not.
/// Should end up with updated component but keep component reference from component
/// in document with updated versionUUID for a new version.
- (void)test_upgradedExternalComponent_inDocumentComponentReferenceExists_inLibraryComponentReferenceEmpty
{
  auto settings = _settings(YES); // Document already has component references.

  const DIdentifier root_componentX_id = DIdentifierCreate();

  NSString *const componentX_name = @"Component X";
  NSString *const systemID = @"com.diamond.tests";

  auto componentX = DTBasicLayerComponent(diamond::fromNSString(componentX_name)).child(DTRectangle());

  DTSystem s = DTSystem(diamond::fromNSString(systemID)).publicComponent(componentX);

  DTComposition c =
    DTComposition().child(DTLayerComponentInstance(diamond::fromNSString(componentX_name), root_componentX_id)
                            .fromSystem(diamond::fromNSString(systemID)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                             systems:{s}
                                                            settings:settings
                                                                test:self
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Initial setup
  auto *composition = testEditor.modelController.composition;
  XCTAssertTrue([DComponentReferenceValidator validateComposition:composition]);

  DComponentReference *initial_componentX_componentReference = nil;

  {
    // External Component Main
    auto *const xExternalComponentMain = [composition externalComponentByTestName:componentX_name systemID:systemID];
    XCTAssertNotNil(xExternalComponentMain);
    XCTAssertEqual(xExternalComponentMain.component.layerHierarchy.identifierSet.count,
                   3); // Root + group + 1 rectangle

    initial_componentX_componentReference = xExternalComponentMain.component.componentReference;
    XCTAssertTrue(initial_componentX_componentReference.isExternalComponent);

    {
      // Instance in Root
      auto *const xComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentX_id];
      XCTAssertNotNil(xComponentInstance);
      XCTAssertTrue([xComponentInstance.componentReference
        isInstanceForExternalComponentMain:initial_componentX_componentReference]);
    }
  }

  // Generate a new version of the component
  DEPatchLibrary *updatedPatchLibrary = nil;
  {
    settings = _settings(NO); // Should not have component references.

    // Has 2 rectangle children now instead of 1.
    componentX =
      DTBasicLayerComponent(diamond::fromNSString(componentX_name)).child(DTRectangle()).child(DTRectangle());

    s = DTSystem(diamond::fromNSString(systemID)).publicComponent(componentX);

    c = DTComposition().child(DTLayerComponentInstance(diamond::fromNSString(componentX_name), root_componentX_id)
                                .fromSystem(diamond::fromNSString(systemID)));

    DETestEditor *updatedTestEditor = [DETestEditor editorFromTestComposition:c
                                                                      systems: {s}
                                                                     settings:settings
                                                                         test:self
                                                                        error:&error];
    XCTAssertNil(error, @"error %@", error.description);

    updatedPatchLibrary = updatedTestEditor.patchLibrary;
    XCTAssertNotNil(updatedPatchLibrary);
    auto *const updatedMain =
      [updatedPatchLibrary defaultMainForPrototype:DEExternalComponentPrototypeWithName(componentX_name, systemID)];
    XCTAssertNotNil(updatedMain);
    DComponentReference *const updated_library_componentX_componentReference =
      updatedMain.externalComponent.component.componentReference;
    XCTAssertNotNil(updated_library_componentX_componentReference);
    XCTAssertTrue(updated_library_componentX_componentReference.isEmpty);
  }

  // Perform upgrade, should upgrade component
  {
    NSSet<DEUpgradeReferences *> *upgradeReferences = nil;
    auto *const im = [DEInsertionModel upgradeComposition:composition
                                             patchLibrary:updatedPatchLibrary
                                         staticPortValues:testEditor.modelController.portValuesManager.staticPortValues
                                           upgradedStyles:@{ }
                                    onlyUpgradeReferences:nil
                                     outUpgradeReferences:&upgradeReferences];
    XCTAssertNotNil(im);
    XCTAssertEqual(upgradeReferences.count, 1);
    [testEditor.editor insertInsertionModel:im];
    [testEditor evaluateAndWaitEditorUpdate:self];
  }

  // Check upgrade
  composition = testEditor.modelController.composition;
  XCTAssertTrue([DComponentReferenceValidator validateComposition:composition]);

  {
    // External Component Main
    auto *const xExternalComponentMain = [composition externalComponentByTestName:componentX_name systemID:systemID];
    XCTAssertNotNil(xExternalComponentMain);
    XCTAssertEqual(xExternalComponentMain.component.layerHierarchy.identifierSet.count,
                   4); // Root + group + 2 rectangles

    DComponentReference *const updated_componentX_componentReference =
      xExternalComponentMain.component.componentReference;
    XCTAssertTrue(updated_componentX_componentReference.isExternalComponent);
    XCTAssertNotEqualObjects(updated_componentX_componentReference, initial_componentX_componentReference);
    // MainUUID and SourceUUID should remain same
    XCTAssertEqualObjects(updated_componentX_componentReference.mainUUID,
                          initial_componentX_componentReference.mainUUID);
    XCTAssertEqualObjects(updated_componentX_componentReference.sourceUUID,
                          initial_componentX_componentReference.sourceUUID);
    // VersionUUID should change
    XCTAssertNotEqualObjects(updated_componentX_componentReference.versionUUID,
                             initial_componentX_componentReference.versionUUID);

    {
      // Instance in Root
      auto *const xComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentX_id];
      XCTAssertNotNil(xComponentInstance);
      XCTAssertTrue([xComponentInstance.componentReference
        isInstanceForExternalComponentMain:updated_componentX_componentReference]);
    }
  }

  // Check upgrade again, confirm nothing to upgrade
  {
    NSSet<DEUpgradeReferences *> *upgradeReferences = nil;
    auto *const im = [DEInsertionModel upgradeComposition:composition
                                             patchLibrary:updatedPatchLibrary
                                         staticPortValues:testEditor.modelController.portValuesManager.staticPortValues
                                           upgradedStyles:@{ }
                                    onlyUpgradeReferences:nil
                                     outUpgradeReferences:&upgradeReferences];
    XCTAssertNil(im);
    XCTAssertEqual(upgradeReferences.count, 0);
  }
}

/// Component in document has a component reference and in library component has a component reference.
/// Should end up with component reference from the library on main and instances.
- (void)test_upgradedExternalComponent_inDocumentComponentReferenceExists_inLibraryComponentReferenceExists
{
  auto settings = _settings(YES); // Document already has component references.

  const DIdentifier root_componentX_id = DIdentifierCreate();

  NSString *const componentX_name = @"Component X";
  NSString *const systemID = @"com.diamond.tests";

  auto componentX = DTBasicLayerComponent(diamond::fromNSString(componentX_name)).child(DTRectangle());

  DTSystem s = DTSystem(diamond::fromNSString(systemID)).publicComponent(componentX);

  DTComposition c =
    DTComposition().child(DTLayerComponentInstance(diamond::fromNSString(componentX_name), root_componentX_id)
                            .fromSystem(diamond::fromNSString(systemID)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                             systems:{s}
                                                            settings:settings
                                                                test:self
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Initial setup
  auto *composition = testEditor.modelController.composition;
  XCTAssertTrue([DComponentReferenceValidator validateComposition:composition]);

  DComponentReference *initial_componentX_componentReference = nil;

  {
    // External Component Main
    auto *const xExternalComponentMain = [composition externalComponentByTestName:componentX_name systemID:systemID];
    XCTAssertNotNil(xExternalComponentMain);
    XCTAssertEqual(xExternalComponentMain.component.layerHierarchy.identifierSet.count,
                   3); // Root + group + 1 rectangle

    initial_componentX_componentReference = xExternalComponentMain.component.componentReference;
    XCTAssertTrue(initial_componentX_componentReference.isExternalComponent);

    {
      // Instance in Root
      auto *const xComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentX_id];
      XCTAssertNotNil(xComponentInstance);
      XCTAssertTrue([xComponentInstance.componentReference
        isInstanceForExternalComponentMain:initial_componentX_componentReference]);
    }
  }

  // Generate a new version of the component
  DEPatchLibrary *updatedPatchLibrary = nil;
  DComponentReference *updated_library_componentX_componentReference = nil;
  DComponentReferenceVersionUUID *updated_library_componentX_componentReferenceVersionUUID =
    [DComponentReferenceVersionUUID generate];
  {
    // Has 2 rectangle children now instead of 1 and has same component reference but different version.
    componentX = DTBasicLayerComponent(diamond::fromNSString(componentX_name))
                   .componentReference([initial_componentX_componentReference
                     withVersionUUID:updated_library_componentX_componentReferenceVersionUUID])
                   .child(DTRectangle())
                   .child(DTRectangle());

    s = DTSystem(diamond::fromNSString(systemID)).publicComponent(componentX);

    c = DTComposition().child(DTLayerComponentInstance(diamond::fromNSString(componentX_name), root_componentX_id)
                                .fromSystem(diamond::fromNSString(systemID)));

    DETestEditor *updatedTestEditor = [DETestEditor editorFromTestComposition:c
                                                                      systems: {s}
                                                                     settings:settings
                                                                         test:self
                                                                        error:&error];
    XCTAssertNil(error, @"error %@", error.description);

    updatedPatchLibrary = updatedTestEditor.patchLibrary;
    XCTAssertNotNil(updatedPatchLibrary);
    auto *const updatedMain =
      [updatedPatchLibrary defaultMainForPrototype:DEExternalComponentPrototypeWithName(componentX_name, systemID)];
    XCTAssertNotNil(updatedMain);
    updated_library_componentX_componentReference = updatedMain.externalComponent.component.componentReference;
    XCTAssertNotNil(updated_library_componentX_componentReference);
    XCTAssertTrue(updated_library_componentX_componentReference.isExternalComponent);
    XCTAssertEqualObjects(updated_library_componentX_componentReference.versionUUID,
                          updated_library_componentX_componentReferenceVersionUUID);
  }

  // Perform upgrade
  {
    NSSet<DEUpgradeReferences *> *upgradeReferences = nil;
    auto *const im = [DEInsertionModel upgradeComposition:composition
                                             patchLibrary:updatedPatchLibrary
                                         staticPortValues:testEditor.modelController.portValuesManager.staticPortValues
                                           upgradedStyles:@{ }
                                    onlyUpgradeReferences:nil
                                     outUpgradeReferences:&upgradeReferences];
    XCTAssertNotNil(im);
    XCTAssertEqual(upgradeReferences.count, 1);
    [testEditor.editor insertInsertionModel:im];
    [testEditor evaluateAndWaitEditorUpdate:self];
  }

  // Check upgrade
  composition = testEditor.modelController.composition;
  XCTAssertTrue([DComponentReferenceValidator validateComposition:composition]);

  {
    // External Component Main
    auto *const xExternalComponentMain = [composition externalComponentByTestName:componentX_name systemID:systemID];
    XCTAssertNotNil(xExternalComponentMain);
    XCTAssertEqual(xExternalComponentMain.component.layerHierarchy.identifierSet.count,
                   4); // Root + group + 2 rectangles

    DComponentReference *const updated_componentX_componentReference =
      xExternalComponentMain.component.componentReference;
    XCTAssertTrue(updated_componentX_componentReference.isExternalComponent);
    XCTAssertNotEqualObjects(updated_componentX_componentReference, initial_componentX_componentReference);
    XCTAssertEqualObjects(updated_componentX_componentReference, updated_library_componentX_componentReference);

    {
      // Instance in Root
      auto *const xComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentX_id];
      XCTAssertNotNil(xComponentInstance);
      XCTAssertTrue([xComponentInstance.componentReference
        isInstanceForExternalComponentMain:updated_componentX_componentReference]);
    }
  }

  // Check upgrade again, confirm nothing to upgrade
  {
    NSSet<DEUpgradeReferences *> *upgradeReferences = nil;
    auto *const im = [DEInsertionModel upgradeComposition:composition
                                             patchLibrary:updatedPatchLibrary
                                         staticPortValues:testEditor.modelController.portValuesManager.staticPortValues
                                           upgradedStyles:@{ }
                                    onlyUpgradeReferences:nil
                                     outUpgradeReferences:&upgradeReferences];
    XCTAssertNil(im);
    XCTAssertEqual(upgradeReferences.count, 0);
  }
}

/// Component in document has a migrated component reference and in library component
/// does not. Should end up with updated component but keep component reference from
/// component in document with updated versionUUID for a new version.
- (void)test_upgradedExternalComponent_inDocumentComponentReferenceMigrated_inLibraryComponentReferenceEmpty
{
  auto settings = _settings(NO); // Document does not have component references because we will migrate.

  const DIdentifier root_componentX_id = DIdentifierCreate();

  NSString *const componentX_name = @"Component X";
  NSString *const systemID = @"com.diamond.tests";

  auto componentX = DTBasicLayerComponent(diamond::fromNSString(componentX_name)).child(DTRectangle());

  DTSystem s = DTSystem(diamond::fromNSString(systemID)).publicComponent(componentX);

  DTComposition c =
    DTComposition().child(DTLayerComponentInstance(diamond::fromNSString(componentX_name), root_componentX_id)
                            .fromSystem(diamond::fromNSString(systemID)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                             systems:{s}
                                                            settings:settings
                                                                test:self
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Initial setup
  auto *composition = testEditor.modelController.composition;
  XCTAssertFalse([DComponentReferenceValidator validateComposition:composition]);

  {
    // External Component Main
    auto *const xExternalComponentMain = [composition externalComponentByTestName:componentX_name systemID:systemID];
    XCTAssertNotNil(xExternalComponentMain);
    XCTAssertEqual(xExternalComponentMain.component.layerHierarchy.identifierSet.count,
                   3); // Root + group + 1 rectangle

    XCTAssertTrue(xExternalComponentMain.component.componentReference.isEmpty);

    {
      // Instance in Root
      auto *const xComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentX_id];
      XCTAssertNotNil(xComponentInstance);
      XCTAssertTrue(xComponentInstance.componentReference.isEmpty);
    }
  }

  // Migrate
  {
    auto *const compositionBefore = composition;
    composition = [DComponentReferenceMigrator newWithComposition:compositionBefore].migratedComposition;
    XCTAssertNotEqual(composition, compositionBefore);
    XCTAssertTrue([DComponentReferenceValidator validateComposition:composition]);
    auto *im = [testEditor.modelController insertionModelForRootWithCurrentFocus:testEditor.editor.focus];
    im = [im insertionModelWithChangedComponents:composition.legacyDocumentComponents];
    im = [im insertionModelWithChangedExternalComponents:composition.legacyExternalComponents];
    [testEditor.editor insertInsertionModel:im];
    [testEditor evaluateAndWaitEditorUpdate:self];
    composition = testEditor.modelController.composition;
  }

  DComponentReference *migrated_componentX_componentReference = nil;

  {
    // External Component Main
    auto *const xExternalComponentMain = [composition externalComponentByTestName:componentX_name systemID:systemID];
    XCTAssertNotNil(xExternalComponentMain);
    XCTAssertEqual(xExternalComponentMain.component.layerHierarchy.identifierSet.count,
                   3); // Root + group + 1 rectangle
    migrated_componentX_componentReference = xExternalComponentMain.component.componentReference;
    XCTAssertTrue(migrated_componentX_componentReference.isExternalComponent);
    XCTAssertEqualObjects(migrated_componentX_componentReference.sourceUUID,
                          DComponentReferenceMigratedExternalComponentSourceUUID());

    {
      // Instance in Root
      auto *const xComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentX_id];
      XCTAssertNotNil(xComponentInstance);
      XCTAssertTrue([xComponentInstance.componentReference
        isInstanceForExternalComponentMain:migrated_componentX_componentReference]);
    }
  }

  // Generate a new version of the component
  DEPatchLibrary *updatedPatchLibrary = nil;
  {
    settings = _settings(NO); // Should not have component references.

    // Has 2 rectangle children now instead of 1.
    componentX =
      DTBasicLayerComponent(diamond::fromNSString(componentX_name)).child(DTRectangle()).child(DTRectangle());

    s = DTSystem(diamond::fromNSString(systemID)).publicComponent(componentX);

    c = DTComposition().child(DTLayerComponentInstance(diamond::fromNSString(componentX_name), root_componentX_id)
                                .fromSystem(diamond::fromNSString(systemID)));

    DETestEditor *updatedTestEditor = [DETestEditor editorFromTestComposition:c
                                                                      systems: {s}
                                                                     settings:settings
                                                                         test:self
                                                                        error:&error];
    XCTAssertNil(error, @"error %@", error.description);

    updatedPatchLibrary = updatedTestEditor.patchLibrary;
    XCTAssertNotNil(updatedPatchLibrary);
    auto *const updatedMain =
      [updatedPatchLibrary defaultMainForPrototype:DEExternalComponentPrototypeWithName(componentX_name, systemID)];
    XCTAssertNotNil(updatedMain);
    DComponentReference *const updated_library_componentX_componentReference =
      updatedMain.externalComponent.component.componentReference;
    XCTAssertNotNil(updated_library_componentX_componentReference);
    XCTAssertTrue(updated_library_componentX_componentReference.isEmpty);
  }

  // Perform upgrade, should upgrade component
  {
    NSSet<DEUpgradeReferences *> *upgradeReferences = nil;
    auto *const im = [DEInsertionModel upgradeComposition:composition
                                             patchLibrary:updatedPatchLibrary
                                         staticPortValues:testEditor.modelController.portValuesManager.staticPortValues
                                           upgradedStyles:@{ }
                                    onlyUpgradeReferences:nil
                                     outUpgradeReferences:&upgradeReferences];
    XCTAssertNotNil(im);
    XCTAssertEqual(upgradeReferences.count, 1);
    [testEditor.editor insertInsertionModel:im];
    [testEditor evaluateAndWaitEditorUpdate:self];
  }

  // Check upgrade
  composition = testEditor.modelController.composition;
  XCTAssertTrue([DComponentReferenceValidator validateComposition:composition]);

  {
    // External Component Main
    auto *const xExternalComponentMain = [composition externalComponentByTestName:componentX_name systemID:systemID];
    XCTAssertNotNil(xExternalComponentMain);
    XCTAssertEqual(xExternalComponentMain.component.layerHierarchy.identifierSet.count,
                   4); // Root + group + 2 rectangles

    DComponentReference *const updated_componentX_componentReference =
      xExternalComponentMain.component.componentReference;
    XCTAssertTrue(updated_componentX_componentReference.isExternalComponent);
    XCTAssertNotEqualObjects(updated_componentX_componentReference, migrated_componentX_componentReference);
    // MainUUID and SourceUUID should remain same
    XCTAssertEqualObjects(updated_componentX_componentReference.mainUUID,
                          migrated_componentX_componentReference.mainUUID);
    XCTAssertEqualObjects(updated_componentX_componentReference.sourceUUID,
                          migrated_componentX_componentReference.sourceUUID);
    // VersionUUID should change
    XCTAssertNotEqualObjects(updated_componentX_componentReference.versionUUID,
                             migrated_componentX_componentReference.versionUUID);
    // Should still have legacy prototype
    XCTAssertEqualObjects(updated_componentX_componentReference.legacyPrototype,
                          migrated_componentX_componentReference.legacyPrototype);

    {
      // Instance in Root
      auto *const xComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentX_id];
      XCTAssertNotNil(xComponentInstance);
      XCTAssertTrue([xComponentInstance.componentReference
        isInstanceForExternalComponentMain:updated_componentX_componentReference]);
    }
  }

  // Check upgrade again, confirm nothing to upgrade
  {
    NSSet<DEUpgradeReferences *> *upgradeReferences = nil;
    auto *const im = [DEInsertionModel upgradeComposition:composition
                                             patchLibrary:updatedPatchLibrary
                                         staticPortValues:testEditor.modelController.portValuesManager.staticPortValues
                                           upgradedStyles:@{ }
                                    onlyUpgradeReferences:nil
                                     outUpgradeReferences:&upgradeReferences];
    XCTAssertNil(im);
    XCTAssertEqual(upgradeReferences.count, 0);
  }
}

/// Component in document has a migrated component reference and in library component
/// has a component reference. Should end up with component reference from the library
/// on main and instances.
- (void)test_upgradedExternalComponent_inDocumentComponentReferenceMigrated_inLibraryComponentReferenceExists
{
  auto settings = _settings(NO); // Document does not have component references because we will migrate.

  const DIdentifier root_componentX_id = DIdentifierCreate();

  NSString *const componentX_name = @"Component X";
  NSString *const systemID = @"com.diamond.tests";

  auto componentX = DTBasicLayerComponent(diamond::fromNSString(componentX_name)).child(DTRectangle());

  DTSystem s = DTSystem(diamond::fromNSString(systemID)).publicComponent(componentX);

  DTComposition c =
    DTComposition().child(DTLayerComponentInstance(diamond::fromNSString(componentX_name), root_componentX_id)
                            .fromSystem(diamond::fromNSString(systemID)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                             systems:{s}
                                                            settings:settings
                                                                test:self
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Initial setup
  auto *composition = testEditor.modelController.composition;
  XCTAssertFalse([DComponentReferenceValidator validateComposition:composition]);

  {
    // External Component Main
    auto *const xExternalComponentMain = [composition externalComponentByTestName:componentX_name systemID:systemID];
    XCTAssertNotNil(xExternalComponentMain);
    XCTAssertEqual(xExternalComponentMain.component.layerHierarchy.identifierSet.count,
                   3); // Root + group + 1 rectangle

    XCTAssertTrue(xExternalComponentMain.component.componentReference.isEmpty);

    {
      // Instance in Root
      auto *const xComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentX_id];
      XCTAssertNotNil(xComponentInstance);
      XCTAssertTrue(xComponentInstance.componentReference.isEmpty);
    }
  }

  // Migrate
  {
    auto *const compositionBefore = composition;
    composition = [DComponentReferenceMigrator newWithComposition:compositionBefore].migratedComposition;
    XCTAssertNotEqual(composition, compositionBefore);
    XCTAssertTrue([DComponentReferenceValidator validateComposition:composition]);
    auto *im = [testEditor.modelController insertionModelForRootWithCurrentFocus:testEditor.editor.focus];
    im = [im insertionModelWithChangedComponents:composition.legacyDocumentComponents];
    im = [im insertionModelWithChangedExternalComponents:composition.legacyExternalComponents];
    [testEditor.editor insertInsertionModel:im];
    [testEditor evaluateAndWaitEditorUpdate:self];
    composition = testEditor.modelController.composition;
  }

  DComponentReference *migrated_componentX_componentReference = nil;

  {
    // External Component Main
    auto *const xExternalComponentMain = [composition externalComponentByTestName:componentX_name systemID:systemID];
    XCTAssertNotNil(xExternalComponentMain);
    XCTAssertEqual(xExternalComponentMain.component.layerHierarchy.identifierSet.count,
                   3); // Root + group + 1 rectangle

    migrated_componentX_componentReference = xExternalComponentMain.component.componentReference;
    XCTAssertTrue(migrated_componentX_componentReference.isExternalComponent);
    XCTAssertEqualObjects(migrated_componentX_componentReference.sourceUUID,
                          DComponentReferenceMigratedExternalComponentSourceUUID());

    {
      // Instance in Root
      auto *const xComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentX_id];
      XCTAssertNotNil(xComponentInstance);
      XCTAssertTrue([xComponentInstance.componentReference
        isInstanceForExternalComponentMain:migrated_componentX_componentReference]);
    }
  }

  // Generate a new version of the component
  DEPatchLibrary *updatedPatchLibrary = nil;
  auto *const updated_library_componentX_componentReference =
    [[DComponentReference alloc] initWithMainUUID:[DComponentReferenceMainUUID generate]
                                       sourceUUID:[DComponentReferenceSourceUUID generate]
                                      versionUUID:[DComponentReferenceVersionUUID generate]
                                  legacyPrototype:nil];
  XCTAssertTrue(updated_library_componentX_componentReference.isExternalComponent);
  {
    // Has 2 rectangle children now instead of 1 and has same component reference but different version.
    componentX = DTBasicLayerComponent(diamond::fromNSString(componentX_name))
                   .componentReference(updated_library_componentX_componentReference)
                   .child(DTRectangle())
                   .child(DTRectangle());

    s = DTSystem(diamond::fromNSString(systemID)).publicComponent(componentX);

    c = DTComposition().child(DTLayerComponentInstance(diamond::fromNSString(componentX_name), root_componentX_id)
                                .fromSystem(diamond::fromNSString(systemID)));

    DETestEditor *updatedTestEditor = [DETestEditor editorFromTestComposition:c
                                                                      systems: {s}
                                                                     settings:settings
                                                                         test:self
                                                                        error:&error];
    XCTAssertNil(error, @"error %@", error.description);

    updatedPatchLibrary = updatedTestEditor.patchLibrary;
    XCTAssertNotNil(updatedPatchLibrary);
    auto *const updatedMain =
      [updatedPatchLibrary defaultMainForPrototype:DEExternalComponentPrototypeWithName(componentX_name, systemID)];
    XCTAssertNotNil(updatedMain);
    XCTAssertEqualObjects(updatedMain.externalComponent.component.componentReference,
                          updated_library_componentX_componentReference);
  }

  // Perform upgrade
  {
    NSSet<DEUpgradeReferences *> *upgradeReferences = nil;
    auto *const im = [DEInsertionModel upgradeComposition:composition
                                             patchLibrary:updatedPatchLibrary
                                         staticPortValues:testEditor.modelController.portValuesManager.staticPortValues
                                           upgradedStyles:@{ }
                                    onlyUpgradeReferences:nil
                                     outUpgradeReferences:&upgradeReferences];
    XCTAssertNotNil(im);
    XCTAssertEqual(upgradeReferences.count, 1);
    [testEditor.editor insertInsertionModel:im];
    [testEditor evaluateAndWaitEditorUpdate:self];
  }

  // Check upgrade
  composition = testEditor.modelController.composition;
  XCTAssertTrue([DComponentReferenceValidator validateComposition:composition]);

  {
    // External Component Main
    auto *const xExternalComponentMain = [composition externalComponentByTestName:componentX_name systemID:systemID];
    XCTAssertNotNil(xExternalComponentMain);
    XCTAssertEqual(xExternalComponentMain.component.layerHierarchy.identifierSet.count,
                   4); // Root + group + 2 rectangles

    DComponentReference *const updated_componentX_componentReference =
      xExternalComponentMain.component.componentReference;
    XCTAssertTrue(updated_componentX_componentReference.isExternalComponent);
    XCTAssertNotEqualObjects(updated_componentX_componentReference, migrated_componentX_componentReference);
    XCTAssertEqualObjects(updated_componentX_componentReference, updated_library_componentX_componentReference);

    {
      // Instance in Root
      auto *const xComponentInstance = [composition.root.patchGraph findPatchWithIdentifier:root_componentX_id];
      XCTAssertNotNil(xComponentInstance);
      XCTAssertTrue([xComponentInstance.componentReference
        isInstanceForExternalComponentMain:updated_componentX_componentReference]);
    }
  }

  // Check upgrade again, confirm nothing to upgrade
  {
    NSSet<DEUpgradeReferences *> *upgradeReferences = nil;
    auto *const im = [DEInsertionModel upgradeComposition:composition
                                             patchLibrary:updatedPatchLibrary
                                         staticPortValues:testEditor.modelController.portValuesManager.staticPortValues
                                           upgradedStyles:@{ }
                                    onlyUpgradeReferences:nil
                                     outUpgradeReferences:&upgradeReferences];
    XCTAssertNil(im);
    XCTAssertEqual(upgradeReferences.count, 0);
  }
}

@end
