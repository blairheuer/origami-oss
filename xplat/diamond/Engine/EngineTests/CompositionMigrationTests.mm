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

#include <Engine/composition/composition.h>
#include <Engine/composition/migration/CompositionMigrationBuiltinLibraryVersion.h>
#include <Engine/composition/migration/CompositionMigrationComponentReference.h>
#include <Engine/core/builtins.h>
#include <PreferencesEngine/Preferences.h>
#include <diamond/foundation/builtin_to_prototype.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/type_info_helpers.h>
#include <folly/MapUtil.h>

using namespace diamond::engine;

namespace diamond::engine {
class CompositionMigrationBuiltinLibraryVersionTest {
 public:
  static bool shouldLookForLibraryPatchForPatch(const Patch& patch) {
    return CompositionMigrationBuiltinLibraryVersion::
        _shouldLookForLibraryPatchForPatch(patch);
  }

  static const Patch* libraryPatchForPatch(
      const Patch& patch,
      const folly::F14FastMap<Builtin, std::vector<Patch>>&
          builtinToPatchesMap) {
    return CompositionMigrationBuiltinLibraryVersion::_libraryPatchForPatch(
        patch, builtinToPatchesMap);
  }

  static void migrateEditorDataToLibraryEditorData(
      Unstructured::Map& editorData,
      const Unstructured::Map& libraryEditorData) {
    CompositionMigrationBuiltinLibraryVersion::
        _migrateEditorDataToLibraryEditorData(editorData, libraryEditorData);
  }

  static void migratePortsToLibraryPorts(
      Array<Port>& oldPorts,
      const Array<Port>& newPorts,
      const bool allowUntaggedPorts,
      const bool treatAllPortsAsUntagged) {
    CompositionMigrationBuiltinLibraryVersion::_migratePortsToLibraryPorts(
        oldPorts, newPorts, allowUntaggedPorts, treatAllPortsAsUntagged);
  }
};
} // namespace diamond::engine

@interface CompositionMigrationTests : XCTestCase
@end

@implementation CompositionMigrationTests

- (void)
    test_CompositionMigrationBuiltinLibraryVersion_libraryBuiltinsUnchanged {
  // Force this migration to on before starting.
  const bool xplatMigrateBuiltins = preferences::xplatMigrateBuiltins();
  preferences::setXplatMigrateBuiltins(true);

  const auto registry = getSharedBuiltinRegistry();
  if (registry == nullptr) {
    XCTFail(@"Unable to get shared builtin registry to test builtins.");
    return;
  }

  const auto& prototypePatches = registry->prototypePatches();
  if (prototypePatches.empty()) {
    XCTFail(@"Shared builtin registry returned zero builtins to test.");
    return;
  }

  for (const auto& prototypePatch : prototypePatches) {
    auto composition = std::make_shared<Composition>();
    composition->setRootPatch(
        Patch{
            .identifier = 0,
            .subpatches =
                {
                    prototypePatch,
                },
        });

    const bool migrated =
        CompositionMigrationBuiltinLibraryVersion::migrate(composition);
    XCTAssertFalse(migrated, @"Should not return that patch was modified.");

    XCTAssertEqual(
        composition->rootPatch()->subpatches[0],
        prototypePatch,
        @"Patch should not be changed after migration.");
  }

  // Restore preference to whatever it was set to before test.
  preferences::setXplatMigrateBuiltins(xplatMigrateBuiltins);
}

/// Tests that certain patches are skipped and not tested for migration.
- (void)test_CompositionMigrationBuiltinLibraryVersion_knowsWhichToSkip {
  const auto& builtins = EnumValuesBuiltin();
  for (const auto builtin : builtins) {
    const Patch patch = {
        .builtin = builtin,
        .prototype = builtinToPrototype(builtin),
    };

    bool expected;
    switch (builtin) {
      case Builtin::SPLITTER:
      case Builtin::COMBINER:
      case Builtin::COMBINER_BASIC:
      case Builtin::VARIABLE_BROADCASTER:
      case Builtin::VARIABLE_RECEIVER:
      case Builtin::INVALID_VARIANTS:
      case Builtin::IGNORED_VARIANTS:
        expected = false;
        break;
      default:
        expected = true;
        break;
    }

    XCTAssertEqual(
        expected,
        CompositionMigrationBuiltinLibraryVersionTest::
            shouldLookForLibraryPatchForPatch(patch));
  }
}

