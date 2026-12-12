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

#include <functional>
#include <memory>

namespace diamond::engine {

class Composition;
struct Patch;
struct PatchEditorData;
struct Port;
struct PortEditorData;

/// Callback for function below.
using VisitEveryPatchCallback = std::function<bool(Patch& patch)>;

/// This will visit every patch in the composition (in the root, in every
/// document component, and recursively in every external component and
/// dependencies) giving you the option to modify that patch. Return a bool of
/// whether you modified the patch.
bool migrationVisitEveryPatch(
    const std::shared_ptr<Composition>& composition,
    const VisitEveryPatchCallback& callback);

/// Returns whether the two PatchEditorDatas are to be considered equal and not
/// requiring upgrade.
bool patchEditorDataArePrototypicallyEqual(
    const PatchEditorData& a,
    const PatchEditorData& b);

/// Returns whether the two PortEditorDatas are to be considered equal and not
/// requiring upgrade.
bool portEditorDataArePrototypicallyEqual(
    const PortEditorData& a,
    const PortEditorData& b);

/// Returns whether the two Ports are to be considered equal and not requiring
/// upgrade.
bool portsArePrototypicallyEqual(const Port& a, const Port& b);

/// Returns whether the two Patches are to be considered equal and not requiring
/// upgrade.
bool patchesArePrototypicallyEqual(const Patch& a, const Patch& b);

} // namespace diamond::engine
