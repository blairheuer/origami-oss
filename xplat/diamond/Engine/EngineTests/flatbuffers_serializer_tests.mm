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

#include <algorithm>
#include <iostream>
#include <memory>
#include <vector>

#import <XCTest/XCTest.h>

#include <PreferencesEngine/Preferences.h>
#include <diamond/core/map.h>
#include <diamond/foundation/graph.h>
#include <folly/container/F14Map.h>
#include "../Engine/resource/ResourceManager.h"
#include "../Engine/serialization/flatbuffers_serializer.h"

using namespace diamond::engine;

@interface FlatbuffersSerializerTests : XCTestCase

@end

@implementation FlatbuffersSerializerTests

- (void)testSerializeGraphWithEphemeralPatchFB {
  FlatbuffersSerializer serializer;

  Patch child = {
      .identifier = 124,
      .name = "child",
      .builtin = Builtin::LAYER,
      .prototype = "example.child",
  };

  Patch ephemeral = {
      .identifier = 125,
      .name = "ephemeral",
      .builtin = Builtin::LAYER,
      .prototype = "example.ephemeral",
      .patchIsEphemeral = true,
  };

  Patch parentWithEphemeral = {
      .identifier = 123,
      .name = "parent",
      .builtin = Builtin::LAYER,
      .prototype = "example.parent",
      .subpatches =
          {
              child,
              ephemeral,
          },
      .layerHierarchy = ModelLayer(
          123,
          {
              // Sublayers
              ModelLayer(124),
              ModelLayer(125),
          }),
  };

  ModelLayer rootLayerHierarchy = ModelLayer(222);

  Patch rootPatchWithEphemeral = {
      .identifier = 1,
      .name = "root",
      .subpatches = {parentWithEphemeral},
      .layerHierarchy = rootLayerHierarchy,
  };

  const auto resourceManager = std::make_shared<ResourceManager>(nullptr);
  const auto compositionWithEphemeral = std::make_shared<Composition>();
  compositionWithEphemeral->setRootPatch(rootPatchWithEphemeral);

  auto resultMap =
      serializer.serialize(compositionWithEphemeral, resourceManager);

  FlatbuffersSerializer deserializer;

  ErrorCode errorCode;
  std::string errorDescription;
  std::string errorTitle;
  std::string errorRecoveryURL;
  uint32_t readFileVersion;
  uint32_t readFileCompatibilityVersion;
  CompositionPtr resultComposition = nullptr;
  folly::F14FastMap<ID, Value> rootValues;
  folly::F14FastMap<ID, ResourceInfo> rootResources;

  bool ok = deserializer.deserialize(
      resultMap,
      resourceManager,
      resultComposition,
      rootValues,
      rootResources,
      readFileVersion,
      readFileCompatibilityVersion,
      errorCode,
      errorDescription,
      errorTitle,
      errorRecoveryURL);

  XCTAssertEqual(false, !ok);
  XCTAssertEqual(false, !resultComposition);

  auto resultPatch = resultComposition->rootPatch();
  XCTAssertEqual(1, resultPatch->identifier);
  XCTAssertEqual("root", resultPatch->name);
  XCTAssertEqual(1, resultPatch->subpatches.size());

  auto resultParent = resultPatch->subpatches[0];
  XCTAssertEqual(123, resultParent.identifier);
  XCTAssertEqual("parent", resultParent.name);
  XCTAssertEqual(1, resultParent.subpatches.size());

  XCTAssertEqual(123, resultParent.layerHierarchy.identifier);
  XCTAssertEqual(1, resultParent.layerHierarchy.sublayers.size());
  XCTAssertEqual(124, resultParent.layerHierarchy.sublayers[0].identifier);

  auto resultChild = resultParent.subpatches[0];
  XCTAssertEqual(124, resultChild.identifier);
  XCTAssertEqual("child", resultChild.name);
}

static diamond::engine::ComponentReference _newExternalComponentReference(
    void) {
  return diamond::engine::ComponentReference(
      diamond::engine::ComponentReference::MainUUID::generate(),
      diamond::engine::ComponentReference::SourceUUID::generate(),
      diamond::engine::ComponentReference::VersionUUID::generate(),
      "");
}

