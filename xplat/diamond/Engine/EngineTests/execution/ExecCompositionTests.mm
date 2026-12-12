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

#include <diamond/foundation/ExecPatch.h>
#include "../../Engine/composition/composition.h"
#include "../../Engine/core/builtins.h"
#include "../../Engine/execution/ExecComponentInstance.h"
#include "../../Engine/execution/ExecComposition.h"
#include "../../Engine/execution/ExecExternalComponent.h"
#include "../../Engine/execution/ExecPatchInstance.h"
#include "../../Engine/execution/ExecRoot.h"

#include "../EngineTestUtils.h"

@interface ExecCompositionTests : XCTestCase
@end

using namespace diamond::engine;

@implementation ExecCompositionTests

- (void)testEmptyComposition {
  // Build a Composition
  std::shared_ptr<Composition> composition = std::make_shared<Composition>();
  {
    auto rootPatch = Patch{
        .identifier = 1000,
    };
    composition->setRootPatch(rootPatch);
  }

  // Convert Composition to ExecComposition
  const auto builtinRegistry = diamond::engine::getSharedBuiltinRegistry();
  auto execComposition = ExecComposition::compile(composition, builtinRegistry);

  // Assert properties
  const auto root = execComposition->root();
  XCTAssertNotEqual(root, nullptr, @"ExecComposition has no root.");
  XCTAssertEqual(
      root->identifier(),
      1000,
      @"ExecComposition root has incorrect identifier.");

  const auto documentComponents =
      execComposition->test_execDocumentComponents();
  XCTAssertTrue(
      documentComponents.empty(),
      @"ExecComposition should have no document components.");
}

- (void)testCompositionWithDocumentComponent {
  const std::string aPrototype = "com.facebook.local.A";
  const auto aMainUUID = ComponentReference::MainUUID::generate();
  const auto aSourceUUID =
      ComponentReference::SourceUUID(); // Document source is empty
  const auto aVersionUUID = ComponentReference::VersionUUID::generate();
  const auto aComponentReference =
      ComponentReference(aMainUUID, aSourceUUID, aVersionUUID, aPrototype);

  const auto aComponentReferenceInstance = ComponentReference(
      aMainUUID,
      aSourceUUID,
      ComponentReference::VersionUUID(), // Document version is empty
      aPrototype);

  // Build a Composition
  std::shared_ptr<Composition> composition = std::make_shared<Composition>();
  {
    auto rootPatch = Patch{
        .identifier = 1000,
        .kind = PatchKind::ROOT,
        .subpatches = {
            tests::FakeComponentInstance(
                1001, aPrototype, aComponentReferenceInstance),
        }};
    composition->setRootPatch(rootPatch);
  }

  composition->setDocumentComponents({
      {
          aPrototype,
          {
              Patch{
                  .identifier = 2000,
                  .kind = PatchKind::COMPONENT,
                  .prototype = aPrototype,
                  .componentReference = aComponentReference,
                  .inputs =
                      {
                          Port{
                              .identifier = 2010,
                          },
                      },
                  .outputs =
                      {
                          Port{
                              .identifier = 2020,
                          },
                      },
              },
          },
      },
  });

  // Convert Composition to ExecComposition
  const auto builtinRegistry = diamond::engine::getSharedBuiltinRegistry();
  auto execComposition = ExecComposition::compile(composition, builtinRegistry);

  // Assert root properties
  const auto root = execComposition->root();
  XCTAssertFalse(root == nullptr, @"ExecComposition has no root.");
  XCTAssertEqual(
      root->identifier(),
      1000,
      @"ExecComposition root has incorrect identifier.");
  XCTAssertEqual(
      root->subpatches().size(),
      1,
      @"ExecComposition root has incorrect subpatch count.");

  // Assert document component properties
  const auto documentComponents =
      execComposition->test_execDocumentComponents();
  XCTAssertEqual(
      documentComponents.size(),
      1,
      @"ExecComposition should have one document components.");
  auto it = std::find_if(
      documentComponents.begin(),
      documentComponents.end(),
      [&aPrototype](const auto& component) {
        return component->prototype() == aPrototype;
      });
  const auto documentComponent = it != documentComponents.end() ? *it : nullptr;
  XCTAssertNotEqual(
      documentComponent,
      nullptr,
      @"ExecComposition document component not found for prototype.");
  if (!documentComponent) {
    return;
  }

  XCTAssertEqual(documentComponent->componentReference(), aComponentReference);

  {
    const auto& inputs = documentComponent->execPatch()->inputs();
    if (inputs.size() != 1) {
      XCTFail(
          @"ExecComposition document component does not have correct input count.");
    } else {
      XCTAssertEqual(
          inputs[0].identifier(),
          2010,
          @"ExecComposition document component input has incorrect identifier.");
    }
  }
  {
    const auto& outputs = documentComponent->execPatch()->outputs();
    if (outputs.size() != 1) {
      XCTFail(
          @"ExecComposition document component does not have correct output count.");
    } else {
      XCTAssertEqual(
          outputs[0].identifier(),
          2020,
          @"ExecComposition document component output has incorrect identifier.");
    }
  }

  // Assert document component instance properties
  const auto* subpatch = root->subpatches().front().get();
  XCTAssertEqual(
      subpatch->identifier(),
      1001,
      @"ExecComposition instance in root has incorrect identifier.");
  const auto* componentInstance =
      dynamic_cast<const ExecComponentInstance*>(subpatch);
  XCTAssertNotEqual(
      componentInstance,
      nullptr,
      @"ExecComposition instance in root is incorrect type.");
  if (!componentInstance) {
    return;
  }

  XCTAssertEqual(
      componentInstance->mainExecComponent(
          root->componentByPrototypeProvider().get(), execComposition.get()),
      documentComponent,
      @"ExecComposition component instance in root does not have reference to main.");
  XCTAssertEqual(
      componentInstance->componentReference(), aComponentReferenceInstance);
}

