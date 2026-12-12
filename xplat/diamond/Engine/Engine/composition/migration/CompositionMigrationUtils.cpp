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

#include "CompositionMigrationUtils.h"

#include <Engine/composition/composition.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/graph_generated.h>
#include "CompositionMigrationBuiltinLibraryVersion.h"

namespace diamond::engine {

static bool _processContainer(
    Patch& patch,
    const VisitEveryPatchCallback& callback) {
  bool migrated = false;
  std::vector<Patch> subpatches = patch.subpatches.copy();
  for (auto& subpatch : subpatches) {
    if (callback(subpatch)) {
      migrated = true;
    }
  }
  if (migrated) {
    patch.subpatches = subpatches;
  }
  return migrated;
}

static bool _processExternalComponent(
    ExternalComponent& externalComponent,
    const VisitEveryPatchCallback& callback) {
  bool migrated = false;

  // Process the container for the external component.
  if (_processContainer(externalComponent.container.patch, callback)) {
    migrated = true;
  }

  // Recurse on direct dependencies.
  for (auto& [prototype, directDependency] :
       externalComponent.directDependencies) {
    if (_processExternalComponent(directDependency, callback)) {
      migrated = true;
    }
  }

  return migrated;
}

bool migrationVisitEveryPatch(
    const std::shared_ptr<Composition>& composition,
    const VisitEveryPatchCallback& callback) {
  bool migrated = false;

  {
    // Handle the root
    Patch root = *(composition->rootPatch());
    if (_processContainer(root, callback)) {
      composition->setRootPatch(std::move(root));
      migrated = true;
    }
  }

  {
    // Handle document components
    bool migratedDocumentComponent = false;
    auto documentComponents = composition->documentComponents();
    for (auto& [prototype, componentAndValues] : documentComponents) {
      if (_processContainer(componentAndValues.patch, callback)) {
        migratedDocumentComponent = true;
      }
    }
    if (migratedDocumentComponent) {
      composition->setDocumentComponents(std::move(documentComponents));
      migrated = true;
    }
  }

  {
    // Handle external components
    bool migratedExternalComponent = false;
    auto externalComponents = composition->externalComponents();
    for (auto& [prototype, externalComponent] : externalComponents) {
      if (_processExternalComponent(externalComponent, callback)) {
        migratedExternalComponent = true;
      }
    }
    if (migratedExternalComponent) {
      composition->setExternalComponents(std::move(externalComponents));
      migrated = true;
    }
  }

  return migrated;
}

bool patchEditorDataArePrototypicallyEqual(
    const PatchEditorData& a,
    const PatchEditorData& b) {
  // NOTE: This is meant to match -[DEPatchEditorData isPrototypicallyEqual:].

  // NOTE: Most of the members are meant to be changed by the editor, so changes
  // to them are expected.
  return a.variableInputCount == b.variableInputCount &&
      a.variableOutputCount == b.variableOutputCount &&
      a.javascriptAPIVersion == b.javascriptAPIVersion;
}

bool portEditorDataArePrototypicallyEqual(
    const PortEditorData& a,
    const PortEditorData& b) {
  // NOTE: This is meant to match -[DEPortEditorData isPrototypicallyEqual:].
  return a.about == b.about && a.hidden == b.hidden &&
      a.hiddenValue == b.hiddenValue && a.isVariant == b.isVariant &&
      a.category == b.category &&
      a.passthroughForPortTag == b.passthroughForPortTag &&
      a.hasReference == b.hasReference && a.hiddenName == b.hiddenName &&
      a.referencePortTag == b.referencePortTag &&
      a.enumOptions == b.enumOptions;
}

bool portsArePrototypicallyEqual(const Port& a, const Port& b) {
  // NOTE: This is meant to match -[DEPortModel isPrototypicallyEqual:].
  return a.name == b.name && a.tag == b.tag && a.typeInfo == b.typeInfo &&
      a.defaultValue == b.defaultValue &&
      portEditorDataArePrototypicallyEqual(
             PortEditorData::fromMap(a.editorData),
             PortEditorData::fromMap(b.editorData)) &&
      a.loopBehavior == b.loopBehavior;
}

static bool _shouldComparePort(const Port& p) {
  if (p.tag == IDInvalid) {
    return false; // Must have a tag.
  } else if (const PortEditorData portEditorData =
                 PortEditorData::fromMap(p.editorData);
             portEditorData.virtualSublayerAutoProp) {
    return false; // Ignore auto-props.
  }
  return true;
}

static bool _patchPortsArePrototypicallyEqual(
    const Array<Port>& a,
    const Array<Port>& b) {
  // We will iterate through both arrays, skipping ports that we do not consider
  // comparable.
  size_t aIdx = 0;
  size_t bIdx = 0;
  while (aIdx < a.size() && bIdx < b.size()) {
    // Find the next comparable port in a.
    while (aIdx < a.size() && !_shouldComparePort(a[aIdx])) {
      ++aIdx;
    }
    // Find the next comparable port in b.
    while (bIdx < b.size() && !_shouldComparePort(b[bIdx])) {
      ++bIdx;
    }
    // Stop if we advanced to the end for either.
    if (aIdx >= a.size() || bIdx >= b.size()) {
      break;
    }
    // If the compared ports are not prototypicaly equal, then return now false.
    if (!portsArePrototypicallyEqual(a[aIdx], b[bIdx])) {
      return false;
    }
    // Advance both to the next port.
    ++aIdx;
    ++bIdx;
  }
  // If we got here, then they are prototypically equal if we finished comparing
  // all ports.
  return aIdx >= a.size() && bIdx >= b.size();
}

bool patchesArePrototypicallyEqual(const Patch& a, const Patch& b) {
  // NOTE: This is meant to match -[DEPatchModel
  // isPrototypicallyEqualIgnoringLayerHierarchy:].
  if (!patchEditorDataArePrototypicallyEqual(
          PatchEditorData::fromMap(a.editorData),
          PatchEditorData::fromMap(b.editorData))) {
    // PatchEditorDatas are prototypically different.
    return false;
  }

  if (isJavascriptBuiltin(a.builtin)) {
    // Do not do port checks on Javascript patches as they define their ports in
    // their Javascript file, so we do not want to check agains the prototypical
    // patch.
  } else if (!_patchPortsArePrototypicallyEqual(a.inputs, b.inputs)) {
    // Inputs are prototypically different.
    return false;
  } else if (!_patchPortsArePrototypicallyEqual(a.outputs, b.outputs)) {
    // Outputs are prototypically different.
    return false;
  }

  // Found no reason to consider different, so consider prototypically equal.
  return true;
}

} // namespace diamond::engine