/// Tests that all builtins find themselves when looking for patch to upgrade
/// to. Just testing the obvious tautalogical case here.
- (void)test_CompositionMigrationBuiltinLibraryVersion_libraryPatchFindsItself {
  const auto registry = getSharedBuiltinRegistry();
  if (registry == nullptr) {
    XCTFail(@"Unable to get shared builtin registry to test builtins.");
    return;
  }

  const auto& prototypePatches = registry->prototypePatches();
  if (prototypePatches.empty()) {
    XCTFail(@"Shared builtin registry returned zero builtins to test.");
    return;
  }

  const auto builtinToPatchesMap = registry->prototypePatchesByBuiltin();

  for (const auto& prototypePatch : prototypePatches) {
    // Do not test any patches that we won't migrate.
    if (!CompositionMigrationBuiltinLibraryVersionTest::
            shouldLookForLibraryPatchForPatch(prototypePatch)) {
      continue;
    }

    if (const auto* const patch =
            CompositionMigrationBuiltinLibraryVersionTest::libraryPatchForPatch(
                prototypePatch, builtinToPatchesMap)) {
      XCTAssertEqual(patch->builtin, prototypePatch.builtin);
    } else {
      XCTFail(@"Failed to find library patch for existing patch.");
    }
  }
}

/// Tests specific migrations that are special cased.
- (void)test_CompositionMigrationBuiltinLibraryVersion_specificMigrations {
  const auto registry = getSharedBuiltinRegistry();
  if (registry == nullptr) {
    XCTFail(@"Unable to get shared builtin registry to test builtins.");
    return;
  }

  const auto builtinToPatchesMap = registry->prototypePatchesByBuiltin();
  const Patch* (^lookup)(const Patch&) = ^(const Patch& patch) {
    const auto* const result =
        CompositionMigrationBuiltinLibraryVersionTest::libraryPatchForPatch(
            patch, builtinToPatchesMap);
    XCTAssertNotEqual(result, nullptr);
    return result;
  };

  {
    // COMMENT patch that has a SPLITTER builtin set on it.
    Patch patch = registry->builtin(Builtin::COMMENT)->patches().front();
    patch.builtin = Builtin::SPLITTER;
    if (const auto* const result = lookup(patch)) {
      XCTAssertEqual(result->builtin, Builtin::COMMENT);
      XCTAssertEqual(result->prototype, "builtin.comment");
    }
  }

  {
    // TOUCHES patch that has a TRACKPAD prototype set on it.
    Patch patch = registry->builtin(Builtin::TOUCHES)->patches().front();
    patch.prototype = "builtin.trackpad";
    if (const auto* const result = lookup(patch)) {
      XCTAssertEqual(result->builtin, Builtin::TOUCHES);
      XCTAssertEqual(result->prototype, "builtin.touches");
    }
  }

  {
    // IMAGE_LAYER patch that has a different prototype set on it.
    Patch patch = registry->builtin(Builtin::IMAGE_LAYER)->patches().front();
    patch.prototype = "builtin.image";
    if (const auto* const result = lookup(patch)) {
      XCTAssertEqual(result->builtin, Builtin::IMAGE_LAYER);
      XCTAssertEqual(result->prototype, "builtin.layer.image");
    }
  }

  {
    // Basic LAYER patch that has a deprecated prototype set on it.
    Patch patch = registry->builtin(Builtin::LAYER)->patches().front();
    patch.prototype = "builtin.layer.yoga";
    if (const auto* const result = lookup(patch)) {
      XCTAssertEqual(result->builtin, Builtin::LAYER);
      XCTAssertEqual(result->prototype, "builtin.layer.layer");
    }
  }

  {
    // STOPWATCH patch that has a deprecated prototype set on it.
    Patch patch = registry->builtin(Builtin::STOPWATCH)->patches().front();
    patch.prototype = "origami.stopwatch";
    if (const auto* const result = lookup(patch)) {
      XCTAssertEqual(result->builtin, Builtin::STOPWATCH);
      XCTAssertEqual(result->prototype, "builtin.stopwatch");
    }
  }

  {
    // MAKE_VEC2 patch that has old port types.
    Patch patch = registry->builtin(Builtin::MAKE_VEC2)->patches().front();
    {
      // Type::FLOAT
      std::vector<Port> outputs{patch.outputs.begin(), patch.outputs.end()};
      outputs.front().typeInfo = TypeInfo{Type::FLOAT};
      patch.outputs = std::move(outputs);
      XCTAssertEqual(typeInfoForPatch(patch).type, Type::FLOAT);
      if (const auto* const result = lookup(patch)) {
        XCTAssertEqual(result->builtin, Builtin::MAKE_VEC2);
        XCTAssertEqual(result->prototype, "builtin.point");
        XCTAssertEqual(typeInfoForPatch(*result).type, Type::DIMENSION_VEC2);
      }
    }
    {
      // Type::VEC2
      std::vector<Port> outputs{patch.outputs.begin(), patch.outputs.end()};
      outputs.front().typeInfo = TypeInfo{Type::VEC2};
      patch.outputs = std::move(outputs);
      XCTAssertEqual(typeInfoForPatch(patch).type, Type::VEC2);
      if (const auto* const result = lookup(patch)) {
        XCTAssertEqual(result->builtin, Builtin::MAKE_VEC2);
        XCTAssertEqual(result->prototype, "builtin.point");
        XCTAssertEqual(typeInfoForPatch(*result).type, Type::DIMENSION_VEC2);
      }
    }
  }

  {
    // GET_VEC2 patch that has old port types.
    Patch patch = registry->builtin(Builtin::GET_VEC2)->patches().front();
    {
      // Type::FLOAT
      std::vector<Port> inputs{patch.inputs.begin(), patch.inputs.end()};
      inputs.front().typeInfo = TypeInfo{Type::FLOAT};
      patch.inputs = std::move(inputs);
      XCTAssertEqual(typeInfoForPatch(patch).type, Type::FLOAT);
      if (const auto* const result = lookup(patch)) {
        XCTAssertEqual(result->builtin, Builtin::GET_VEC2);
        XCTAssertEqual(result->prototype, "builtin.getPoint");
        XCTAssertEqual(typeInfoForPatch(*result).type, Type::DIMENSION_VEC2);
      }
    }
    {
      // Type::VEC2
      std::vector<Port> inputs{patch.inputs.begin(), patch.inputs.end()};
      inputs.front().typeInfo = TypeInfo{Type::VEC2};
      patch.inputs = std::move(inputs);
      XCTAssertEqual(typeInfoForPatch(patch).type, Type::VEC2);
      if (const auto* const result = lookup(patch)) {
        XCTAssertEqual(result->builtin, Builtin::GET_VEC2);
        XCTAssertEqual(result->prototype, "builtin.getPoint");
        XCTAssertEqual(typeInfoForPatch(*result).type, Type::DIMENSION_VEC2);
      }
    }
  }
}