- (void)testCompositionWithExternalComponent {
  const std::string aPrototype = "com.facebook.external.A";
  const auto aMainUUID = ComponentReference::MainUUID::generate();
  const auto aSourceUUID = ComponentReference::SourceUUID::generate();
  const auto aVersionUUID = ComponentReference::VersionUUID::generate();
  const auto aComponentReference =
      ComponentReference(aMainUUID, aSourceUUID, aVersionUUID, aPrototype);

  const auto aComponentReferenceInstance = aComponentReference;

  // Build a Composition
  std::shared_ptr<Composition> composition = std::make_shared<Composition>();
  {
    auto rootPatch = Patch{
        .identifier = 1000,
        .subpatches =
            {
                tests::FakeComponentInstance(
                    1001, aPrototype, aComponentReferenceInstance),
            },
    };
    composition->setRootPatch(rootPatch);
  }
  composition->setExternalComponents({
      {
          aPrototype,
          ExternalComponent{
              .container =
                  {
                      .patch =
                          Patch{
                              .identifier = 2000,
                              .prototype = aPrototype,
                              .componentReference = aComponentReference,
                              .inputs =
                                  {
                                      Port{
                                          .identifier = 2010,
                                      },
                                  },
                              .outputs =
                                  {
                                      Port{
                                          .identifier = 2020,
                                      },
                                  },
                          },
                      .values = {},
                  },
              .directDependencies = {},
          },
      },
  });

  // Convert Composition to ExecComposition
  const auto builtinRegistry = diamond::engine::getSharedBuiltinRegistry();
  auto execComposition = ExecComposition::compile(composition, builtinRegistry);

  // Assert root properties
  const auto root = execComposition->root();
  XCTAssertFalse(root == nullptr, @"ExecComposition has no root.");
  XCTAssertEqual(
      root->identifier(),
      1000,
      @"ExecComposition root has incorrect identifier.");
  XCTAssertEqual(
      root->subpatches().size(),
      1,
      @"ExecComposition root has incorrect subpatch count.");

  // Assert external component properties
  const auto externalComponents =
      execComposition->test_execExternalComponents();
  XCTAssertEqual(
      externalComponents.size(),
      1,
      @"ExecComposition should have one external component.");
  auto it = std::find_if(
      externalComponents.begin(),
      externalComponents.end(),
      [&aPrototype](const auto& component) {
        return component->prototype() == aPrototype;
      });
  const auto externalComponent = it != externalComponents.end() ? *it : nullptr;
  XCTAssertNotEqual(
      externalComponent,
      nullptr,
      @"ExecComposition external component not found for prototype.");
  if (!externalComponent) {
    return;
  }

  XCTAssertEqual(externalComponent->componentReference(), aComponentReference);

  {
    const auto& inputs = externalComponent->execPatch()->inputs();
    if (inputs.size() != 1) {
      XCTFail(
          @"ExecComposition external component does not have correct input count.");
    } else {
      XCTAssertEqual(
          inputs[0].identifier(),
          2010,
          @"ExecComposition external component input has incorrect identifier.");
    }
  }
  {
    const auto& outputs = externalComponent->execPatch()->outputs();
    if (outputs.size() != 1) {
      XCTFail(
          @"ExecComposition external component does not have correct output count.");
    } else {
      XCTAssertEqual(
          outputs[0].identifier(),
          2020,
          @"ExecComposition external component output has incorrect identifier.");
    }
  }

  // Assert external component instance properties
  const auto* subpatch = root->subpatches().front().get();
  XCTAssertEqual(
      subpatch->identifier(),
      1001,
      @"ExecComposition instance in root has incorrect identifier.");
  const auto* componentInstance =
      dynamic_cast<const ExecComponentInstance*>(subpatch);
  XCTAssertNotEqual(
      componentInstance,
      nullptr,
      @"ExecComposition instance in root is incorrect type.");
  if (!componentInstance) {
    return;
  }

  XCTAssertEqual(
      componentInstance->mainExecComponent(
          root->componentByPrototypeProvider().get(), execComposition.get()),
      externalComponent,
      @"ExecComposition external instance in root does not have reference to main.");
  XCTAssertEqual(
      componentInstance->componentReference(), aComponentReferenceInstance);
}

