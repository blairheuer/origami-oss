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

#include "ComponentReferenceUtils.h"

#include <mutex>

#include <diamond/DEReport/DEReport.h>

namespace diamond::engine {

ComponentReference::SourceUUID
componentReferenceMigratedExternalComponentSourceUUID(void) {
  // Note that this has "facebook" in leet speak at the front for easy
  // identification but it is just a generated UUID with the front manually
  // adjusted while still being valid.
  static ComponentReference::SourceUUID sourceUUID(
      "face8004-3cc2-4762-9549-d3b670be8968");
  return sourceUUID;
}

ComponentReference componentReferenceForInstanceOfMain(
    const ComponentReference& componentReference) {
  if (componentReference.isDocumentComponentMain()) {
    // Document component instances remove the version.
    return ComponentReference(
        componentReference.mainUUID(),
        componentReference.sourceUUID(),
        ComponentReference::VersionUUID::empty(),
        componentReference.legacyPrototype());
  } else if (componentReference.isExternalComponent()) {
    // External component instances and mains are the same.
    return componentReference;
  } else {
    // Not sure what this is, but report and return self for fallback for now.
    // TODO: Eventually this should be a more serious error once we
    // know things are populated.
    DEReportMustFix(
        "Attempted to get component reference for instance from unknown main component reference.");
    return componentReference;
  }
}

ComponentReference componentReferenceForNewDocumentComponentMain(void) {
  return ComponentReference(
      // Each document component gets a unique mainUUID that is generated when
      // created and should not change, unless the component is unlinked.
      ComponentReference::MainUUID::generate(),
      // Document components belong to the current document, so the sourceUUID
      // is implied and left empty.
      ComponentReference::SourceUUID::empty(),
      // Every mutation of the component results in a new versionUUID, so it
      // starts with one as well.
      ComponentReference::VersionUUID::generate(),
      // This is a newly created document component, so it does not come from
      // any migrated document component, so we do not need to track a legacy
      // prototype for it.
      "");
}

} // namespace diamond::engine
