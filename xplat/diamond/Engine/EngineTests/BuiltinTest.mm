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

/// @file BuiltinTest.mm
/// @brief Base test class for builtin patch tests with mock time support.
///
/// BuiltinTest provides a standard test harness for testing builtin patches
/// with deterministic time control via MockTimeProvider.
///
/// ## Time Provider Pattern
///
/// This class uses the Time Provider pattern to enable deterministic testing
/// of time-dependent animations and behaviors:
///
/// - A `MockTimeProvider` is injected into the `Evaluator` during setUp
/// - The `evaluate` method automatically advances mock time by one frame
/// - Tests can also manually control time via `advanceOneFrame` and
/// `advanceTime:`
///
/// ## Usage
///
/// ### Basic Test (Automatic Time Advancement)
/// ```objc
/// - (void)testAnimation {
///   [self setInputValue:Value(1.0f) forPortTag:kInputTag];
///   [self evaluate];  // Advances time by 1 frame, then steps
///   // Check output...
/// }
/// ```
///
/// ### Manual Time Control
/// ```objc
/// - (void)testPreciseTiming {
///   [self advanceTime:std::chrono::milliseconds(50)];
///   [self evaluate];  // Time already advanced, will advance 1 more frame
///
///   // Or advance without evaluating
///   [self advanceOneFrame];
/// }
/// ```
///
/// @see ITimeProvider for the time abstraction interface
/// @see MockTimeProvider for the mock implementation

#include "BuiltinTest.h"
#include "../Engine/evaluation/MockTimeProvider.h"

#include <diamond/foundation/ComponentReference.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/network/INetworkRequestManager.h>
#include "../Engine/composition/composition.h"
#include "../Engine/core/EngineState.h"
#include "../Engine/evaluation/EvalCompositionStaticValueManager.h"
#include "../Engine/evaluation/EvalFrameState.h"
#include "../Engine/evaluation/Evaluator.h"
#include "../Engine/evaluator/EvaluatorType.h"
#include "../Engine/execution/ExecRoot.h"
#include "../Engine/resource/ResourceManager.h"

using namespace diamond::engine;

namespace diamond::engine {
/// A no-op network request manager since none of these tests use the network.
class NoOpNetworkRequestManager final
    : public diamond::network::INetworkRequestManager {
 public:
  NoOpNetworkRequestManager() = default;
  ~NoOpNetworkRequestManager() override = default;

  ID makeRequest(
      const diamond::network::HTTPRequestMethod method,
      const diamond::network::HTTPRequestContentType contentType,
      const std::string& url,
      const Unstructured& getParams,
      const Unstructured& body,
      const diamond::network::NetworkRequestFiles& files,
      const diamond::network::NetworkRequestFileInfoFn& fileInfoFn,
      const diamond::network::NetworkRequestFileExistsFn& fileExistsFn,
      const std::string& urlCacheDirectoryPath,
      const Unstructured& requestHeaders,
      const bool disableTimeout,
      const diamond::network::NetworkRequestCallback& callback,
      const bool ExpectGraphQLStreamResponse) override {
    return IDInvalid;
  }

  bool cancelRequest(const ID requestID) override {
    return true;
  }

  void setCachedResponseForRequest(
      const ID requestID,
      const ID cacheResponseForResourceID,
      const std::string& urlCacheDirectoryPath) override {};

  virtual void reset(void) override {};
};
} // namespace diamond::engine

@implementation BuiltinTest {
  std::shared_ptr<Composition> _composition;
  std::shared_ptr<ITestEvaluator> _evaluator;
  std::shared_ptr<IRendererBridgeEvaluator> _rendererBridgeEvaluator;
  std::shared_ptr<EvalCompositionStaticValueManager>
      _evalCompositionStaticValueManager;
  std::shared_ptr<ExecComposition> _execComposition;
  std::shared_ptr<BuiltinRegistry> _registry;
  std::shared_ptr<MockTimeProvider> _mockTimeProvider;

  PatchPrototype* _patchPrototype;
  Patch _patch;
}

static Patch copyPatchAddingIDs(const Patch& patch) {
  ID identifier = 1;

  Patch result = Patch{
      .identifier = identifier++,
      .builtin = patch.builtin,
      .name = patch.name,
  };

  {
    std::vector<Port> inputs;
    inputs.reserve(patch.inputs.size());
    for (Port inPortCopy : patch.inputs) {
      inPortCopy.identifier = identifier++;
      inputs.push_back(std::move(inPortCopy));
    }
    result.inputs = std::move(inputs);
  }

  {
    std::vector<Port> outputs;
    outputs.reserve(patch.outputs.size());
    for (Port outPortCopy : patch.outputs) {
      outPortCopy.identifier = identifier++;
      outputs.push_back(std::move(outPortCopy));
    }
    result.outputs = std::move(outputs);
  }

  return result;
}