- (void)testCompositionWithExternalComponentWithDependency {
  const std::string aPrototype = "com.facebook.external.A";
  const std::string bPrototype = "com.facebook.external.B";
  const auto aMainUUID = ComponentReference::MainUUID::generate();
  const auto bMainUUID = ComponentReference::MainUUID::generate();
  const auto aSourceUUID = ComponentReference::SourceUUID::generate();
  const auto bSourceUUID = aSourceUUID; // Same source
  const auto aVersionUUID = ComponentReference::VersionUUID::generate();
  const auto bVersionUUID = ComponentReference::VersionUUID::generate();

  const auto aComponentReference =
      ComponentReference(aMainUUID, aSourceUUID, aVersionUUID, aPrototype);
  const auto bComponentReference =
      ComponentReference(bMainUUID, bSourceUUID, bVersionUUID, bPrototype);

  const auto aComponentReferenceInstance = aComponentReference;
  const auto bComponentReferenceInstance = bComponentReference;

  // Build a Composition
  std::shared_ptr<Composition> composition = std::make_shared<Composition>();
  {
    auto rootPatch = Patch{
        .identifier = 1000,
        .subpatches =
            {
                tests::FakeComponentInstance(
                    1001, aPrototype, aComponentReferenceInstance),
            },
    };
    composition->setRootPatch(rootPatch);
  }
  composition->setExternalComponents({
      {
          aPrototype,
          ExternalComponent{
              .container =
                  {
                      .patch =
                          Patch{
                              .identifier = 2000,
                              .subpatches =
                                  {
                                      tests::FakeComponentInstance(
                                          1002,
                                          bPrototype,
                                          bComponentReferenceInstance),
                                  },
                              .prototype = aPrototype,
                              .componentReference = aComponentReference,
                          },
                      .values = {},
                  },
              .directDependencies =
                  {
                      {bPrototype,
                       ExternalComponent{
                           .container =
                               {
                                   .patch =
                                       Patch{
                                           .identifier = 2001,
                                           .prototype = bPrototype,
                                           .componentReference =
                                               bComponentReference,
                                           .inputs =
                                               {
                                                   Port{
                                                       .identifier = 2010,
                                                   },
                                               },
                                           .outputs =
                                               {
                                                   Port{
                                                       .identifier = 2020,
                                                   },
                                               },
                                       },
                                   .values = {},
                               }}},
                  },
          },
      },
  });

  // Convert Composition to ExecComposition
  const auto builtinRegistry = diamond::engine::getSharedBuiltinRegistry();
  auto execComposition = ExecComposition::compile(composition, builtinRegistry);

  // Assert root properties
  const auto root = execComposition->root();
  XCTAssertFalse(root == nullptr, @"ExecComposition has no root.");
  XCTAssertEqual(
      root->identifier(),
      1000,
      @"ExecComposition root has incorrect identifier.");
  XCTAssertEqual(
      root->subpatches().size(),
      1,
      @"ExecComposition root has incorrect subpatch count.");

  // Assert external component properties
  const auto externalComponents =
      execComposition->test_execExternalComponents();
  XCTAssertEqual(
      externalComponents.size(),
      1,
      @"ExecComposition should have one external component.");
  auto it = std::find_if(
      externalComponents.begin(),
      externalComponents.end(),
      [&aPrototype](const auto& component) {
        return component->prototype() == aPrototype;
      });
  const auto externalComponent = it != externalComponents.end() ? *it : nullptr;
  XCTAssertNotEqual(
      externalComponent,
      nullptr,
      @"ExecComposition external component not found for prototype.");
  if (!externalComponent) {
    return;
  }

  XCTAssertEqual(externalComponent->componentReference(), aComponentReference);

  // Confirm external component instance
  const auto* subpatch = root->subpatches().front().get();
  XCTAssertEqual(
      subpatch->identifier(),
      1001,
      @"ExecComposition instance in root has incorrect identifier.");
  const auto* componentInstance =
      dynamic_cast<const ExecComponentInstance*>(subpatch);
  XCTAssertNotEqual(
      componentInstance,
      nullptr,
      @"ExecComposition instance in root is incorrect type.");
  if (!componentInstance) {
    return;
  }

  XCTAssertEqual(
      componentInstance->componentReference(), aComponentReferenceInstance);

  const auto main = componentInstance->mainExecComponent(
      root->componentByPrototypeProvider().get(), execComposition.get());
  XCTAssertEqual(
      main,
      externalComponent,
      @"ExecComposition external instance in root does not have reference to main.");
  auto externalMain =
      std::dynamic_pointer_cast<const ExecExternalComponent>(main);
  XCTAssertNotEqual(
      externalMain, nullptr, @"ExecComposition main is incorrect type.");
  if (!externalMain) {
    return;
  }

  // Confirm dependencies for external component main
  const auto dependencies = externalMain->dependencies();
  XCTAssertEqual(
      dependencies.size(),
      1,
      @"ExecComposition external component main should have one dependency.");
  const auto dependency = dependencies.at(bPrototype);
  XCTAssertNotEqual(
      dependency,
      nullptr,
      @"ExecComposition dependency not found for prototype.");
  if (!dependency) {
    return;
  }

  XCTAssertEqual(dependency->componentReference(), bComponentReference);

  {
    const auto& inputs = dependency->execPatch()->inputs();
    XCTAssertEqual(
        inputs.size(),
        1,
        @"ExecComposition external component dependency does not have correct input count.");
    const auto& input = inputs[0];
    XCTAssertEqual(
        input.identifier(),
        2010,
        @"ExecComposition external component dependency input has incorrect identifier.");
  }
  {
    const auto& outputs = dependency->execPatch()->outputs();
    XCTAssertEqual(
        outputs.size(),
        1,
        @"ExecComposition external component dependency does not have correct output count.");
    const auto& output = outputs[0];
    XCTAssertEqual(
        output.identifier(),
        2020,
        @"ExecComposition external component dependency output has incorrect identifier.");
  }

  // Confirm instance in main.
  XCTAssertEqual(
      main->subpatches().size(),
      1,
      @"ExecComposition external component main should have one subpatch.");
  const auto* mainSubpatch = main->subpatches().front().get();
  XCTAssertEqual(
      mainSubpatch->identifier(),
      1002,
      @"ExecComposition external component main subpatch has wrong identifier.");
  const auto* mainSubpatchInstance =
      dynamic_cast<const ExecComponentInstance*>(mainSubpatch);
  XCTAssertNotEqual(
      mainSubpatchInstance,
      nullptr,
      @"ExecComposition main subpatch instance is incorrect type.");
  if (!mainSubpatchInstance) {
    return;
  }

  XCTAssertEqual(
      mainSubpatchInstance->mainExecComponent(
          externalMain->componentByPrototypeProvider().get(),
          execComposition.get()),
      dependency,
      @"ExecComposition external instance in external component does not have reference to main.");
  XCTAssertEqual(
      mainSubpatchInstance->componentReference(), bComponentReferenceInstance);
}

