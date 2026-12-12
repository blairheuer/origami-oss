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

#include <diamond/foundation/types.h>

namespace diamond::js {
class JSIRuntime;
}

namespace diamond::network {
class INetworkRequestManager;
}

namespace diamond::engine {
class EngineConfig;
class SharedAsyncPromiseStore;
class ResourceManager;
struct RendererTextInputStatus;
struct PatchIndexPath;
struct Unstructured;
struct WireConsoleMessage;

/// Interface for PatchEvaluationContext to Evaluator.
class IPatchEvaluationContextEvaluator {
 public:
  /// Sets the text input status for the evaluator.
  virtual void setTextInputStatus(
      RendererTextInputStatus textInput,
      const FrameNumber currentFrame) = 0;

  /// Gets the text input status for the evaluator.
  virtual const RendererTextInputStatus& textInputStatus(void) const = 0;

  /// Returns the engine config.
  virtual const EngineConfig* const engineConfig(void) const = 0;

  /// Whether this is the primary evaluator.
  virtual bool isPrimaryEvaluator(void) const = 0;

  /// Whether this is a preview evaluator.
  virtual bool isPreviewEvaluator(void) const = 0;

  /// Sets that the evaluator should reset at the start of the next step.
  virtual void shouldResetOnNextStep(void) = 0;

  /// Adds virtual touches for the next frame.
  virtual void addVirtualTouchesForNextFrame(std::vector<Touch> touches) = 0;

  /// Adds a log message to the console, stamped with this frame and its time.
  virtual void addConsoleLogMessage(WireConsoleMessage message) = 0;

  /// Adds a series of log messages to the console, each stamped like
  /// addConsoleLogMessage.
  virtual void addConsoleLogMessages(
      const std::vector<WireConsoleMessage>& logs) = 0;

  /// Returns the resource for a capture request for a recorder or IDInvalid if
  /// not done.
  virtual const ID capturedResource(
      const PatchIndexPath& recorderPath,
      const uint16_t captureRequestNum) const = 0;

  /// Returns the Javascript Runtime for this Evaluator.
  virtual js::JSIRuntime* javascriptRuntime(void) const = 0;

  /// Returns the SharedAsyncPromiseStore for this Evaluator.
  virtual SharedAsyncPromiseStore* sharedAsyncPromiseStore(void) const = 0;

  /// Returns the NetworkRequestManager for this Evaluator.
  virtual const std::shared_ptr<diamond::network::INetworkRequestManager>&
  networkRequestManager(void) const = 0;

  /// Returns the ResourceManager for this Evaluator.
  virtual const std::shared_ptr<ResourceManager>& resourceManager(
      void) const = 0;

  virtual ~IPatchEvaluationContextEvaluator() {}
};
} // namespace diamond::engine
