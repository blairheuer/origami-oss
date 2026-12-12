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

#include "engine.h"

#include <memory>
#include <utility>
#include <vector>

#include <EngineAPI/renderer_bridge.h>
#include <PreferencesEngine/Preferences.h>
#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/defs.h>
#include <diamond/foundation/dmath.h>
#include <diamond/foundation/type_classes.h>
#include <diamond/network/INetworkRequestManager.h>
#include <diamond/networkRequestManager/NetworkRequestManager.h>
#include <folly/MapUtil.h>
#include "../bridge/editor_bridge.h"
#include "../evaluation/EvalCompositionStaticValueManager.h"
#include "../evaluation/Evaluator.h"
#include "../evaluator/topological_sort.h"
#include "../execution/ExecComposition.h"
#include "../renderer/RendererBridgeImpl.h"
#include "../resource/ResourceManager.h"
#include "../util/shortcutkey_utils.h"
#include "EngineState.h"
#include "builtins.h"

namespace diamond::engine {
using namespace shortcut;

Engine::Engine(const EngineType type) : type_(type) {
  if (type == EngineType::Execution) {
    builtinRegistry_ = getSharedBuiltinRegistry();
  }

  engineConfig_ = std::make_shared<EngineConfig>();
  engineState_ = std::make_shared<EngineState>();
  networkRequestManager_ =
      std::make_shared<diamond::network::NetworkRequestManager>(engineConfig_);
  resourceManager_ = std::make_shared<ResourceManager>(engineConfig_);
  composition_ = std::make_shared<Composition>();

  // We only need the ExecComposition if we are going to do execution. Leave
  // this null when not executing, so we do not try to set this up when
  // deserializing.
  if (type == EngineType::Execution) {
    execComposition_ = ExecComposition::compile(composition_, builtinRegistry_);
  }

  // Create a default Evaluator of type EvaluatorType::Primary so we always have
  // it.
  createEvaluatorWithType(
      EvaluatorType::Primary,
      DefaultEvaluatorID,
      "",
      ComponentReference::empty());
}

EngineType Engine::type(void) const {
  return type_;
}

void Engine::connectToEditorChannel(const EditorServerChannel::Ptr& channel) {
  editorBridge_ = std::make_unique<EditorBridge>(
      shared_from_this(),
      engineConfig_,
      composition_,
      resourceManager_,
      execComposition_);
  editorBridge_->setChannel(channel);
}

void Engine::reset(void) {
  engineState_->reset();

  for (auto& [identifier, evaluator] : evaluators_) {
    evaluator->reset();
  }

  networkRequestManager_->reset();
}

std::shared_ptr<IRendererBridge> Engine::rendererBridgeForEvaluatorID(
    const ID evaluatorID) const {
  return evaluator(evaluatorID)->rendererBridge();
}

void Engine::addArtboard(const PatchID artboardID) {
  engineState_->addArtboard(artboardID);
}

void Engine::removeArtboard(const PatchID artboardID) {
  engineState_->removeArtboard(artboardID);
}

std::shared_ptr<RenderState> Engine::layOutOnce(
    const PatchID mainID,
    const PatchID artboardID,
    folly::F14FastSet<PatchID> forceEnabledLayerIDs) {
  // Created and deleted within this call, so one identifier is enough.
  static constexpr ID layOutOnceEvaluatorID = IDCanvasEvaluator - 1;
  bool created = false;
  if (mainID == IDInvalid) {
    created = createEvaluator(layOutOnceEvaluatorID);
  } else {
    for (const auto& [prototype, documentComponent] :
         composition_->documentComponents()) {
      if (documentComponent.patch.identifier == mainID) {
        created = createComponentEvaluator(
            layOutOnceEvaluatorID,
            prototype,
            documentComponent.patch.componentReference);
        break;
      }
    }
  }
  if (!created) {
    return nullptr;
  }
  const auto& evaluator = evaluators_.at(layOutOnceEvaluatorID);
  evaluator->setShouldRenderDisabledArtboards(true);
  evaluator->setForceEnabledLayerIDs(std::move(forceEnabledLayerIDs));
  // The canvas may already show the artboard: leave it as it was.
  const bool addsArtboard = artboardID != IDInvalid &&
      !engineState_->artboardIDs().contains(artboardID);
  if (addsArtboard) {
    addArtboard(artboardID);
  }
  evaluator->stepFrame();
  auto renderState = evaluator->sparseRenderStateSinceFramePtr(0);
  if (addsArtboard) {
    removeArtboard(artboardID);
  }
  deleteEvaluator(layOutOnceEvaluatorID);
  return renderState;
}

#pragma mark - IEngineDebugInfo

const std::shared_ptr<const BuiltinRegistry>& Engine::builtinRegistry(
    void) const {
  return builtinRegistry_;
}

const std::shared_ptr<Composition>& Engine::composition(void) const {
  return composition_;
}

const std::shared_ptr<ExecComposition>& Engine::execComposition(void) const {
  return execComposition_;
}

void Engine::iterateDebugEvaluators(
    std::function<void(const ID evaluatorID, IDebugEvaluator* evaluator)> fn)
    const {
  std::vector<std::pair<ID, std::shared_ptr<Evaluator>>> evaluators;
  {
    std::lock_guard<std::mutex> lock(evaluatorsMutex_);
    evaluators.assign(evaluators_.begin(), evaluators_.end());
  }
  for (const auto& [identifier, evaluator] : evaluators) {
    fn(identifier, static_cast<IDebugEvaluator*>(evaluator.get()));
  }
}

#pragma mark - IEngineEvaluators

bool Engine::createEvaluator(const ID evaluatorID) {
  return createEvaluatorWithType(
      EvaluatorType::Stasis, evaluatorID, "", ComponentReference::empty());
}

bool Engine::deleteEvaluator(const ID evaluatorID) {
  // Prevent the default Evaluator from being deleted
  if (evaluatorID == DefaultEvaluatorID) {
    return false;
  }

  std::shared_ptr<Evaluator> deletedEvaluator;
  {
    std::lock_guard<std::mutex> lock(evaluatorsMutex_);
    const auto it = evaluators_.find(evaluatorID);
    if (it != evaluators_.end()) {
      deletedEvaluator = std::move(it->second);
      evaluators_.erase(it);
    }
  }

  if (deletedEvaluator == nullptr) {
    // This seems to be called twice for components, so just warn for now.
    DEReportWarning(
        "Failed to delete Evaluator with ID %llu because it didn't exist.",
        evaluatorID);
    return false;
  }

  return true;
}

bool Engine::createComponentEvaluator(
    const ID evaluatorID,
    std::string componentPrototype,
    ComponentReference componentReference) {
  return createEvaluatorWithType(
      EvaluatorType::Component,
      evaluatorID,
      std::move(componentPrototype),
      std::move(componentReference));
}

std::shared_ptr<Evaluator> Engine::findEvaluator(const ID evaluatorID) const {
  std::lock_guard<std::mutex> lock(evaluatorsMutex_);
  return folly::get_default(evaluators_, evaluatorID);
}

std::shared_ptr<Evaluator> Engine::evaluator(const ID evaluatorID) const {
  if (auto found = findEvaluator(evaluatorID)) {
    return found;
  }

  // Return default Evaluator if specified one is not found.
  DEReportMustFix(
      "Evaluator with ID %llu not found. Returning default Evaluator.",
      evaluatorID);
  return findEvaluator(DefaultEvaluatorID);
}

const IEditorBridgeEvaluator* Engine::editorBridgeEvaluator(
    const ID evaluatorID) const {
  return static_cast<IEditorBridgeEvaluator*>(evaluator(evaluatorID).get());
}

IDebugEvaluator* Engine::debugEvaluator(const ID evaluatorID) const {
  return static_cast<IDebugEvaluator*>(evaluator(evaluatorID).get());
}

ITestEvaluator* Engine::testEvaluator(const ID evaluatorID) const {
  return static_cast<ITestEvaluator*>(evaluator(evaluatorID).get());
}

#pragma mark - IEngineValues

void Engine::setValues(const DValueMap& values) {
  // Update in composition
  const auto changedPortIDs = composition_->setValues(values);

  // Propagate to Evaluators
  for (auto& [identifier, evaluator] : evaluators_) {
    evaluator->compositionStaticValueManager()->markPortIDsAsDirty(
        changedPortIDs);
  }
}

void Engine::addValues(const DValueMap& values) {
  // Update in composition
  const auto changedPortIDs = composition_->addValues(values);

  // Propagate to Evaluators
  for (auto& [identifier, evaluator] : evaluators_) {
    evaluator->compositionStaticValueManager()->markPortIDsAsDirty(
        changedPortIDs);
  }
}

void Engine::replaceValue(const Value& oldValue, const Value& newValue) {
  // Update in composition
  const auto changedPortIDs = composition_->replaceValue(oldValue, newValue);

  // Propagate to Evaluators
  for (auto& [identifier, evaluator] : evaluators_) {
    evaluator->compositionStaticValueManager()->markPortIDsAsDirty(
        changedPortIDs);
  }
}

void Engine::clearValue(const PortID portID) {
  // Update in composition
  const auto changedPortIDs = composition_->clearValue(portID);

  // Propagate to Evaluators
  for (auto& [identifier, evaluator] : evaluators_) {
    evaluator->compositionStaticValueManager()->markPortIDsAsDirty(
        changedPortIDs);
  }
}

#pragma mark - Private

bool Engine::createEvaluatorWithType(
    const EvaluatorType type,
    const ID evaluatorID,
    std::string componentKey,
    ComponentReference componentReference) {
  // Don't attempt to create another primary Evaluator
  if (type == EvaluatorType::Primary && evaluatorID != DefaultEvaluatorID) {
    return false;
  }

  // If this Evaluator already exists we can just return early
  if (evaluators_.count(evaluatorID)) {
    return false;
  }

  auto evaluator = std::make_shared<Evaluator>(
      type,
      evaluatorID,
      composition_,
      execComposition_,
      engineConfig_,
      networkRequestManager_,
      resourceManager_,
      engineState_,
      std::move(componentKey),
      std::move(componentReference));
  if (evaluator == nullptr) {
    return false;
  }

  evaluator->setupRendererBridge();
  std::lock_guard<std::mutex> lock(evaluatorsMutex_);
  evaluators_[evaluatorID] = std::move(evaluator);

  return true;
}
} // namespace diamond::engine
