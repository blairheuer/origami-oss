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

#include <diamond/foundation/LoopDefs.h>
#include <diamond/foundation/array.h>
#include <folly/FBVector.h>

namespace diamond::engine {
class EvaluationObserver;
class EvalPort;

/// Helper that copies values from one set of ports/port value manager to
/// another set of ports/port value manager. Used to write values into and out
/// of components. This will do basic value casting on copy.
void copyPortValues(
    const folly::fbvector<EvalPort>& readFromPorts,
    folly::fbvector<EvalPort>& writeToPorts,
    EvaluationObserver* const writeObserver,
    const FrameNumber currentFrame,
    const bool forceDirty = false,
    const LoopIndex loopIndex = LoopMaxCount);
} // namespace diamond::engine