/// Adds an extra key/value pair to the map so that we can test that it
/// does not get removed by the migration.
static Unstructured::Map withExtra(Unstructured::Map map) {
  map["foo"] = "bar";
  return map;
}

- (void)test_CompositionMigrationBuiltinLibraryVersion_editorData {
  {
    // Variable input count
    Unstructured::Map editorData;
    Unstructured::Map libraryEditorData = PatchEditorData{
        .variableInputCount =
            PatchEditorDataVariablePortCount{
                .min = 2,
                .max = 32,
            },
    };

    // Populated with different min
    editorData = withExtra(
        PatchEditorData{
            .variableInputCount =
                PatchEditorDataVariablePortCount{
                    .min = 1,
                    .max = 32,
                },
        });
    CompositionMigrationBuiltinLibraryVersionTest::
        migrateEditorDataToLibraryEditorData(editorData, libraryEditorData);
    XCTAssertEqual(editorData, withExtra(libraryEditorData));

    // Populated with different max
    editorData = withExtra(
        PatchEditorData{
            .variableInputCount =
                PatchEditorDataVariablePortCount{
                    .min = 2,
                    .max = 100,
                },
        });
    CompositionMigrationBuiltinLibraryVersionTest::
        migrateEditorDataToLibraryEditorData(editorData, libraryEditorData);
    XCTAssertEqual(editorData, withExtra(libraryEditorData));

    // Not populated
    editorData = withExtra(PatchEditorData{});
    CompositionMigrationBuiltinLibraryVersionTest::
        migrateEditorDataToLibraryEditorData(editorData, libraryEditorData);
    XCTAssertEqual(editorData, withExtra(libraryEditorData));

    // Library empty, patch populated
    libraryEditorData = PatchEditorData{};
    editorData = withExtra(
        PatchEditorData{
            .variableInputCount =
                PatchEditorDataVariablePortCount{
                    .min = 1,
                    .max = 32,
                },
        });
    CompositionMigrationBuiltinLibraryVersionTest::
        migrateEditorDataToLibraryEditorData(editorData, libraryEditorData);
    XCTAssertEqual(editorData, withExtra(libraryEditorData));
  }

  {
    // Variable output count
    Unstructured::Map editorData;
    Unstructured::Map libraryEditorData = PatchEditorData{
        .variableOutputCount =
            PatchEditorDataVariablePortCount{
                .min = 2,
                .max = 32,
            },
    };

    // Populated with different min
    editorData = withExtra(
        PatchEditorData{
            .variableOutputCount =
                PatchEditorDataVariablePortCount{
                    .min = 1,
                    .max = 32,
                },
        });
    CompositionMigrationBuiltinLibraryVersionTest::
        migrateEditorDataToLibraryEditorData(editorData, libraryEditorData);
    XCTAssertEqual(editorData, withExtra(libraryEditorData));

    // Populated with different max
    editorData = withExtra(
        PatchEditorData{
            .variableOutputCount =
                PatchEditorDataVariablePortCount{
                    .min = 2,
                    .max = 100,
                },
        });
    CompositionMigrationBuiltinLibraryVersionTest::
        migrateEditorDataToLibraryEditorData(editorData, libraryEditorData);
    XCTAssertEqual(editorData, withExtra(libraryEditorData));

    // Not populated
    editorData = withExtra(PatchEditorData{});
    CompositionMigrationBuiltinLibraryVersionTest::
        migrateEditorDataToLibraryEditorData(editorData, libraryEditorData);
    XCTAssertEqual(editorData, withExtra(libraryEditorData));

    // Library empty, patch populated
    libraryEditorData = PatchEditorData{};
    editorData = withExtra(
        PatchEditorData{
            .variableOutputCount =
                PatchEditorDataVariablePortCount{
                    .min = 1,
                    .max = 32,
                },
        });
    CompositionMigrationBuiltinLibraryVersionTest::
        migrateEditorDataToLibraryEditorData(editorData, libraryEditorData);
    XCTAssertEqual(editorData, withExtra(libraryEditorData));
  }

  {
    // Javascript API Version
    Unstructured::Map editorData;
    Unstructured::Map libraryEditorData = PatchEditorData{
        .javascriptAPIVersion = 2,
    };

    // Populated with different value
    editorData = withExtra(
        PatchEditorData{
            .javascriptAPIVersion = 1,
        });
    CompositionMigrationBuiltinLibraryVersionTest::
        migrateEditorDataToLibraryEditorData(editorData, libraryEditorData);
    XCTAssertEqual(editorData, withExtra(libraryEditorData));

    // Not populated
    editorData = withExtra(PatchEditorData{});
    CompositionMigrationBuiltinLibraryVersionTest::
        migrateEditorDataToLibraryEditorData(editorData, libraryEditorData);
    XCTAssertEqual(editorData, withExtra(libraryEditorData));

    // Library is empty, patch is populated
    libraryEditorData = PatchEditorData{};
    editorData = withExtra(
        PatchEditorData{
            .javascriptAPIVersion = 1,
        });
    CompositionMigrationBuiltinLibraryVersionTest::
        migrateEditorDataToLibraryEditorData(editorData, libraryEditorData);
    XCTAssertEqual(editorData, withExtra(libraryEditorData));
  }

  {
    // Variable scope
    Unstructured::Map editorData;
    Unstructured::Map libraryEditorData = PatchEditorData{
        .variableScope = PatchEditorDataVariableScope::Global,
    };

    // Populated with different value
    editorData = withExtra(
        PatchEditorData{
            .variableScope = PatchEditorDataVariableScope::Local,
        });
    CompositionMigrationBuiltinLibraryVersionTest::
        migrateEditorDataToLibraryEditorData(editorData, libraryEditorData);
    XCTAssertEqual(editorData, withExtra(libraryEditorData));

    // Not populated
    editorData = withExtra(PatchEditorData{});
    CompositionMigrationBuiltinLibraryVersionTest::
        migrateEditorDataToLibraryEditorData(editorData, libraryEditorData);
    XCTAssertEqual(editorData, withExtra(libraryEditorData));

    // Library is default, patch is different
    libraryEditorData = PatchEditorData{
        .variableScope = PatchEditorDataVariableScope::Local,
    };
    editorData = withExtra(
        PatchEditorData{
            .variableScope = PatchEditorDataVariableScope::Global,
        });
    CompositionMigrationBuiltinLibraryVersionTest::
        migrateEditorDataToLibraryEditorData(editorData, libraryEditorData);
    XCTAssertEqual(editorData, withExtra(libraryEditorData));
  }
}

