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

#include <Engine/builtins/JavascriptPatch.h>
#include <Engine/builtins/OptionPickerPatch.h>
#include <Engine/builtins/OptionSenderPatch.h>
#include <Engine/builtins/splitter.h>
#include <Engine/composition/composition.h>
#include <Engine/composition/migration/CompositionMigrationUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/graph.h>

using namespace diamond::engine;

@interface CompositionMigrationUtilsTests : XCTestCase
@end

@implementation CompositionMigrationUtilsTests

- (void)test_migrationVisitEveryPatch {
  auto composition = std::make_shared<Composition>();

  std::unordered_set<PatchID> expectedPatchIDs;

  // Root
  composition->setRootPatch(
      Patch{
          .identifier = 1000,
          .subpatches =
              {
                  {
                      .identifier = 1001,
                      .builtin = Builtin::SPLITTER,
                  },
                  {
                      .identifier = 1002,
                      .builtin = Builtin::SPLITTER,
                  },
              },
      });
  expectedPatchIDs.insert(1001);
  expectedPatchIDs.insert(1002);

  // Document components
  composition->setDocumentComponents({
      {"com.local.a",
       ComponentAndValues{
           .patch =
               Patch{
                   .identifier = 2000,
                   .subpatches =
                       {
                           {
                               .identifier = 2001,
                               .builtin = Builtin::SPLITTER,
                           },
                       },
               }}},
      {"com.local.b",
       ComponentAndValues{
           .patch =
               Patch{
                   .identifier = 3000,
                   .subpatches =
                       {
                           {
                               .identifier = 3001,
                               .builtin = Builtin::SPLITTER,
                           },
                       },
               }}},
  });
  expectedPatchIDs.insert(2001);
  expectedPatchIDs.insert(3001);

  // External components with dependencies
  composition->setExternalComponents({
      {
          "com.external.a",
          ExternalComponent{
              .container =
                  ComponentAndValues{
                      .patch =
                          Patch{
                              .identifier = 4000,
                              .subpatches =
                                  {
                                      {
                                          .identifier = 4001,
                                          .builtin = Builtin::SPLITTER,
                                      },
                                  },
                          }},
              .directDependencies =
                  {
                      {"com.external.a1",
                       ExternalComponent{
                           .container =
                               ComponentAndValues{
                                   .patch =
                                       Patch{
                                           .identifier = 5000,
                                           .subpatches =
                                               {
                                                   {
                                                       .identifier = 5001,
                                                       .builtin =
                                                           Builtin::SPLITTER,
                                                   },
                                               },
                                       }},
                           .directDependencies =
                               {{"com.external.a11",
                                 ExternalComponent{
                                     .container =
                                         ComponentAndValues{
                                             .patch =
                                                 Patch{
                                                     .identifier = 6000,
                                                     .subpatches =
                                                         {
                                                             {
                                                                 .identifier =
                                                                     6001,
                                                                 .builtin =
                                                                     Builtin::
                                                                         SPLITTER,
                                                             },
                                                         },
                                                 }}}}},
                       }},
                      {"com.external.a2",
                       ExternalComponent{
                           .container =
                               ComponentAndValues{
                                   .patch =
                                       Patch{
                                           .identifier = 7000,
                                           .subpatches =
                                               {
                                                   {
                                                       .identifier = 7001,
                                                       .builtin =
                                                           Builtin::SPLITTER,
                                                   },
                                               },
                                       }}}},
                  },
          },
      },
      {"com.external.b",
       ExternalComponent{
           .container =
               ComponentAndValues{
                   .patch =
                       Patch{
                           .identifier = 8000,
                           .subpatches =
                               {
                                   {
                                       .identifier = 8001,
                                       .builtin = Builtin::SPLITTER,
                                   },
                               },
                       }}}},
  });
  expectedPatchIDs.insert(4001);
  expectedPatchIDs.insert(5001);
  expectedPatchIDs.insert(6001);
  expectedPatchIDs.insert(7001);
  expectedPatchIDs.insert(8001);

  // Confirm all expected patches are visited.
  std::unordered_set<PatchID> visitedPatchIDs;
  const bool result =
      migrationVisitEveryPatch(composition, [&visitedPatchIDs](Patch& patch) {
        visitedPatchIDs.insert(patch.identifier);
        return false;
      });

  XCTAssertEqual(visitedPatchIDs.size(), expectedPatchIDs.size());
  XCTAssertTrue(expectedPatchIDs.contains(1001), @"Missing patch in root.");
  XCTAssertTrue(expectedPatchIDs.contains(1002), @"Missing patch in root.");
  XCTAssertTrue(
      expectedPatchIDs.contains(2001), @"Missing patch in document component.");
  XCTAssertTrue(
      expectedPatchIDs.contains(3001), @"Missing patch in document component.");
  XCTAssertTrue(
      expectedPatchIDs.contains(4001), @"Missing patch in external component.");
  XCTAssertTrue(
      expectedPatchIDs.contains(5001),
      @"Missing patch in external component dependency.");
  XCTAssertTrue(
      expectedPatchIDs.contains(6001),
      @"Missing patch in external component recursive dependency.");
  XCTAssertTrue(
      expectedPatchIDs.contains(7001),
      @"Missing patch in external component dependency.");
  XCTAssertTrue(
      expectedPatchIDs.contains(8001), @"Missing patch in external component.");
  XCTAssertFalse(
      result, @"Should not result true when all visited patches return false.");

  // Confirm returning true from each location of patches results in returning
  // true for entire call. Also confirm able to mutate the patches.
  {
    // Patch in root
    XCTAssertEqual(
        composition->rootPatch()->subpatches[0].name,
        "",
        @"Should have no name before migration.");
    XCTAssertTrue(
        migrationVisitEveryPatch(
            composition,
            [](Patch& patch) {
              if (patch.identifier == 1001) {
                patch.name = "Patch in Root";
                return true;
              }
              return false;
            }),
        @"Should return true when patch in root returns true.");
    XCTAssertEqual(
        composition->rootPatch()->subpatches[0].name,
        "Patch in Root",
        @"Should have updated name after migration.");
  }
  {
    // Patch in document component.
    XCTAssertEqual(
        composition->documentComponents()
            .at("com.local.a")
            .patch.subpatches[0]
            .name,
        "",
        @"Should have no name before migration.");
    XCTAssertTrue(
        migrationVisitEveryPatch(
            composition,
            [](Patch& patch) {
              if (patch.identifier == 2001) {
                patch.name = "Patch in Document Component";
                return true;
              }
              return false;
            }),
        @"Should return true when patch in document component returns true.");
    XCTAssertEqual(
        composition->documentComponents()
            .at("com.local.a")
            .patch.subpatches[0]
            .name,
        "Patch in Document Component",
        @"Should have updated name after migration.");
  }
  {
    // Patch in external component.
    XCTAssertEqual(
        composition->externalComponents()
            .at("com.external.a")
            .container.patch.subpatches[0]
            .name,
        "",
        @"Should have no name before migration.");
    XCTAssertTrue(
        migrationVisitEveryPatch(
            composition,
            [](Patch& patch) {
              if (patch.identifier == 4001) {
                patch.name = "Patch in External Component";
                return true;
              }
              return false;
            }),
        @"Should return true when patch in external component returns true.");
    XCTAssertEqual(
        composition->externalComponents()
            .at("com.external.a")
            .container.patch.subpatches[0]
            .name,
        "Patch in External Component",
        @"Should have updated name after migration.");
  }
  {
    // Patch in external component dependency.
    XCTAssertEqual(
        composition->externalComponents()
            .at("com.external.a")
            .directDependencies.at("com.external.a1")
            .container.patch.subpatches[0]
            .name,
        "",
        @"Should have no name before migration.");
    XCTAssertTrue(
        migrationVisitEveryPatch(
            composition,
            [](Patch& patch) {
              if (patch.identifier == 5001) {
                patch.name = "Patch in External Component Dependency";
                return true;
              }
              return false;
            }),
        @"Should return true when patch in external component dependency returns true.");
    XCTAssertEqual(
        composition->externalComponents()
            .at("com.external.a")
            .directDependencies.at("com.external.a1")
            .container.patch.subpatches[0]
            .name,
        "Patch in External Component Dependency",
        @"Should have updated name after migration.");
  }
  {
    // Patch in external component recursive dependency.
    XCTAssertEqual(
        composition->externalComponents()
            .at("com.external.a")
            .directDependencies.at("com.external.a1")
            .directDependencies.at("com.external.a11")
            .container.patch.subpatches[0]
            .name,
        "",
        @"Should have no name before migration.");
    XCTAssertTrue(
        migrationVisitEveryPatch(
            composition,
            [](Patch& patch) {
              if (patch.identifier == 6001) {
                patch.name = "Patch in External Component Dependency";
                return true;
              }
              return false;
            }),
        @"Should return true when patch in external component recursive dependency returns true.");
    XCTAssertEqual(
        composition->externalComponents()
            .at("com.external.a")
            .directDependencies.at("com.external.a1")
            .directDependencies.at("com.external.a11")
            .container.patch.subpatches[0]
            .name,
        "Patch in External Component Dependency",
        @"Should have updated name after migration.");
  }
}