- (Builtin)builtin {
  NSAssert(NO, @"Subclasses need to overwrite this method");
  return Builtin::DO_NOTHING;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  NSAssert(NO, @"Subclasses need to overwrite this method");
  return nullptr;
}

- (Patch)patchPrototypeVariant {
  return self.patchPrototypeImpl->patches().front();
}

- (const std::shared_ptr<BuiltinRegistry>&)registry {
  return _registry;
}

- (PatchPrototype*)patchPrototype {
  return _patchPrototype;
}

- (void)setPatch:(Patch)patch {
  patch = copyPatchAddingIDs(patch);
  patch.builtin = self.builtin;
  [self setPatchWithoutAddingIDs:patch asRoot:NO asComponentWithPrototype:""];
}

- (void)setPatchWithoutAddingIDs:(const Patch&)patch asRoot:(BOOL)asRoot {
  [self setPatchWithoutAddingIDs:patch
                          asRoot:asRoot
        asComponentWithPrototype:""];
}

- (void)setPatchWithoutAddingIDs:(const Patch&)patch
        asComponentWithPrototype:(const std::string&)prototype {
  [self setPatchWithoutAddingIDs:patch
                          asRoot:NO
        asComponentWithPrototype:prototype];
}

- (void)setPatchWithoutAddingIDs:(const Patch&)patch
                          asRoot:(BOOL)asRoot
        asComponentWithPrototype:(const std::string&)prototype {
  _patch = patch;

  if (asRoot) {
    _composition->setRootPatch(_patch);
  } else {
    // Add as document component if using new evaluator
    if (prototype.size()) {
      _composition->addOrUpdateDocumentComponent(
          prototype,
          {
              .patch = _patch,
          });
    }
    // Update root to contain patch
    _composition->setRootPatch({
        .identifier = 1234,
        .subpatches = {_patch},
    });
  }

  // Update exec composition.
  _execComposition->updateFromComposition(_composition);
}

- (void)setUp {
  [super setUp];

  // Setup various state that we need to pass to the evaluator/reference in
  // tests.
  EvaluatorType evaluatorType = EvaluatorType::Primary;
  ID evaluatorID = IDInvalid;
  auto config = std::make_shared<EngineConfig>();
  auto networkRequestManager = std::make_shared<NoOpNetworkRequestManager>();
  auto resourceManager = std::make_shared<ResourceManager>(config);
  _composition = std::make_shared<Composition>();
  auto engineState = std::make_shared<EngineState>();

  _registry = std::make_shared<BuiltinRegistry>();
  _registry->registerBuiltin(self.patchPrototypeImpl);
  _patchPrototype = _registry->builtin(self.builtin);

  // Create mock time provider for tests
  _mockTimeProvider = std::make_shared<MockTimeProvider>();

  // Setup evaluator with mock time provider
  _execComposition = ExecComposition::compile(_composition, _registry);
  auto evaluator = std::make_shared<Evaluator>(
      evaluatorType,
      evaluatorID,
      _composition,
      _execComposition,
      std::move(config),
      std::move(networkRequestManager),
      std::move(resourceManager),
      std::move(engineState),
      "",
      ComponentReference::empty(),
      _mockTimeProvider);
  _evaluator = evaluator;
  _rendererBridgeEvaluator = evaluator;

  _evalCompositionStaticValueManager =
      _evaluator->compositionStaticValueManager();

  [self setInitialPatch];
}

- (const std::shared_ptr<IRendererBridgeEvaluator>&)rendererBridgeEvaluator {
  return _rendererBridgeEvaluator;
}

- (void)setInitialPatch {
  if (_patchPrototype) {
    [self setPatch:_patchPrototype->patches().front()];
  }
}

#pragma mark -

- (void)setInputValue:(Value)value forPortTag:(PortTag)tag {
  const auto& ports = _patch.inputs;
  auto port = std::find_if(ports.begin(), ports.end(), [tag](const Port& port) {
    return port.tag == tag;
  });

  if (port != ports.end()) {
    [self setInputValue:std::move(value) forPortID:port->identifier];
  } else {
    XCTFail(@"Unable to find input port for tag %llu.", tag);
  }
}

- (void)setInputValue:(Value)value forPortAtIndex:(size_t)index {
  if (index >= _patch.inputs.size()) {
    XCTFail(@"Unable to find port at index %zu", index);
    return;
  }
  Port p = *(_patch.inputs.begin() + index);
  [self setInputValue:std::move(value) forPortID:p.identifier];
}

