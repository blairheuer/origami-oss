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

#include <diamond/foundation/Loop.h>
#include <diamond/foundation/map_view_output.h>
#include <diamond/foundation/types.h>
#include "../evaluation/ITimeProvider.h"

namespace diamond::engine {
class EvalCompositionStaticValueManager;
class EvalContainerInstance;
class EvalLayerRootInstance;
class ITestRenderStateBuilder;
struct ExecPort;

class ITestEvaluator {
 public:
  /// Performs evaluation for one frame.
  virtual void stepFrame(void) = 0;

  /// Returns the current frame number.
  virtual FrameNumber frameNumber(void) const = 0;

  /// Method to return the static composition value manager.
  virtual const std::shared_ptr<EvalCompositionStaticValueManager>&
  compositionStaticValueManager(void) const = 0;

  /// Method just for tests that reads loops from the root value store.
  virtual const Loop& test_readLoopOrDefaultFromRootValueStore(
      const ExecPort& port,
      const bool isInput) const = 0;

  /// Method just for tests that sets the frame rate.
  virtual void test_setFrameRate(const Float frameRate) = 0;

  /// Method just for tests that replaces the time provider
  /// (e.g., with MockTimeProvider for deterministic frame deltas).
  virtual void test_setTimeProvider(
      std::shared_ptr<ITimeProvider> timeProvider) = 0;

  /// Method just for tests that replaces the Map View outputs.
  virtual void test_setMapViewOutputs(
      const MapViewOutputMap& mapViewOutputs) = 0;

  /// Method just for tests to return the eval root.
  virtual EvalContainerInstance* test_getEvalRootInstance(void) const = 0;

  /// Method just for tests to return the eval layer root.
  virtual EvalLayerRootInstance* test_getEvalLayerRootInstance(void) const = 0;

  /// Method just for tests to return the RenderStateBuilder test interface.
  virtual ITestRenderStateBuilder* test_getRenderStateBuilder(void) const = 0;

  /// Method just for tests to return whether the model changed on the last
  /// frame.
  virtual bool test_forceUpdateRenderStateBuilder(void) const = 0;

  /// Existing method to render disabled artboards that we want access to in
  /// tests.
  virtual void setShouldRenderDisabledArtboards(
      bool shouldRenderDisabledArtboards) = 0;

  virtual ~ITestEvaluator() {}
};
} // namespace diamond::engine