- (void)test_portEditorDataArePrototypicallyEqual {
  const PortEditorData original = PortEditorData{
      .about = "about",
      .hidden = false,
      .hiddenValue = false,
      .isVariant = false,
      .category = "category",
      .passthroughForPortTag = 0,
      .hasReference = false,
      .hiddenName = false,
      .referencePortTag = 0,
      .globalVariableProxy = false,
      .virtualSublayerAutoProp = false,
      .doNotCopyValueAcrossDeletedConnection = false,
      .enumOptions = {},
  };

  // Unchanged
  XCTAssertTrue(portEditorDataArePrototypicallyEqual(original, original));

  {
    // about
    PortEditorData changed = original;
    changed.about = "new about";
    XCTAssertFalse(portEditorDataArePrototypicallyEqual(original, changed));
  }

  {
    // hidden
    PortEditorData changed = original;
    changed.hidden = true;
    XCTAssertFalse(portEditorDataArePrototypicallyEqual(original, changed));
  }

  {
    // hiddenValue
    PortEditorData changed = original;
    changed.hiddenValue = true;
    XCTAssertFalse(portEditorDataArePrototypicallyEqual(original, changed));
  }

  {
    // isVariant
    PortEditorData changed = original;
    changed.isVariant = true;
    XCTAssertFalse(portEditorDataArePrototypicallyEqual(original, changed));
  }

  {
    // category
    PortEditorData changed = original;
    changed.category = "new category";
    XCTAssertFalse(portEditorDataArePrototypicallyEqual(original, changed));
  }

  {
    // passthroughForPortTag
    PortEditorData changed = original;
    changed.passthroughForPortTag = 1;
    XCTAssertFalse(portEditorDataArePrototypicallyEqual(original, changed));
  }

  {
    // hasReference
    PortEditorData changed = original;
    changed.hasReference = true;
    XCTAssertFalse(portEditorDataArePrototypicallyEqual(original, changed));
  }

  {
    // referencePortTag
    PortEditorData changed = original;
    changed.referencePortTag = 1;
    XCTAssertFalse(portEditorDataArePrototypicallyEqual(original, changed));
  }

  {
    // globalVariableProxy
    PortEditorData changed = original;
    changed.globalVariableProxy = true;
    XCTAssertTrue(portEditorDataArePrototypicallyEqual(original, changed));
  }

  {
    // virtualSublayerAutoProp
    PortEditorData changed = original;
    changed.virtualSublayerAutoProp = true;
    XCTAssertTrue(portEditorDataArePrototypicallyEqual(original, changed));
  }

  {
    // doNotCopyValueAcrossDeletedConnection
    PortEditorData changed = original;
    changed.doNotCopyValueAcrossDeletedConnection = true;
    XCTAssertTrue(portEditorDataArePrototypicallyEqual(original, changed));
  }

  {
    // enumOptions
    PortEditorData changed = original;
    changed.enumOptions = {"enum option"};
    XCTAssertFalse(portEditorDataArePrototypicallyEqual(original, changed));
  }
}

