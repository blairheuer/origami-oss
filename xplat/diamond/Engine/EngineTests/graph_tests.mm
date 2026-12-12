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

#include <vector>

#import <XCTest/XCTest.h>

#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/graph.h>
#include <diamond/foundation/unstructured.h>

using namespace diamond::engine;

@interface GraphTests : XCTestCase

@end

@implementation GraphTests

- (void)testPatchNamedInitializaten {
  const Patch patch{
      .identifier = 111,
      .name = "111",
      .subpatches = {Patch{
          .name = "subpatch",
      }}};
  XCTAssertEqual(patch.identifier, 111);
}

- (void)testModelLayerCopyConstructorFilteredLayers {
  const ModelLayer rootLayerHierarchy = ModelLayer(
      123,
      {
          // Sublayers
          ModelLayer(
              124,
              {
                  // Sublayers
                  ModelLayer(127),
              }),
          ModelLayer(125),
      },
      {
          // Masked Layers
          ModelLayer(126),
      });

  XCTAssertEqual(rootLayerHierarchy.sublayers.size(), 2);
  XCTAssertEqual(rootLayerHierarchy.maskedLayers.size(), 1);

  std::set<PatchID> excludedPatches = {126, 127};

  ModelLayer filteredLayerHierarchy =
      ModelLayer(rootLayerHierarchy, excludedPatches);

  XCTAssertEqual(filteredLayerHierarchy.identifier, 123);
  XCTAssertEqual(filteredLayerHierarchy.sublayers.size(), 2);
  XCTAssertEqual(filteredLayerHierarchy.sublayers[0].identifier, 124);
  XCTAssertEqual(filteredLayerHierarchy.sublayers[0].sublayers.size(), 0);
  XCTAssertEqual(filteredLayerHierarchy.sublayers[1].identifier, 125);
  XCTAssertEqual(filteredLayerHierarchy.sublayers[1].sublayers.size(), 0);
  XCTAssertEqual(filteredLayerHierarchy.maskedLayers.size(), 0);
}

- (void)test_PortEditorData_equality {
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

  XCTAssertTrue(original == original);

  {
    // about
    PortEditorData changed = original;
    changed.about = "changed about";
    XCTAssertTrue(original != changed);
    XCTAssertFalse(original == changed);
  }
  {
    // hidden
    PortEditorData changed = original;
    changed.hidden = true;
    XCTAssertTrue(original != changed);
    XCTAssertFalse(original == changed);
  }
  {
    // hiddenValue
    PortEditorData changed = original;
    changed.hiddenValue = true;
    XCTAssertTrue(original != changed);
    XCTAssertFalse(original == changed);
  }
  {
    // isVariant
    PortEditorData changed = original;
    changed.isVariant = true;
    XCTAssertTrue(original != changed);
    XCTAssertFalse(original == changed);
  }
  {
    // category
    PortEditorData changed = original;
    changed.category = "changed category";
    XCTAssertTrue(original != changed);
    XCTAssertFalse(original == changed);
  }
  {
    // passthroughForPortTag
    PortEditorData changed = original;
    changed.passthroughForPortTag = 1;
    XCTAssertTrue(original != changed);
    XCTAssertFalse(original == changed);
  }
  {
    // hasReference
    PortEditorData changed = original;
    changed.hasReference = true;
    XCTAssertTrue(original != changed);
    XCTAssertFalse(original == changed);
  }
  {
    // hiddenName
    PortEditorData changed = original;
    changed.hiddenName = true;
    XCTAssertTrue(original != changed);
    XCTAssertFalse(original == changed);
  }
  {
    // referencePortTag
    PortEditorData changed = original;
    changed.referencePortTag = 1;
    XCTAssertTrue(original != changed);
    XCTAssertFalse(original == changed);
  }
  {
    // globalVariableProxy
    PortEditorData changed = original;
    changed.globalVariableProxy = true;
    XCTAssertTrue(original != changed);
    XCTAssertFalse(original == changed);
  }
  {
    // virtualSublayerAutoProp
    PortEditorData changed = original;
    changed.virtualSublayerAutoProp = true;
    XCTAssertTrue(original != changed);
    XCTAssertFalse(original == changed);
  }
  {
    // doNotCopyValueAcrossDeletedConnection
    PortEditorData changed = original;
    changed.doNotCopyValueAcrossDeletedConnection = true;
    XCTAssertTrue(original != changed);
    XCTAssertFalse(original == changed);
  }
  {
    // enumOptions
    PortEditorData changed = original;
    changed.enumOptions = {"changed"};
    XCTAssertTrue(original != changed);
    XCTAssertFalse(original == changed);
  }
}