// Tests that document components are returned in proper dependency order.
- (void)testDocumentComponentOrderedPrototypes {
  const std::string prototypeA = "com.facebook.local.A";
  const std::string prototypeB = "com.facebook.local.B";
  const std::string prototypeC = "com.facebook.local.C";

  // No dependencies.
  auto actualPrototypes = ExecComposition::documentComponentOrderedPrototypes({
      {
          prototypeA,
          {
              Patch{
                  .prototype = prototypeA,
              },
          },
      },
      {
          prototypeB,
          {
              Patch{
                  .prototype = prototypeB,
              },
          },
      },
      {
          prototypeC,
          {
              Patch{
                  .prototype = prototypeC,
              },
          },
      },
  });

  std::vector<std::string> expectedPrototypes = {
      prototypeA,
      prototypeB,
      prototypeC,
  };
  XCTAssertEqual(expectedPrototypes, actualPrototypes);

  // A depends on B.
  actualPrototypes = ExecComposition::documentComponentOrderedPrototypes({
      {
          prototypeA,
          {
              Patch{
                  .prototype = prototypeA,
                  .subpatches =
                      {
                          Patch{
                              .prototype = prototypeB,
                          },
                      }},
          },
      },
      {
          prototypeB,
          {
              Patch{
                  .prototype = prototypeB,
              },
          },
      },
      {
          prototypeC,
          {
              Patch{
                  .prototype = prototypeC,
              },
          },
      },
  });

  expectedPrototypes = {
      prototypeB,
      prototypeC,
      prototypeA,
  };
  XCTAssertEqual(expectedPrototypes, actualPrototypes);

  // B depends on C.
  actualPrototypes = ExecComposition::documentComponentOrderedPrototypes({
      {
          prototypeA,
          {
              Patch{
                  .prototype = prototypeA,
              },
          },
      },
      {
          prototypeB,
          {
              Patch{
                  .prototype = prototypeB,
                  .subpatches =
                      {
                          Patch{
                              .prototype = prototypeC,
                          },
                      }},
          },
      },
      {
          prototypeC,
          {
              Patch{
                  .prototype = prototypeC,
              },
          },
      },
  });

  expectedPrototypes = {
      prototypeA,
      prototypeC,
      prototypeB,
  };
  XCTAssertEqual(expectedPrototypes, actualPrototypes);

  // A depends on B, B depends on C.
  actualPrototypes = ExecComposition::documentComponentOrderedPrototypes({
      {
          prototypeA,
          {
              Patch{
                  .prototype = prototypeA,
                  .subpatches =
                      {
                          Patch{
                              .prototype = prototypeB,
                          },
                      }},
          },
      },
      {
          prototypeB,
          {
              Patch{
                  .prototype = prototypeB,
                  .subpatches =
                      {
                          Patch{
                              .prototype = prototypeC,
                          },
                      }},
          },
      },
      {
          prototypeC,
          {
              Patch{
                  .prototype = prototypeC,
              },
          },
      },
  });

  expectedPrototypes = {
      prototypeC,
      prototypeB,
      prototypeA,
  };
  XCTAssertEqual(expectedPrototypes, actualPrototypes);

  // A depends on B, B depends on A. CYCLE! Should still output in order.
  actualPrototypes = ExecComposition::documentComponentOrderedPrototypes({
      {
          prototypeA,
          {
              Patch{
                  .prototype = prototypeA,
                  .subpatches =
                      {
                          Patch{
                              .prototype = prototypeB,
                          },
                      }},
          },
      },
      {prototypeB,
       {
           Patch{
               .prototype = prototypeB,
               .subpatches =
                   {
                       Patch{
                           .prototype = prototypeA,
                       },
                   }},
       }},
      {prototypeC,
       {
           Patch{
               .prototype = prototypeC,
           },
       }},
  });

  expectedPrototypes = {
      prototypeC,
      prototypeA,
      prototypeB,
  };
  XCTAssertEqual(expectedPrototypes, actualPrototypes);
}