- (void)test_portsArePrototypicallyEqual {
  const PortEditorData originalPortEditorData = PortEditorData{
      .about = "about",
      .hidden = false,
      .hiddenValue = false,
      .isVariant = false,
      .category = "category",
      .passthroughForPortTag = 0,
      .hasReference = false,
      .hiddenName = false,
      .referencePortTag = 0,
      .globalVariableProxy = false,
      .virtualSublayerAutoProp = false,
      .doNotCopyValueAcrossDeletedConnection = false,
      .enumOptions = {},
  };

  const Port original = Port{
      .identifier = 1,
      .name = "name",
      .tag = 1,
      .typeInfo = {Type::FLOAT},
      .defaultValue = Value(0.),
      .editorData = originalPortEditorData,
      .loopBehavior = PortLoopBehavior::Default,
      .virtualPortID = 0,
  };

  // Unchanged
  XCTAssertTrue(portsArePrototypicallyEqual(original, original));

  {
    // identifier
    Port changed = original;
    changed.identifier = 2;
    XCTAssertTrue(portsArePrototypicallyEqual(original, changed));
  }
  {
    // name
    Port changed = original;
    changed.name = "changed name";
    XCTAssertFalse(portsArePrototypicallyEqual(original, changed));
  }
  {
    // tag
    Port changed = original;
    changed.tag = 2;
    XCTAssertFalse(portsArePrototypicallyEqual(original, changed));
  }
  {
    // typeInfo
    Port changed = original;
    changed.typeInfo = {Type::INTEGER};
    XCTAssertFalse(portsArePrototypicallyEqual(original, changed));
  }
  {
    // defaultValue
    Port changed = original;
    changed.defaultValue = Value(2);
    XCTAssertFalse(portsArePrototypicallyEqual(original, changed));
  }

  {
    // loopBehavior
    Port changed = original;
    changed.loopBehavior = PortLoopBehavior::InputLoop;
    XCTAssertFalse(portsArePrototypicallyEqual(original, changed));
  }
  {
    // editorData with change that will return FALSE for
    // portEditorDataArePrototypicallyEqual().
    Port changed = original;
    PortEditorData changedPortEditorData = originalPortEditorData;
    changedPortEditorData.hidden = true;
    changed.editorData = changedPortEditorData;
    XCTAssertFalse(portsArePrototypicallyEqual(original, changed));
  }
  {
    // editorData with change that will return TRUE for
    // portEditorDataArePrototypicallyEqual().
    Port changed = original;
    PortEditorData changedPortEditorData = originalPortEditorData;
    changedPortEditorData.doNotCopyValueAcrossDeletedConnection = true;
    changed.editorData = changedPortEditorData;
    XCTAssertTrue(portsArePrototypicallyEqual(original, changed));
  }
  {
    // virtualPortID
    Port changed = original;
    changed.virtualPortID = 1;
    XCTAssertTrue(portsArePrototypicallyEqual(original, changed));
  }
}

