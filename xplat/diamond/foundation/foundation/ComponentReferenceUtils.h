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

#pragma once

#include <diamond/foundation/ComponentReference.h>

namespace diamond::engine {

/// This is the source that is used for external components that exist in a
/// document when it is migrated. We may not have the library available or that
/// library may not have component references, so we cannot necessarily know to
/// what to migrate existing external components. So instead we just use this
/// source for all migrated external components so we can (1) have them have a
/// unique component reference and (2) when we do have the library available
/// with proper component references we can see this and know to look at the
/// legacyPrototype to check for upgrades.
ComponentReference::SourceUUID
componentReferenceMigratedExternalComponentSourceUUID(void);

/// Returns a new component reference for instances of the given component
/// reference main.
ComponentReference componentReferenceForInstanceOfMain(
    const ComponentReference& mainComponentReference);

/// Returns a component reference to use for a new document component main.
ComponentReference componentReferenceForNewDocumentComponentMain(void);

} // namespace diamond::engine