- (void)testSerializeInflateDeflateExternalComponentDependencies {
  FlatbuffersSerializer serializer;

  ExternalComponent dependency3 = {
      .container =
          {
              .patch =
                  {
                      .identifier = 1003,
                      .kind = PatchKind::COMPONENT,
                      .prototype = "com.facebook.dependency3",
                      .componentReference = _newExternalComponentReference(),
                  },
          },
  };

  ExternalComponent dependency2 = {
      .container =
          {
              .patch =
                  {
                      .identifier = 1002,
                      .kind = PatchKind::COMPONENT,
                      .prototype = "com.facebook.dependency2",
                      .componentReference = _newExternalComponentReference(),
                  },
          },
      .directDependencies =
          {
              {"com.facebook.dependency3", dependency3},
          },
  };

  ExternalComponent dependency1 = {
      .container =
          {
              .patch =
                  {
                      .identifier = 1001,
                      .kind = PatchKind::COMPONENT,
                      .prototype = "com.facebook.dependency1",
                      .componentReference = _newExternalComponentReference(),
                  },
          },
      .directDependencies =
          {
              {"com.facebook.dependency2", dependency2},
              {"com.facebook.dependency3", dependency3},
          },
  };

  ExternalComponent externalComponent = {
      .container =
          {
              .patch =
                  {
                      .identifier = 1000,
                      .kind = PatchKind::COMPONENT,
                      .prototype = "com.facebook.externalComponent",
                      .componentReference = _newExternalComponentReference(),
                  },
          },
      .directDependencies =
          {
              {"com.facebook.dependency1", dependency1},
              // Not dependency 2 just to make sure we get that recursively
              {"com.facebook.dependency3", dependency3},
          },
  };

  const auto resourceManager = std::make_shared<ResourceManager>(nullptr);
  const auto composition = std::make_shared<Composition>();
  {
    diamond::map<std::string, ExternalComponent> externalComponents;
    externalComponents["com.facebook.externalComponent"] = externalComponent;
    composition->setExternalComponents(std::move(externalComponents));
  }

  auto resultMap = serializer.serialize(composition, resourceManager);

  FlatbuffersSerializer deserializer;

  ErrorCode errorCode;
  std::string errorDescription;
  std::string errorTitle;
  std::string errorRecoveryURL;
  uint32_t readFileVersion;
  uint32_t readFileCompatibilityVersion;
  CompositionPtr resultComposition = nullptr;
  folly::F14FastMap<ID, Value> rootValues;
  folly::F14FastMap<ID, ResourceInfo> rootResources;

  bool ok = deserializer.deserialize(
      resultMap,
      resourceManager,
      resultComposition,
      rootValues,
      rootResources,
      readFileVersion,
      readFileCompatibilityVersion,
      errorCode,
      errorDescription,
      errorTitle,
      errorRecoveryURL);

  XCTAssertTrue(ok);
  XCTAssertNotEqual(resultComposition, nullptr);

  // Check external component
  auto resultExternalComponents = resultComposition->externalComponents();
  XCTAssertEqual(resultExternalComponents.size(), 1);
  auto resultExternalComponent =
      resultExternalComponents["com.facebook.externalComponent"];
  XCTAssertEqual(resultExternalComponent.container.patch.identifier, 1000);

  // Check direct dependencies recursively
  XCTAssertEqual(resultExternalComponent.directDependencies.size(), 2);
  {
    // External Component - Direct Dependency 1
    auto directDependency1 =
        resultExternalComponent.directDependencies["com.facebook.dependency1"];
    XCTAssertEqual(directDependency1.container.patch.identifier, 1001);
    XCTAssertEqual(directDependency1.directDependencies.size(), 2);
    {
      // External Component - Direct Dependency 1 - Direct Dependency 2
      auto directDependency1_2 =
          directDependency1.directDependencies["com.facebook.dependency2"];
      XCTAssertEqual(directDependency1_2.container.patch.identifier, 1002);
      XCTAssertEqual(directDependency1_2.directDependencies.size(), 1);
      {
        // External Component - Direct Dependency 1 - Direct Dependency 2 -
        // Direct Dependency 3
        auto directDependency1_2_3 =
            directDependency1_2.directDependencies["com.facebook.dependency3"];
        XCTAssertEqual(directDependency1_2_3.container.patch.identifier, 1003);
        XCTAssertTrue(directDependency1_2_3.directDependencies.empty());
      }
      // External Component - Direct Dependency 1 - Direct Dependency 3
      auto directDependency1_3 =
          directDependency1.directDependencies["com.facebook.dependency3"];
      XCTAssertEqual(directDependency1_3.container.patch.identifier, 1003);
      XCTAssertTrue(directDependency1_3.directDependencies.empty());
    }
  }
  {
    // External Component - Direct Dependency 3
    auto directDependency3 =
        resultExternalComponent.directDependencies["com.facebook.dependency3"];
    XCTAssertEqual(directDependency3.container.patch.identifier, 1003);
    XCTAssertTrue(directDependency3.directDependencies.empty());
  }
}