- (void)test_CompositionMigrationBuiltinLibraryVersion_ports {
  const PortID aOldID = 1001;
  const PortID bOldID = 1002;
  const PortID cOldID = 1003;
  const PortID dOldID = 1004;
  const PortID eOldID = 1005;
  const PortID fOldID = 1006;

  const PortID aNewID = 2001;
  const PortID bNewID = 2002;
  const PortID cNewID = 2003;

  {
    // Newly added port after existing.
    Array<Port> oldPorts = {
        Port{
            .name = "A",
            .tag = 1,
            .identifier = aOldID,
        },
    };
    const Array<Port> newPorts = {
        Port{
            .name = "A",
            .tag = 1,
            .identifier = aNewID,
        },
        Port{
            .name = "B",
            .tag = 2,
            .identifier = bNewID,
        },
    };
    const Array<Port> expectedPorts = {
        Port{
            .name = "A",
            .tag = 1,
            .identifier = aOldID,
        },
        Port{
            .name = "B",
            .tag = 2,
            .identifier = bNewID,
        },
    };
    CompositionMigrationBuiltinLibraryVersionTest::migratePortsToLibraryPorts(
        oldPorts, newPorts, false, false);
    XCTAssertEqual(oldPorts, expectedPorts, @"Should have added new port.");
  }
  {
    // New port before existing.
    Array<Port> oldPorts = {
        Port{
            .name = "B",
            .tag = 2,
            .identifier = bOldID,
        },
    };
    const Array<Port> newPorts = {
        Port{
            .name = "A",
            .tag = 1,
            .identifier = aNewID,
        },
        Port{
            .name = "B",
            .tag = 2,
            .identifier = bNewID,
        },
    };
    const Array<Port> expectedPorts = {
        Port{
            .name = "A",
            .tag = 1,
            .identifier = aNewID,
        },
        Port{
            .name = "B",
            .tag = 2,
            .identifier = bOldID,
        },
    };
    CompositionMigrationBuiltinLibraryVersionTest::migratePortsToLibraryPorts(
        oldPorts, newPorts, false, false);
    XCTAssertEqual(oldPorts, expectedPorts, @"Should have added new port.");
  }
  {
    // Removed port at back of ports.
    Array<Port> oldPorts = {
        Port{
            .name = "A",
            .tag = 1,
            .identifier = aOldID,
        },
        Port{
            .name = "B",
            .tag = 2,
            .identifier = bOldID,
        },
    };
    const Array<Port> newPorts = {
        Port{
            .name = "A",
            .tag = 1,
            .identifier = aNewID,
        },
        // Removed last port
    };
    const Array<Port> expectedPorts = {
        Port{
            .name = "A",
            .tag = 1,
            .identifier = aOldID,
        },
    };
    CompositionMigrationBuiltinLibraryVersionTest::migratePortsToLibraryPorts(
        oldPorts, newPorts, false, false);
    XCTAssertEqual(
        oldPorts,
        expectedPorts,
        @"Should have removed old port at back of ports.");
  }
  {
    // Remove port at front of ports.
    Array<Port> oldPorts = {
        Port{
            .name = "A",
            .tag = 1,
            .identifier = aOldID,
        },
        Port{
            .name = "B",
            .tag = 2,
            .identifier = bOldID,
        },
    };
    const Array<Port> newPorts = {
        Port{
            .name = "B",
            .tag = 2,
            .identifier = bNewID,
        },
    };
    const Array<Port> expectedPorts = {
        Port{
            .name = "B",
            .tag = 2,
            .identifier = bOldID,
        },
    };
    CompositionMigrationBuiltinLibraryVersionTest::migratePortsToLibraryPorts(
        oldPorts, newPorts, false, false);
    XCTAssertEqual(
        oldPorts,
        expectedPorts,
        @"Should have removed old port at front of ports.");
  }
  {
    // Change type of port
    Array<Port> oldPorts = {
        Port{
            .name = "A",
            .tag = 1,
            .typeInfo = {Type::FLOAT},
            .identifier = aOldID,
        },
        Port{
            .name = "B",
            .tag = 2,
            .identifier = bOldID,
        },
    };
    const Array<Port> newPorts = {
        Port{
            .name = "A",
            .tag = 1,
            // Only changed type
            .typeInfo = {Type::INTEGER},
            .identifier = aNewID,
        },
        Port{
            .name = "B",
            .tag = 2,
            .identifier = bNewID,
        },
    };
    const Array<Port> expectedPorts = {
        Port{
            .name = "A",
            .tag = 1,
            .typeInfo = {Type::INTEGER},
            .identifier = aOldID,
        },
        Port{
            .name = "B",
            .tag = 2,
            .identifier = bOldID,
        },
    };
    CompositionMigrationBuiltinLibraryVersionTest::migratePortsToLibraryPorts(
        oldPorts, newPorts, false, false);
    XCTAssertEqual(
        oldPorts, expectedPorts, @"Should have updated port with new type.");
  }
  {
    // Changed name along with type.
    Array<Port> oldPorts = {
        Port{
            .name = "A",
            .tag = 1,
            .typeInfo = {Type::FLOAT},
            .identifier = aOldID,
        },
        Port{
            .name = "B",
            .tag = 2,
            .identifier = bOldID,
        },
    };
    const Array<Port> newPorts = {
        Port{
            .name = "C",
            .tag = 1,
            .typeInfo = {Type::INTEGER},
            .identifier = aNewID,
        },
        Port{
            .name = "B",
            .tag = 2,
            .identifier = bNewID,
        },
    };
    const Array<Port> expectedPorts = {
        Port{
            .name = "C",
            .tag = 1,
            .typeInfo = {Type::INTEGER},
            .identifier = aOldID,
        },
        Port{
            .name = "B",
            .tag = 2,
            .identifier = bOldID,
        },
    };
    CompositionMigrationBuiltinLibraryVersionTest::migratePortsToLibraryPorts(
        oldPorts, newPorts, false, false);
    XCTAssertEqual(
        oldPorts,
        expectedPorts,
        @"Should have updated renamed port with new type.");
  }
  {
    Array<Port> oldPorts = {
        Port{
            .name = "A",
            .tag = 1,
            .typeInfo = {Type::FLOAT},
            .identifier = aOldID,
        },
        Port{
            .name = "B",
            .tag = 2,
            .identifier = bOldID,
        },
    };
    const Array<Port> newPorts = {
        Port{
            .name = "A",
            // Changed tag along with type.
            .tag = 3,
            .typeInfo = {Type::INTEGER},
            .identifier = aNewID,
        },
        Port{
            .name = "B",
            .tag = 2,
            .identifier = bNewID,
        },
    };
    const Array<Port> expectedPorts = {
        Port{
            .name = "A",
            .tag = 3,
            .typeInfo = {Type::INTEGER},
            .identifier = aOldID,
        },
        Port{
            .name = "B",
            .tag = 2,
            .identifier = bOldID,
        },
    };
    CompositionMigrationBuiltinLibraryVersionTest::migratePortsToLibraryPorts(
        oldPorts, newPorts, false, false);
    XCTAssertEqual(
        oldPorts,
        expectedPorts,
        @"Should have updated retagged port with new type.");
  }
  {
    // Changed first port with variable untagged ports
    Array<Port> oldPorts = {
        Port{
            .name = "A",
            .tag = 1,
            .typeInfo = {Type::FLOAT},
            .identifier = aOldID,
        },
        // 5 variable ports
        Port{
            .tag = 0,
            .identifier = bOldID,
        },
        Port{
            .tag = 0,
            .identifier = cOldID,
        },
        Port{
            .tag = 0,
            .identifier = dOldID,
        },
        Port{
            .tag = 0,
            .identifier = eOldID,
        },
        Port{
            .tag = 0,
            .identifier = fOldID,
        },
    };
    Array<Port> newPorts = {
        Port{
            .name = "A",
            .tag = 1,
            .typeInfo = {Type::INTEGER},
            .identifier = aNewID,
        },
        // 2 variable ports
        Port{
            .tag = 0,
            .identifier = bNewID,
        },
        Port{
            .tag = 0,
            .identifier = cNewID,
        },
    };
    const Array<Port> expectedPorts = {
        Port{
            .name = "A",
            .tag = 1,
            // Type info updated
            .typeInfo = {Type::INTEGER},
            .identifier = aOldID,
        },
        // Stil 5 variable ports
        Port{
            .tag = 0,
            .identifier = bOldID,
        },
        Port{
            .tag = 0,
            .identifier = cOldID,
        },
        Port{
            .tag = 0,
            .identifier = dOldID,
        },
        Port{
            .tag = 0,
            .identifier = eOldID,
        },
        Port{
            .tag = 0,
            .identifier = fOldID,
        },
    };
    const bool allowUntaggedPorts = true;
    CompositionMigrationBuiltinLibraryVersionTest::migratePortsToLibraryPorts(
        oldPorts, newPorts, allowUntaggedPorts, false);
    XCTAssertEqual(
        oldPorts,
        expectedPorts,
        @"Should have updated type on port and kept untagged ports.");
  }
  {
    // Virtual sublayer auto-props left at end
    Array<Port> oldPorts = {
        Port{
            .name = "A",
            .tag = 1,
            .identifier = aOldID,
        },
        // Virtual sublayer auto-prop ports
        Port{
            .tag = 2,
            .identifier = bOldID,
            .editorData =
                PortEditorData{
                    .virtualSublayerAutoProp = true,
                },
        },
        Port{
            .tag = 3,
            .identifier = cOldID,
            .editorData =
                PortEditorData{
                    .virtualSublayerAutoProp = true,
                },
        },
    };
    Array<Port> newPorts = {
        Port{
            .name = "A",
            .tag = 1,
            .identifier = aNewID,
        },
    };
    const Array<Port> expectedPorts = {
        Port{
            .name = "A",
            .tag = 1,
            .identifier = aOldID,
        },
        Port{
            .tag = 2,
            .identifier = bOldID,
            .editorData =
                PortEditorData{
                    .virtualSublayerAutoProp = true,
                },
        },
        Port{
            .tag = 3,
            .identifier = cOldID,
            .editorData =
                PortEditorData{
                    .virtualSublayerAutoProp = true,
                },
        },
    };
    CompositionMigrationBuiltinLibraryVersionTest::migratePortsToLibraryPorts(
        oldPorts, newPorts, false, false);
    XCTAssertEqual(
        oldPorts,
        expectedPorts,
        @"Should have left virtual sublayer auto-prop ports at end.");
  }
  {
    // Treat all ports as untagged (special case for really old versions of the
    // Option Switch patch that had tags on the variable inputs).
    Array<Port> oldPorts = {
        // 5 variable, but tagged ports
        Port{
            .tag = 1,
            .identifier = aOldID,
        },
        Port{
            .tag = 2,
            .identifier = bOldID,
        },
        Port{
            .tag = 3,
            .identifier = cOldID,
        },
        Port{
            .tag = 4,
            .identifier = dOldID,
        },
        Port{
            .tag = 5,
            .identifier = eOldID,
        },
    };
    Array<Port> newPorts = {
        Port{
            .tag = 0,
            .identifier = aNewID,
        },
        Port{
            .tag = 0,
            .identifier = bNewID,
        },
    };
    const Array<Port> expectedPorts = {
        // Still 5 variable, but tagged ports
        Port{
            .tag = 1,
            .identifier = aOldID,
        },
        Port{
            .tag = 2,
            .identifier = bOldID,
        },
        Port{
            .tag = 3,
            .identifier = cOldID,
        },
        Port{
            .tag = 4,
            .identifier = dOldID,
        },
        Port{
            .tag = 5,
            .identifier = eOldID,
        },
    };
    const bool allowUntaggedPorts = true;
    const bool treatAllPortsAsUntagged = true;
    CompositionMigrationBuiltinLibraryVersionTest::migratePortsToLibraryPorts(
        oldPorts, newPorts, allowUntaggedPorts, treatAllPortsAsUntagged);
    XCTAssertEqual(
        oldPorts,
        expectedPorts,
        @"Should have updated type on port and kept untagged ports.");
  }
}

