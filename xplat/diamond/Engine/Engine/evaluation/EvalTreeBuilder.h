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

#include <diamond/foundation/types.h>
#include "EvalContainer.h"
#include "IEvalBuiltinInstanceLifecycleObserver.h"

namespace diamond::engine {
class EvalContainer;
class EvalContainerInstance;
class EvalContainerRunLoop;
class EvalLayerRootInstance;
class ExecPatchContainer;
class IStaticValueProvider;

namespace EvalTreeBuilder {
/// Builds and/or updates the EvalContainer recursively.
void buildEvalContainer(
    EvalContainer* evalContainer,
    const EvalContainerInstance* const evalContainerInstance,
    const std::shared_ptr<const ExecPatchContainer>& execContainer,
    const IStaticValueProvider* const containerStaticValueProvider,
    const IStaticValueProvider* const compositionStaticValueManager,
    const IExecComponentByReferenceProvider* const
        compositionComponentByReferenceProvider,
    IEvalBuiltinInstanceLifecycleObserver* const
        builtinInstanceLifecycleObserver,
    const FrameNumber frameNumber);

/// Builds and/or updates the EvalLayers in an EValContainer recursively.
void buildEvalContainerLayers(
    EvalContainer* const evalContainer,
    const std::vector<ModelLayer>& layers,
    IEvalLayerCanSetSublayers* const sublayerOwner,
    EvalLayerComponentInstance* const parentEvalLayerComponentInstance,
    const FrameNumber frameNumber);

/// Builds and/or updates the container instance recursively for the exec
/// container. Updates the instance pointer directly. Optionally takes in
/// callback that will be called on each instance that is deleted.
void buildRootContainerInstance(
    std::unique_ptr<EvalContainerInstance>& rootEvalContainerInstance,
    const std::shared_ptr<const ExecPatchContainer>& rootExecContainer,
    std::unique_ptr<EvalLayerRootInstance>& rootEvalLayer,
    EvalContainerRunLoop* const runLoop,
    const IStaticValueProvider* const compositionStaticValueManager,
    const IExecComponentByReferenceProvider* const
        compositionComponentByReferenceProvider,
    IEvalBuiltinInstanceLifecycleObserver* const
        builtinInstanceLifecycleObserver,
    const FrameNumber frameNumber);
} // namespace EvalTreeBuilder
} // namespace diamond::engine