- (void)testSerializeInflateDeflateExternalComponentDependenciesFallback {
  FlatbuffersSerializer serializer;

  ExternalComponent dependency3 = {
      .container =
          {
              .patch =
                  {
                      .identifier = 1003,
                      .kind = PatchKind::COMPONENT,
                      .prototype = "com.facebook.dependency3",
                      // NOTE: This is intentionally broken to trigger fallback!
                      .componentReference = ComponentReference::empty(),
                  },
          },
  };

  ExternalComponent dependency2 = {
      .container =
          {
              .patch =
                  {
                      .identifier = 1002,
                      .kind = PatchKind::COMPONENT,
                      .prototype = "com.facebook.dependency2",
                      .componentReference = _newExternalComponentReference(),
                  },
          },
      .directDependencies =
          {
              {"com.facebook.dependency3", dependency3},
          },
  };

  ExternalComponent dependency1 = {
      .container =
          {
              .patch =
                  {
                      .identifier = 1001,
                      .kind = PatchKind::COMPONENT,
                      .prototype = "com.facebook.dependency1",
                      .componentReference = _newExternalComponentReference(),
                  },
          },
      .directDependencies =
          {
              {"com.facebook.dependency2", dependency2},
              {"com.facebook.dependency3", dependency3},
          },
  };

  ExternalComponent externalComponent = {
      .container =
          {
              .patch =
                  {
                      .identifier = 1000,
                      .kind = PatchKind::COMPONENT,
                      .prototype = "com.facebook.externalComponent",
                      .componentReference = _newExternalComponentReference(),
                  },
          },
      .directDependencies =
          {
              {"com.facebook.dependency1", dependency1},
              // Not dependency 2 just to make sure we get that recursively
              {"com.facebook.dependency3", dependency3},
          },
  };

  const auto resourceManager = std::make_shared<ResourceManager>(nullptr);
  const auto composition = std::make_shared<Composition>();
  {
    diamond::map<std::string, ExternalComponent> externalComponents;
    externalComponents["com.facebook.externalComponent"] = externalComponent;
    composition->setExternalComponents(std::move(externalComponents));
  }

  auto resultMap = serializer.serialize(composition, resourceManager);

  FlatbuffersSerializer deserializer;

  ErrorCode errorCode;
  std::string errorDescription;
  std::string errorTitle;
  std::string errorRecoveryURL;
  uint32_t readFileVersion;
  uint32_t readFileCompatibilityVersion;
  CompositionPtr resultComposition = nullptr;
  folly::F14FastMap<ID, Value> rootValues;
  folly::F14FastMap<ID, ResourceInfo> rootResources;

  bool ok = deserializer.deserialize(
      resultMap,
      resourceManager,
      resultComposition,
      rootValues,
      rootResources,
      readFileVersion,
      readFileCompatibilityVersion,
      errorCode,
      errorDescription,
      errorTitle,
      errorRecoveryURL);

  XCTAssertTrue(ok);
  XCTAssertNotEqual(resultComposition, nullptr);

  // Check external component
  auto resultExternalComponents = resultComposition->externalComponents();
  XCTAssertEqual(resultExternalComponents.size(), 1);
  auto resultExternalComponent =
      resultExternalComponents["com.facebook.externalComponent"];
  XCTAssertEqual(resultExternalComponent.container.patch.identifier, 1000);

  // Check direct dependencies recursively
  XCTAssertEqual(resultExternalComponent.directDependencies.size(), 2);
  {
    // External Component - Direct Dependency 1
    auto directDependency1 =
        resultExternalComponent.directDependencies["com.facebook.dependency1"];
    XCTAssertEqual(directDependency1.container.patch.identifier, 1001);
    XCTAssertEqual(directDependency1.directDependencies.size(), 2);
    {
      // External Component - Direct Dependency 1 - Direct Dependency 2
      auto directDependency1_2 =
          directDependency1.directDependencies["com.facebook.dependency2"];
      XCTAssertEqual(directDependency1_2.container.patch.identifier, 1002);
      XCTAssertEqual(directDependency1_2.directDependencies.size(), 1);
      {
        // External Component - Direct Dependency 1 - Direct Dependency 2 -
        // Direct Dependency 3
        auto directDependency1_2_3 =
            directDependency1_2.directDependencies["com.facebook.dependency3"];
        XCTAssertEqual(directDependency1_2_3.container.patch.identifier, 1003);
        XCTAssertTrue(directDependency1_2_3.directDependencies.empty());
      }
      // External Component - Direct Dependency 1 - Direct Dependency 3
      auto directDependency1_3 =
          directDependency1.directDependencies["com.facebook.dependency3"];
      XCTAssertEqual(directDependency1_3.container.patch.identifier, 1003);
      XCTAssertTrue(directDependency1_3.directDependencies.empty());
    }
  }
  {
    // External Component - Direct Dependency 3
    auto directDependency3 =
        resultExternalComponent.directDependencies["com.facebook.dependency3"];
    XCTAssertEqual(directDependency3.container.patch.identifier, 1003);
    XCTAssertTrue(directDependency3.directDependencies.empty());
  }
}

@end