- (void)test_PortEditorData_toFromMap {
  // Version of port with falsey values.
  PortEditorData original = {
      .about = "",
      .hidden = false,
      .hiddenValue = false,
      .isVariant = false,
      .category = "",
      .passthroughForPortTag = 0,
      .hasReference = false,
      .hiddenName = false,
      .referencePortTag = 0,
      .globalVariableProxy = false,
      .virtualSublayerAutoProp = false,
      .doNotCopyValueAcrossDeletedConnection = false,
      .enumOptions = {},
  };
  Unstructured::Map map = original;
  PortEditorData fromMap = PortEditorData::fromMap(map);
  XCTAssertEqual(original, fromMap);

  // Version of port with truthy values.
  original = {
      .about = "about",
      .hidden = true,
      .hiddenValue = true,
      .isVariant = true,
      .category = "category",
      .passthroughForPortTag = 1,
      .hasReference = true,
      .hiddenName = true,
      .referencePortTag = 1,
      .globalVariableProxy = true,
      .virtualSublayerAutoProp = true,
      .doNotCopyValueAcrossDeletedConnection = true,
      .enumOptions = {"enum"},
  };
  map = original;
  fromMap = PortEditorData::fromMap(map);
  XCTAssertEqual(original, fromMap);
}

- (void)test_PatchEditorDataVariablePortCount_toFromMap {
  // Version with falsey values.
  PatchEditorDataVariablePortCount original = {
      .min = 0,
      .max = 0,
  };
  Unstructured::Map map = original;
  PatchEditorDataVariablePortCount fromMap =
      PatchEditorDataVariablePortCount::fromMap(map);
  XCTAssertEqual(original, fromMap);

  // Version with truthy values.
  original = {
      .min = 2,
      .max = 32,
  };
  map = original;
  fromMap = PatchEditorDataVariablePortCount::fromMap(map);
  XCTAssertEqual(original, fromMap);
}

- (void)test_PatchEditorDataLibraryInfo_toFromMap {
  // Version with falsey values.
  PatchEditorDataLibraryInfo original = {
      .aliases = {},
      .hotkeys = {},
      .relatedLayers = {},
      .relatedPatches = {},
      .tags = {},
      .category = "",
      .platform = "",
      .deviceType = "",
      .availableInComponentsOnly = false,
      .isDefaultVariant = false,
  };

  Unstructured::Map map = original;
  PatchEditorDataLibraryInfo fromMap = PatchEditorDataLibraryInfo::fromMap(map);
  XCTAssertEqual(original, fromMap);

  // Version with truthy values.
  original = {
      .aliases = {"alias"},
      .hotkeys = {"hotkey"},
      .relatedLayers = {"relatedLayer"},
      .relatedPatches = {"relatedPatch"},
      .tags = {"tag"},
      .category = "category",
      .platform = "platform",
      .deviceType = "deviceType",
      .availableInComponentsOnly = true,
      .isDefaultVariant = true,
  };
  map = original;
  fromMap = PatchEditorDataLibraryInfo::fromMap(map);
  XCTAssertEqual(original, fromMap);
}

@end