- (void)setInputValue:(Value)value forPortID:(PortID)portIdent {
  auto changedPortIDs =
      _composition->addValues({{portIdent, std::move(value)}});
  _evalCompositionStaticValueManager->markPortIDsAsDirty(changedPortIDs);
}

- (const Value&)getInputValueForPortID:(PortID)portID {
  return [self getInputValueForPortID:portID onPatchID:_patch.identifier];
}

- (const Value&)getInputValueForPortID:(PortID)portID
                             onPatchID:(PatchID)patchID {
  const ExecPatch& patch = [self getExecPatchWithID:patchID];
  for (const ExecPort& port : patch.inputs()) {
    if (port.identifier() == portID) {
      return [self getValueForPort:port isInput:YES];
    }
  }
  return nullValue();
}

- (const Value&)getOutputValueForPortID:(PortID)portID {
  return [self getOutputValueForPortID:portID onPatchID:_patch.identifier];
}

- (const Value&)getOutputValueForPortID:(PortID)portID
                              onPatchID:(PatchID)patchID {
  const ExecPatch& patch = [self getExecPatchWithID:patchID];
  for (const ExecPort& port : patch.outputs()) {
    if (port.identifier() == portID) {
      return [self getValueForPort:port isInput:NO];
    }
  }
  return nullValue();
}

- (const Value&)getOutputValueForPortTag:(PortTag)tag {
  return [self getOutputValueForPortTag:tag onPatchID:_patch.identifier];
}

- (const Value&)getOutputValueForPortTag:(PortTag)tag
                               onPatchID:(PatchID)patchID {
  const ExecPatch& patch = [self getExecPatchWithID:patchID];
  for (const ExecPort& port : patch.outputs()) {
    if (port.tag() == tag) {
      return [self getValueForPort:port isInput:NO];
    }
  }
  return nullValue();
}

- (const Value&)getValueForPort:(const ExecPort&)port isInput:(BOOL)isInput {
  // Read the loop from the port using special test method that will find
  // EvalPort.
  const Loop& loop =
      _evaluator->test_readLoopOrDefaultFromRootValueStore(port, isInput);

  // Grab the value from the loop
  return valueAtLoopIndexCasting(
      loop,
      0, // Always assumed to read loopIndex 0
      port.typeInfo(),
      port.rawReadsFrom() ? &(port.rawReadsFrom()->typeInfo()) : nullptr);
}

#pragma mark -
- (void)evaluate {
  // Advance mock time before stepping to simulate real time passing between
  // frames
  _mockTimeProvider->advanceOneFrame();
  _evaluator->stepFrame();
}

#pragma mark -

- (const Patch&)getPatch {
  const PatchID identifier = _patch.identifier;
  const auto& rootPatch = _composition->rootPatch();

  // If the root is what we are looking for, return a copy of it.
  if (rootPatch->identifier == identifier) {
    return *(rootPatch.get());
  }

  // Check each subpatch and return a copy of it if it matches.
  for (const auto& subpatch : rootPatch->subpatches) {
    if (subpatch.identifier == identifier) {
      return subpatch;
    }
  }

  // This expects to always find something, so if we didn't find it, assert
  // a failure and then return empty patch.
  XCTFail(@"Unable to find ExecPatch with identifier %llu.", identifier);
  static Patch patchNotFoundResult = {};
  return patchNotFoundResult;
}

- (const ExecPatch&)getExecPatchWithID:(ID)identifier {
  const auto& rootExecPatch = _execComposition->root()->execPatch();

  // If the root is what we are looking for, return it.
  if (rootExecPatch->identifier == identifier) {
    return *(rootExecPatch.get());
  }

  // Check each subpatch and return a copy of it if it matches.
  for (const auto& subpatch : rootExecPatch->subpatches()) {
    if (subpatch.identifier == identifier) {
      return subpatch;
    }
  }

  // This expects to always find something, so if we didn't find it, assert
  // a failure and then return empty patch.
  XCTFail(@"Unable to find ExecPatch with identifier %llu.", identifier);
  static ExecPatch execPatchNotFoundResult = {};
  return execPatchNotFoundResult;
}

- (const ExecPatch&)getExecPatch {
  return [self getExecPatchWithID:_patch.identifier];
}

- (void)setFrameRate:(Float)frameRate {
  _evaluator->test_setFrameRate(frameRate);
}

- (void)setMapViewOutputs:(const MapViewOutputMap&)mapViewOutputs {
  _evaluator->test_setMapViewOutputs(mapViewOutputs);
}

- (void)advanceOneFrame {
  _mockTimeProvider->advanceOneFrame();
}

- (void)advanceTime:(std::chrono::milliseconds)duration {
  _mockTimeProvider->advance(duration);
}

@end