- (void)test_patchEditorDataArePrototypicallyEqual {
  const PatchEditorData original = PatchEditorData{
      .libraryInfo =
          PatchEditorDataLibraryInfo{
              .availableInComponentsOnly = false,
          },
      .variableInputCount =
          {
              .min = 2,
              .max = 32,
          },
      .variableOutputCount =
          {
              .min = 2,
              .max = 32,
          },
      .javascriptAPIVersion = 1,
      .variableScope = PatchEditorDataVariableScope::Local,
  };

  // Unchanged
  XCTAssertTrue(patchEditorDataArePrototypicallyEqual(original, original));

  {
    // libraryInfo
    PatchEditorData changed = original;
    changed.libraryInfo.availableInComponentsOnly = true;
    XCTAssertTrue(patchEditorDataArePrototypicallyEqual(original, changed));
  }
  {
    // variableInputCount
    PatchEditorData changed = original;
    changed.variableInputCount.max = 10;
    XCTAssertFalse(patchEditorDataArePrototypicallyEqual(original, changed));
  }
  {
    // variableOutputCount
    PatchEditorData changed = original;
    changed.variableOutputCount.max = 10;
    XCTAssertFalse(patchEditorDataArePrototypicallyEqual(original, changed));
  }
  {
    // javascriptAPIVersion
    PatchEditorData changed = original;
    changed.javascriptAPIVersion = 2;
    XCTAssertFalse(patchEditorDataArePrototypicallyEqual(original, changed));
  }
  {
    // variableScope
    PatchEditorData changed = original;
    changed.variableScope = PatchEditorDataVariableScope::Global;
    XCTAssertTrue(patchEditorDataArePrototypicallyEqual(original, changed));
  }
}

