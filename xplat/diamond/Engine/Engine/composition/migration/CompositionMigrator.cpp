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

#include "CompositionMigrator.h"

#include <diamond/foundation/enum_schema_helpers.h>

#include "CompositionMigrationBuiltinLibraryVersion.h"
#include "CompositionMigrationComponentReference.h"
#include "CompositionMigrationGradientColor.h"

namespace diamond::engine {

bool performRequiredMigrationsOnComposition(
    const std::shared_ptr<Composition>& composition,
    const int32_t origamiFileVersion) {
  bool migrated = false;

  // Perform migrations that run regardless of origamiFileVersion first.
  if (CompositionMigrationBuiltinLibraryVersion::migrate(composition)) {
    migrated = true;
  }

  // Perform migrations that run conditionally based on file version.

  if (origamiFileVersion <
      to_underlying(OrigamiFileVersion::AddComponentReferencesToComponents)) {
    if (CompositionMigrationComponentReference::migrate(composition)) {
      migrated = true;
    }
  }

  const auto colorBackMigrationVersion =
      to_underlying(OrigamiFileVersion::MigrateColorTypeBackToFloat);
  const auto colorForwardMigrationVersion =
      to_underlying(OrigamiFileVersion::MigrateFloatToColorType);

  if (diamond::engine::OrigamiFileVersionCurrent == colorBackMigrationVersion &&
      origamiFileVersion > colorBackMigrationVersion) {
    if (CompositionMigrationGradientColor::migrateGradientColorToFloat(
            composition)) {
      migrated = true;
    }
  }

  // migrate older files using floatvec4 type to new color type
  if (origamiFileVersion < colorForwardMigrationVersion) {
    if (CompositionMigrationGradientColor::migrateToGradientColor(
            composition)) {
      migrated = true;
    }
  }

  return migrated;
}

} // namespace diamond::engine
