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

#include <memory>
#include <vector>

#include <diamond/foundation/ExecPort.h>
#include <diamond/foundation/LoopDefs.h>

namespace diamond::engine {
class EvalContainer;
class EvalContainerInstance;
class EvalPatchInstance;
class ExecPatchInstance;
class EvaluationObserver;
struct ExecPatch;
struct PatchIndexPath;
struct RenderState;

/// Helper that records values from a virtual sublayer instance ports to the
/// associated instance sublayer ports in its parent container so that they can
/// be written at the start of the next frame. This is always delayed one frame
/// because we do not know whether the sublayer being written to is evaluated
/// before or after ourselves.
void recordWritesFromVirtualLayerToSublayers(
    const EvalPatchInstance* const virtualInstance,
    const std::vector<PatchID>& sublayerIDs,
    EvalContainer* const parentContainer,
    EvalContainerInstance* const parentContainerInstance,
    const FrameNumber currentFrame);

/// Helper that copies values from the associated component instance sublayer
/// input ports/port value manager to the virtual sublayer instance output
/// ports/port value manager that match in tag and type.
void copyPortValuesToVirtualLayerFromSublayers(
    const std::vector<PatchID>& sublayerIDs,
    EvalContainer* const parentContainer,
    EvalPatchInstance* const virtualInstance,
    EvaluationObserver* const writeObserver,
    const FrameNumber currentFrame);

/// Returns the total loop count for the array of sublayers
LoopCount virtualSublayersLoopCount(
    const std::vector<PatchID>& sublayerIDs,
    const EvalContainer* const parentContainer);

/// Returns the PatchIndexPath for the sublayers represented by a virtual
/// sublayer.
std::vector<PatchIndexPath> virtualSublayerComputeSublayerPaths(
    const std::vector<PatchID>& sublayerIDs,
    const EvalContainer* const parentContainer);
} // namespace diamond::engine