- (void)test_CompositionMigrationComponentReference {
  // Force this migration to on before starting.
  const bool xplatMigrateComponentReference =
      preferences::xplatMigrateComponentReference();
  preferences::setXplatMigrateComponentReference(true);

  auto composition = std::make_shared<Composition>();

  // Document Component 1
  const std::string documentComponent1_prototype = "com.local.ONE";
  ComponentAndValues documentComponent1 = {
      .patch =
          Patch{
              .prototype = documentComponent1_prototype,
          },
  };

  // Document Component 2 with instance of Document Component 1
  const std::string documentComponent2_prototype = "com.local.TWO";
  ComponentAndValues documentComponent2 = {
      .patch =
          Patch{
              .prototype = documentComponent2_prototype,
              .subpatches =
                  {
                      Patch{
                          .identifier = 2001,
                          .prototype = documentComponent1_prototype,
                      },
                  },
          },
  };

  composition->setDocumentComponents({
      {documentComponent1_prototype, documentComponent1},
      {documentComponent2_prototype, documentComponent2},
  });

  // External Component 1, has two versions of it.
  const std::string externalComponent1_prototype = "com.blair.ONE";
  ExternalComponent externalComponent1A = {
      .container =
          {
              .patch{
                  .prototype = externalComponent1_prototype,
                  .subpatches =
                      {
                          Patch{
                              .builtin = Builtin::SPLITTER,
                          },
                      },
              },
          },
  };
  ExternalComponent externalComponent1B = {
      .container =
          {
              .patch{
                  .prototype = externalComponent1_prototype,
                  .subpatches =
                      {
                          Patch{
                              .builtin = Builtin::ADDITION,
                          },
                      },
              },
          },
  };

  // External Component 2 with External Component 1A
  const std::string externalComponent2_prototype = "com.blair.TWO";
  ExternalComponent externalComponent2 = {
      .container =
          {
              .patch{
                  .prototype = externalComponent2_prototype,
                  .subpatches =
                      {
                          Patch{
                              .builtin = Builtin::SPLITTER,
                          },
                          Patch{
                              .prototype = externalComponent1_prototype,
                          },
                      },
              },
          },
      .directDependencies =
          {
              {externalComponent1_prototype, externalComponent1A},
          },
  };

  // External Component 3, with External Component 2 and External Component 1B
  const std::string externalComponent3_prototype = "com.blair.THREE";
  ExternalComponent externalComponent3 = {
      .container =
          {
              .patch{
                  .prototype = externalComponent3_prototype,
                  .subpatches =
                      {
                          Patch{
                              .builtin = Builtin::SPLITTER,
                          },
                          Patch{
                              .prototype = externalComponent1_prototype,
                          },
                          Patch{
                              .prototype = externalComponent2_prototype,
                          },
                      },
              },
          },
      .directDependencies =
          {
              {externalComponent1_prototype, externalComponent1B},
              {externalComponent2_prototype, externalComponent2},
          },
  };
  composition->setExternalComponents({
      {externalComponent1_prototype, externalComponent1A},
      {externalComponent3_prototype, externalComponent3},
  });

  // Root with copies of document components and external components.
  composition->setRootPatch(
      Patch{
          .subpatches =
              {
                  Patch{
                      .prototype = documentComponent1_prototype,
                  },
                  Patch{
                      .prototype = documentComponent2_prototype,
                  },
                  Patch{
                      .prototype = externalComponent1_prototype,
                  },
                  Patch{
                      .prototype = externalComponent3_prototype,
                  },
              },
      });

  bool migrated = CompositionMigrationComponentReference::migrate(composition);
  XCTAssertTrue(migrated);

  const auto& migratedRoot = composition->rootPatch();
  const auto& migratedDocumentComponents = composition->documentComponents();
  const auto& migratedExternalComponents = composition->externalComponents();

  auto* const migratedDocumentComponent1 =
      folly::get_ptr(migratedDocumentComponents, documentComponent1_prototype);
  if (migratedDocumentComponent1) {
    XCTAssertTrue(migratedDocumentComponent1->patch.componentReference
                      .isDocumentComponentMain());
    XCTAssertTrue(
        migratedRoot->subpatches.front()
            .componentReference.isInstanceForDocumentComponentMain(
                migratedDocumentComponent1->patch.componentReference));
  } else {
    XCTFail(@"Could not find main for documentComponent1 after migration.");
  }

  auto* const migratedDocumentComponent2 =
      folly::get_ptr(migratedDocumentComponents, documentComponent2_prototype);
  if (migratedDocumentComponent2) {
    XCTAssertTrue(migratedDocumentComponent2->patch.componentReference
                      .isDocumentComponentMain());
    XCTAssertTrue(
        migratedRoot->subpatches[1]
            .componentReference.isInstanceForDocumentComponentMain(
                migratedDocumentComponent2->patch.componentReference));

    if (migratedDocumentComponent1) {
      XCTAssertTrue(
          migratedDocumentComponent2->patch.subpatches[0]
              .componentReference.isInstanceForDocumentComponentMain(
                  migratedDocumentComponent1->patch.componentReference));
    }
  } else {
    XCTFail(@"Could not find main for documentComponent2 after migration.");
  }

  auto* const migratedExternalComponent1A =
      folly::get_ptr(migratedExternalComponents, externalComponent1_prototype);
  if (migratedExternalComponent1A) {
    XCTAssertTrue(migratedExternalComponent1A->container.patch
                      .componentReference.isExternalComponent());
    XCTAssertTrue(migratedRoot->subpatches[2]
                      .componentReference.isInstanceForExternalComponentMain(
                          migratedExternalComponent1A->container.patch
                              .componentReference));
  } else {
    XCTFail(@"Could not find main for externalComponent1 after migration.");
  }

  auto* const migratedExternalComponent3 =
      folly::get_ptr(migratedExternalComponents, externalComponent3_prototype);
  if (migratedExternalComponent3) {
    XCTAssertTrue(migratedExternalComponent3->container.patch.componentReference
                      .isExternalComponent());
    XCTAssertTrue(migratedRoot->subpatches[3]
                      .componentReference.isInstanceForExternalComponentMain(
                          migratedExternalComponent3->container.patch
                              .componentReference));

    auto* const migratedExternalComponent1B = folly::get_ptr(
        migratedExternalComponent3->directDependencies,
        externalComponent1_prototype);
    if (migratedExternalComponent1B) {
      XCTAssertTrue(migratedExternalComponent1B->container.patch
                        .componentReference.isExternalComponent());
      XCTAssertTrue(migratedExternalComponent3->container.patch.subpatches[1]
                        .componentReference.isInstanceForExternalComponentMain(
                            migratedExternalComponent1B->container.patch
                                .componentReference));
      XCTAssertTrue(migratedExternalComponent1B->container.patch
                        .componentReference.isSameExternalComponentMain(
                            migratedExternalComponent1A->container.patch
                                .componentReference));
    } else {
      XCTFail(
          @"Could not find main for externalComponent1B from externalComponent3 dependencies after migration.");
    }

    auto* const migratedExternalComponent2 = folly::get_ptr(
        migratedExternalComponent3->directDependencies,
        externalComponent2_prototype);
    if (migratedExternalComponent1B) {
      XCTAssertTrue(migratedExternalComponent2->container.patch
                        .componentReference.isExternalComponent());
      XCTAssertTrue(migratedExternalComponent3->container.patch.subpatches[2]
                        .componentReference.isInstanceForExternalComponentMain(
                            migratedExternalComponent2->container.patch
                                .componentReference));
    } else {
      XCTFail(
          @"Could not find main for externalComponent2 from externalComponent3 dependencies after migration.");
    }
  } else {
    XCTFail(@"Could not find main for externalComponent3 after migration.");
  }

  // Restore preference to whatever it was set to before test.
  preferences::setXplatMigrateComponentReference(
      xplatMigrateComponentReference);
}

@end