- (void)testGraphVersion {
  const auto builtinRegistry = diamond::engine::getSharedBuiltinRegistry();

  // Empty ExecComposition starts at one.
  ExecCompositionGraphVersion lastGraphVersion = 1;
  auto execComposition = std::make_shared<ExecComposition>(builtinRegistry);
  ExecCompositionGraphVersion nextGraphVersion =
      execComposition->graphVersion();
  XCTAssertTrue(lastGraphVersion == nextGraphVersion);

  // Build a Composition
  auto rootPatch = Patch{};
  std::shared_ptr<Composition> composition = std::make_shared<Composition>();
  composition->setRootPatch(rootPatch);

  // Initial Composition to ExecComposition
  execComposition = ExecComposition::compile(composition, builtinRegistry);
  nextGraphVersion = execComposition->graphVersion();
  XCTAssertGreaterThan(nextGraphVersion, lastGraphVersion);
  lastGraphVersion = nextGraphVersion;

  // Update with Composition again
  execComposition->updateFromComposition(composition);
  nextGraphVersion = execComposition->graphVersion();
  XCTAssertGreaterThan(nextGraphVersion, lastGraphVersion);
  lastGraphVersion = nextGraphVersion;

  // Update root
  std::shared_ptr<Patch> root = std::make_shared<Patch>(rootPatch);
  execComposition->setRoot(root);
  nextGraphVersion = execComposition->graphVersion();
  XCTAssertGreaterThan(nextGraphVersion, lastGraphVersion);
  lastGraphVersion = nextGraphVersion;

  // Update document component
  std::string documentComponentPrototype =
      "com.facebook.local.documentComponent";
  ComponentAndValues documentComponent{
      Patch{
          .prototype = documentComponentPrototype,
      },
  };
  execComposition->addOrUpdateDocumentComponent(
      documentComponentPrototype, documentComponent);
  nextGraphVersion = execComposition->graphVersion();
  XCTAssertGreaterThan(nextGraphVersion, lastGraphVersion);
  lastGraphVersion = nextGraphVersion;

  // Delete document component
  execComposition->deleteDocumentComponent(documentComponentPrototype);
  nextGraphVersion = execComposition->graphVersion();
  XCTAssertGreaterThan(nextGraphVersion, lastGraphVersion);
  lastGraphVersion = nextGraphVersion;

  // Update external component
  std::string externalComponentPrototype = "com.externalComponent";
  ExternalComponent externalComponent{
      .container =
          {
              .patch =
                  Patch{
                      .prototype = externalComponentPrototype,
                  },
          },
      .directDependencies = {},
  };
  execComposition->addOrUpdateExternalComponent(
      externalComponentPrototype, externalComponent);
  nextGraphVersion = execComposition->graphVersion();
  XCTAssertGreaterThan(nextGraphVersion, lastGraphVersion);
  lastGraphVersion = nextGraphVersion;

  // Delete external component
  execComposition->deleteExternalComponent(externalComponentPrototype);
  nextGraphVersion = execComposition->graphVersion();
  XCTAssertGreaterThan(nextGraphVersion, lastGraphVersion);
  lastGraphVersion = nextGraphVersion;
}

@end