- (void)test_patchesArePrototypicallyEqual {
  {
    // Tests with Splitter
    const Patch original = std::make_unique<SplitterPatch>()->patches().front();

    // Unchanged
    XCTAssertTrue(patchesArePrototypicallyEqual(original, original));

    {
      // editorData with change that will return FALSE for
      // patchEditorDataArePrototypicallyEqual().
      Patch changed = original;
      {
        PatchEditorData changedPortEditorData =
            PatchEditorData::fromMap(original.editorData);
        changedPortEditorData.javascriptAPIVersion = 2;
        changed.editorData = changedPortEditorData;
      }
      XCTAssertFalse(patchesArePrototypicallyEqual(original, changed));
    }
    {
      // editorData with change that will return TRUE for
      // patchEditorDataArePrototypicallyEqual().
      Patch changed = original;
      {
        PatchEditorData changedPortEditorData =
            PatchEditorData::fromMap(original.editorData);
        changedPortEditorData.variableScope =
            PatchEditorDataVariableScope::Global;
        changed.editorData = changedPortEditorData;
      }
      XCTAssertTrue(patchesArePrototypicallyEqual(original, changed));
    }
  }

  {
    // Tests with Option Picker
    const Patch original =
        std::make_unique<OptionPickerPatch>()->patches().front();

    // Unchanged
    XCTAssertTrue(patchesArePrototypicallyEqual(original, original));

    {
      // Change type of input, confirm no longer considered equal.
      Patch changed = original;
      {
        XCTAssertEqual(changed.inputs.front().typeInfo.type, Type::INTEGER);
        std::vector<Port> inputs = {
            changed.inputs.begin(), changed.inputs.end()};
        inputs.front().typeInfo = {Type::BOOLEAN};
        changed.inputs = {inputs.begin(), inputs.end()};
        XCTAssertEqual(changed.inputs.front().typeInfo.type, Type::BOOLEAN);
      }
      XCTAssertFalse(patchesArePrototypicallyEqual(original, changed));
    }

    {
      // Add additional inputs, confirm still considered equal.
      Patch changed = original;
      {
        XCTAssertEqual(changed.inputs.size(), 4);
        std::vector<Port> inputs = {
            changed.inputs.begin(), changed.inputs.end()};
        inputs.emplace_back(inputs.back());
        inputs.emplace_back(inputs.back());
        changed.inputs = {inputs.begin(), inputs.end()};
        XCTAssertEqual(changed.inputs.size(), 6);
      }
      XCTAssertTrue(patchesArePrototypicallyEqual(original, changed));
    }

    {
      // Add additional output, confirm no longer considered equal.
      Patch changed = original;
      {
        XCTAssertEqual(changed.outputs.size(), 1);
        std::vector<Port> outputs = {
            changed.outputs.begin(), changed.outputs.end()};
        outputs.emplace_back(outputs.back());
        changed.outputs = {outputs.begin(), outputs.end()};
        XCTAssertEqual(changed.outputs.size(), 2);
      }
      XCTAssertFalse(patchesArePrototypicallyEqual(original, changed));
    }
  }

  {
    // Tests with Option Sender
    const Patch original =
        std::make_unique<OptionSenderPatch>()->patches().front();

    // Unchanged
    XCTAssertTrue(patchesArePrototypicallyEqual(original, original));

    {
      // Add additional outputs, confirm still considered equal.
      Patch changed = original;
      {
        XCTAssertEqual(changed.inputs.size(), 3);
        std::vector<Port> outputs = {
            changed.outputs.begin(), changed.outputs.end()};
        outputs.emplace_back(outputs.back());
        outputs.emplace_back(outputs.back());
        changed.outputs = {outputs.begin(), outputs.end()};
        XCTAssertEqual(changed.outputs.size(), 5);
      }
      XCTAssertTrue(patchesArePrototypicallyEqual(original, changed));
    }
  }

  {
    // Tests with Javascript Patch
    const Patch original =
        std::make_unique<JavascriptPatch>(JavascriptPatch::PatchType::Normal)
            ->patches()
            .front();

    // Unchanged
    XCTAssertTrue(patchesArePrototypicallyEqual(original, original));

    {
      // Add inputs and outputs, confirm still considered equal.
      Patch changed = original;
      {
        XCTAssertEqual(changed.inputs.size(), 1);
        std::vector<Port> inputs = {
            changed.inputs.begin(), changed.inputs.end()};
        inputs.emplace_back(Port{.typeInfo = {Type::FLOAT}});
        changed.inputs = {inputs.begin(), inputs.end()};
        XCTAssertEqual(changed.inputs.size(), 2);
      }
      {
        XCTAssertEqual(changed.outputs.size(), 0);
        std::vector<Port> outputs = {
            changed.outputs.begin(), changed.outputs.end()};
        outputs.emplace_back(Port{.typeInfo = {Type::FLOAT}});
        changed.outputs = {outputs.begin(), outputs.end()};
        XCTAssertEqual(changed.outputs.size(), 1);
      }
      XCTAssertTrue(patchesArePrototypicallyEqual(original, changed));
    }
  }
}

@end
