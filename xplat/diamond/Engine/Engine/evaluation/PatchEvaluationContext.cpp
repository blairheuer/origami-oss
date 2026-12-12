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

#include "PatchEvaluationContext.h"

#include <EngineConfig/EngineConfig.h>
#include <EngineConfig/IPatchEvaluationContextEngineConfig.h>
#include <diamond/DEReport/DEReport.h>
#include <diamond/core/didentifier.h>
#include <diamond/foundation/Bluetooth_generated.h>
#include <diamond/foundation/ExecPatch.h>
#include <diamond/foundation/LayerValueUtils.h>
#include <diamond/foundation/Loop.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/client_state.h>
#include <diamond/foundation/mouse_cursor_generated.h>
#include <diamond/foundation/render_capture_generated.h>
#include <diamond/foundation/render_haptic_generated.h>
#include <diamond/foundation/render_layer.h>
#include <diamond/foundation/render_sound_generated.h>
#include <diamond/foundation/renderer_browser.h>
#include <diamond/foundation/value.h>
#include <diamond/foundation/wire_editor_generated.h>
#include <diamond/foundation/wire_renderer_generated.h>
#include <folly/MapUtil.h>
#include <folly/container/F14Set.h>
#include "../core/IPatchEvaluationContextResourceManager.h"
#include "../execution/ExecComponentInstance.h"
#include "../execution/ExecPatchContainer.h"
#include "../promise/SharedAsyncPromiseStore.h"
#include "../renderer/IRenderStateProvider.h"
#include "../renderer/RendererPatchInfo.h"
#include "../resource/ResourceManager.h"
#include "EvalBuiltinInstance.h"
#include "EvalContainer.h"
#include "EvalContainerInstance.h"
#include "EvalContainerRunLoop.h"
#include "EvalEventManager.h"
#include "EvalFrameState.h"
#include "EvalPort.h"
#include "IPatchEvaluationContextEvaluator.h"
#include "VirtualSublayerUtils.h"

namespace diamond::engine {
PatchEvaluationContext::PatchEvaluationContext(
    const PatchID identifier,
    const PatchIndexPath& containerPatchIndexPath,
    const EvalContainerInstance* containerInstance,
    EvalContainer* const parentContainer,
    EvaluationObserver* const containerObserver,
    EvalBuiltinInstance* const instanceEvalPatch,
    IPatchEvaluationContextEvaluator* const evaluator,
    const ClientState* const clientState,
    const EvalFrameState* const evalFrameState,
    EvalEventManager* const evalEventManager,
    const IRenderStateProvider* const renderStateProvider,
    RendererPatchInfo* const nextRendererPatchInfo,
    ResourceManager* const resourceManager,
    folly::F14FastSet<PortID>& errorPatches,
    const LoopCount /* loopCount */,
    const LoopCount previousLoopCount)
    : identifier_(identifier),
      containerPatchIndexPath_(containerPatchIndexPath),
      containerInstance_(containerInstance),
      instanceEvalPatch_(instanceEvalPatch),
      evaluator_(evaluator),
      clientState_(clientState),
      evalFrameState_(evalFrameState),
      evalEventManager_(evalEventManager),
      renderStateProvider_(renderStateProvider),
      nextRendererPatchInfo_(nextRendererPatchInfo),
      resourceManager_(resourceManager),
      errorPatches_(errorPatches),
      parentContainer_(parentContainer),
      containerObserver_(containerObserver),
      previousLoopCount_(previousLoopCount) {}

bool PatchEvaluationContext::isVirtualSublayerPath(
    const PatchIndexPath& path) const {
  return containerInstance_->isVirtualSublayerID(path.lastPatchID());
}

const std::vector<PatchIndexPath>& PatchEvaluationContext::virtualSublayerPaths(
    void) const {
  // Compute sublayer paths, if needed
  if (!sublayerPaths_.has_value()) {
    if (const auto& execComponentInstance =
            containerInstance_->execComponentInstance()) {
      sublayerPaths_ = virtualSublayerComputeSublayerPaths(
          execComponentInstance->sublayerIDs(), parentContainer_);
    } else {
      sublayerPaths_ = std::vector<PatchIndexPath>();
    }
  }
  return *sublayerPaths_;
}

const PatchIndexPath&
PatchEvaluationContext::patchIndexPathForVirtualSublayerLoopIndex(
    const LoopIndex loopIndex) const {
  const auto& sublayerPaths = virtualSublayerPaths();
  return loopIndex < sublayerPaths.size() ? sublayerPaths.at(loopIndex)
                                          : emptyPatchIndexPath();
}

#pragma mark - IPatchEvaluationContext

const Loop& PatchEvaluationContext::readLoop(PortTag tag) const {
  const EvalPort* instancePort = instanceEvalPatch_->inputPortWithTag(tag);
  return instancePort ? instancePort->readLoop() : nullLoop();
}

PatchIndexPath PatchEvaluationContext::layerPatchIndexPathFromLoop(
    const Loop& loop,
    const LoopIndex loopIndex) const {
  const Value& layerValue = valueAtLoopIndex(loop, loopIndex);

  // Note: The layerValue should already be a PatchIndexPath, assuming the
  // port is a layer port, if not, it would come back as some other value.
  // Force this to a PatchIndexPath just to be safe; it will be a no-op if
  // it is already one.
  auto patchIndexPath = patchIndexPathForLayerValue(
      layerValue,
      containerPatchIndexPath_,
      containerInstance_->containerRootLayerIDs(),
      containerInstance_->isLoopable(),
      loopIndex);
  if (isVirtualSublayerPath(patchIndexPath)) {
    patchIndexPath = patchIndexPathForVirtualSublayerLoopIndex(
        patchIndexPath.lastLoopIndex());
  }
  return patchIndexPath;
}

size_t PatchEvaluationContext::inputCount(void) const {
  // NOTE: If instances no longer represent port count variance, this needs
  // updating.
  return instanceEvalPatch_->inputs().size();
}

const Loop& PatchEvaluationContext::readLoopInputAtIndex(size_t index) const {
  const auto& inputs = instanceEvalPatch_->inputs();
  if (index >= inputs.size()) {
    return nullLoop();
  }
  return inputs.at(index).readLoop();
}

const TypeInfo& PatchEvaluationContext::inputTypeInfoAtIndex(
    size_t index) const {
  const auto& inputs = instanceEvalPatch_->inputs();
  if (index >= inputs.size()) {
    return nullTypeInfo();
  }
  return inputs.at(index).execPort()->typeInfo();
}

const TypeInfo& PatchEvaluationContext::inputTypeInfo(PortTag tag) const {
  const EvalPort* instancePort = instanceEvalPatch_->inputPortWithTag(tag);
  if (!instancePort) {
    DEReportMustFix(
        "Attempted to get type info of input port with tag %llu that does not exist.",
        tag);
    return nullTypeInfo();
  }
  return instancePort->execPort()->typeInfo();
}

bool PatchEvaluationContext::inputExistsWithTag(PortTag tag) const {
  return instanceEvalPatch_->inputPortWithTag(tag) != nullptr;
}

bool PatchEvaluationContext::isDirtyAtLoopIndex(
    const PortTag tag,
    const LoopIndex loopIndex) const {
  const EvalPort* instancePort = instanceEvalPatch_->inputPortWithTag(tag);
  return isDirty(instancePort, loopIndex);
}

bool PatchEvaluationContext::isDirtyAtInputIndexLoopIndex(
    const size_t index,
    const LoopIndex loopIndex) const {
  const auto& inputs = instanceEvalPatch_->inputs();
  if (index >= inputs.size()) {
    return false;
  }
  return isDirty(&(inputs.at(index)), loopIndex);
}

bool PatchEvaluationContext::anyInputDirty(void) const {
  return instanceEvalPatch_->inputIsDirtyOrMainHasChanged(frameNumber());
}

bool PatchEvaluationContext::isDirty(
    const EvalPort* instancePort,
    const LoopIndex loopIndex) const {
  // Dirty if the port exists and a new loop index or the port is dirty.
  return instancePort &&
      (loopIndex >= previousLoopCount_ || instancePort->isDirty(frameNumber()));
}

const Loop& PatchEvaluationContext::readOutputLoop(const PortTag tag) const {
  const EvalPort* instancePort = instanceEvalPatch_->outputPortWithTag(tag);
  return instancePort ? instancePort->readLoop() : nullLoop();
}

Loop PatchEvaluationContext::copyOutputLoop(
    const PortTag tag,
    const LoopCount loopCount) const {
  const EvalPort* instancePort = instanceEvalPatch_->outputPortWithTag(tag);
  if (instancePort == nullptr) {
    // If we cannot find the port, then it is likely an older version
    // of the patch that does not have it. We need to make sure to return
    // a loop of the right size since callers expect it to be sized
    // properly. We arbitrarily choose a default to fill with something.
    return Loop(loopCount, Value::defaultValue(Type::FLOAT));
  }

  Loop result = instancePort->readLoop();
  // Resize, filling with default value, if necessary.
  if (result.size() != loopCount) {
    result.resize(loopCount, instancePort->execPort()->defaultValue().at(0));
  }
  return result;
}

void PatchEvaluationContext::writeLoop(const PortTag tag, Loop loop) {
  EvalPort* instancePort = instanceEvalPatch_->outputPortWithTag(tag);
  if (instancePort == nullptr) {
    // Attempt to write loop to port that does not exist. The patch likely needs
    // upgrade.
    return;
  }

  instancePort->writeLoop(std::move(loop), frameNumber(), containerObserver_);
}

size_t PatchEvaluationContext::outputCount(void) const {
  // NOTE: If instances no longer represent port count variance, this needs
  // updating.
  return instanceEvalPatch_->outputs().size();
}

void PatchEvaluationContext::writeLoopOutputAtIndex(
    const size_t index,
    Loop loop) {
  auto& outputs = instanceEvalPatch_->outputs();
  if (index >= outputs.size()) {
    // Attempt to write loop to port that does not exist. The patch likely needs
    // upgrade.
    return;
  }

  // Write directly since we have the whole loop. Do not store in outputLoops_.
  outputs.at(index).writeLoop(
      std::move(loop), frameNumber(), containerObserver_);
}

const TypeInfo& PatchEvaluationContext::outputTypeInfo(PortTag tag) const {
  const EvalPort* instancePort = instanceEvalPatch_->outputPortWithTag(tag);
  if (instancePort == nullptr) {
    DEReportMustFix(
        "Attempted to get type info of output port with tag %llu that does not exist.",
        tag);
    return nullTypeInfo();
  }
  return instancePort->execPort()->typeInfo();
}

bool PatchEvaluationContext::outputExistsWithTag(PortTag tag) const {
  return instanceEvalPatch_->outputPortWithTag(tag) != nullptr;
}

PortTag PatchEvaluationContext::outputTagAtIndex(const size_t index) const {
  const auto& outputs = instanceEvalPatch_->outputs();
  if (index >= outputs.size()) {
    return (PortTag)0;
  }
  return outputs.at(index).tag();
}

void PatchEvaluationContext::updateTextInputStatus(
    const PatchIndexPath& patchIndexPath,
    const String& text,
    const KeyboardType keyboardType,
    const KeyboardTheme theme,
    const bool spellcheck) {
  evaluator_->setTextInputStatus(
      {
          .editingTextLayerPath = patchIndexPath,
          .currentText = text,
          .keyboard = keyboardType,
          .theme = theme,
          .spellcheck = spellcheck,
      },
      frameNumber());
}

void PatchEvaluationContext::clearTextInputStatus(void) {
  evaluator_->setTextInputStatus({}, frameNumber());
}

const RendererTextInputStatus& PatchEvaluationContext::textInputStatus(
    void) const {
  return evaluator_->textInputStatus();
}

PatchIndexPath PatchEvaluationContext::patchIndexPathAtLoopIndex(
    const LoopIndex loopIndex) const {
  return containerPatchIndexPath_.child(identifier_, loopIndex);
}

const TypeInfo& PatchEvaluationContext::typeInfo(void) const {
  return instanceEvalPatch_->instanceExecPatch()->typeInfo();
}

const LoopCount PatchEvaluationContext::loopCount(void) const {
  return instanceEvalPatch_->loopCount();
}

FrameNumber PatchEvaluationContext::frameNumber(void) const {
  return evalFrameState_->frameNumber();
}

Float PatchEvaluationContext::frameRate(void) const {
  return evalFrameState_->frameRate();
}

Float PatchEvaluationContext::frameTime(void) const {
  return evalFrameState_->frameTime();
}

Float PatchEvaluationContext::frameDeltaTime(void) const {
  return evalFrameState_->frameDeltaTime();
}

bool PatchEvaluationContext::isFirstFrame(void) const {
  return frameNumber() == 1;
}

bool PatchEvaluationContext::isPrimaryEvaluator(void) const {
  return evaluator_->isPrimaryEvaluator();
}

bool PatchEvaluationContext::isPreviewEvaluator(void) const {
  return evaluator_->isPreviewEvaluator();
}

bool PatchEvaluationContext::addConsoleMessage(WireConsoleMessage message) {
  // Only the primary evaluator logs; previews and other evaluators run the same
  // patches.
  if (!isPrimaryEvaluator()) {
    return false;
  }
  evaluator_->addConsoleLogMessage(std::move(message));
  return true;
}

void PatchEvaluationContext::consoleLog(
    const std::string& message,
    const LogType type) {
  // Patches that log (namely the JavascriptPatch) are currently not looped,
  // so we can just log with the 0th loop index.
  const bool logged = addConsoleMessage((WireConsoleMessage){
      .patchPath = patchIndexPathAtLoopIndex(0),
      .message = message,
      .type = type,
  });
  if (logged && type == LogType::ERROR) {
    errorPatches_.insert(identifier_);
  }
}

void PatchEvaluationContext::consoleLogMessages(
    const std::vector<WireConsoleMessage>& logs) {
  evaluator_->addConsoleLogMessages(logs);
}

void PatchEvaluationContext::consoleLogValue(
    const std::string& message,
    const std::string& valueType,
    const int64_t loopIndex) {
  addConsoleMessage((WireConsoleMessage){
      .patchPath = patchIndexPathAtLoopIndex(0),
      .message = message,
      .type = LogType::INFO,
      .loopIndex = loopIndex,
      .valueType = valueType,
  });
}

void PatchEvaluationContext::scheduleOnRunLoopNextFrame(void) {
  instanceEvalPatch_->scheduleOnRunLoopNextFrame(frameNumber());
}

void PatchEvaluationContext::requestReset(void) {
  evaluator_->shouldResetOnNextStep();
}

void PatchEvaluationContext::addVirtualTouchesForNextFrame(
    std::vector<Touch> touches) {
  evaluator_->addVirtualTouchesForNextFrame(std::move(touches));
}

const IPatchEvaluationContextEngineConfig* const PatchEvaluationContext::config(
    void) const {
  return evaluator_->engineConfig();
}

PatchState* PatchEvaluationContext::stateAtLoopIndex(
    const LoopIndex loopIndex) const {
  return instanceEvalPatch_->patchStateForLoopIndex(loopIndex);
}

std::shared_ptr<SharedAsyncPromise>
PatchEvaluationContext::sharedAsyncPromiseForKey(
    const std::shared_ptr<const SharedAsyncPromiseKey>& key,
    const MakeSharedAsyncPromiseFn& makeSharedAsyncPromiseFn) {
  return evaluator_->sharedAsyncPromiseStore()->promiseForKey(
      key, makeSharedAsyncPromiseFn);
}

std::shared_ptr<IPatchEvaluationContextResourceManager>
PatchEvaluationContext::resourceManager(void) const {
  return std::static_pointer_cast<IPatchEvaluationContextResourceManager>(
      evaluator_->resourceManager());
}

Value PatchEvaluationContext::addResource(
    const std::shared_ptr<const Resource>& resource,
    const ID identifier) {
  if (resource == nullptr) {
    return nullValue();
  }

  ID valueID = identifier;
  if (identifier == IDInvalid) {
    valueID = DIdentifierCreate();
  }

  resourceManager_->addResource(valueID, resource);
  return Value(valueID, resource->type());
}

const std::shared_ptr<const Resource>& PatchEvaluationContext::getResource(
    const ID resourceID) const {
  return resourceManager_->getResource(resourceID);
}

const std::shared_ptr<diamond::network::INetworkRequestManager>&
PatchEvaluationContext::networkRequestManager(void) const {
  return evaluator_->networkRequestManager();
}

js::JSIRuntime* PatchEvaluationContext::javascriptRuntime(void) const {
  return evaluator_->javascriptRuntime();
}

const std::string& PatchEvaluationContext::getJavascriptScript(
    const ID resourceID,
    std::string* outError) const {
  return resourceManager_->getJavascriptScript(resourceID, outError);
}

bool PatchEvaluationContext::ensureDataInMemoryForResourceFile(
    const std::shared_ptr<ResourceFile>& file) const {
  return resourceManager_->ensureDataInMemoryForResourceFile(file);
}

ID PatchEvaluationContext::getCapturedResourceID(
    const PatchIndexPath& recorderPath,
    const uint16_t captureRequestNum) const {
  return evaluator_->capturedResource(recorderPath, captureRequestNum);
}

const RenderLayer& PatchEvaluationContext::getLayerMustCheckIfValid(
    const PatchIndexPath& path) const {
  return renderStateProvider_->getLayerMustCheckIfValid(path);
}

const PatchIndexPath& PatchEvaluationContext::getRootLayerPath(void) const {
  return renderStateProvider_->rootHierarchy().layerPath;
}

const RenderLayerHierarchy& PatchEvaluationContext::rootRenderLayerHierarchy(
    void) const {
  return renderStateProvider_->rootHierarchy();
}

const std::vector<Touch>& PatchEvaluationContext::touches(void) const {
  return clientState_->touches;
}

const std::vector<Touch>& PatchEvaluationContext::trackpadTouches(void) const {
#if DEBUG
  if (!instanceEvalPatch_->observesEvent(
          PatchObservedEvent::ClientTrackpadTouches)) {
    DEReportMustFix(
        "Patch must observe ClientTrackpadTouches to call trackpadTouches().");
  }
#endif
  return clientState_->trackpadTouches;
}

const std::vector<std::string>& PatchEvaluationContext::keysDown(void) const {
  return clientState_->keysDown;
}

const ClientButtons& PatchEvaluationContext::clientButtons(void) const {
  return clientState_->clientButtons;
}

const std::optional<RendererMotionInfo>& PatchEvaluationContext::motion(
    void) const {
#if DEBUG
  if (!instanceEvalPatch_->observesEvent(
          PatchObservedEvent::ClientMotionData)) {
    DEReportMustFix("Patch must observe ClientMotionData to call motion().");
  }
#endif
  return clientState_->motion;
}

const std::optional<RendererMotionInfo>&
PatchEvaluationContext::headphoneMotion(void) const {
#if DEBUG
  // If you call this, you must observe motion data.
  assert(
      instanceEvalPatch_->observesEvent(PatchObservedEvent::ClientMotionData));
#endif
  return clientState_->headphoneMotion;
}

const std::optional<Touch>& PatchEvaluationContext::mousePosition(void) const {
#if DEBUG
  if (!instanceEvalPatch_->observesEvent(PatchObservedEvent::ClientMouseData)) {
    DEReportMustFix(
        "Patch must observe ClientMouseData to call mousePosition().");
  }
#endif
  return clientState_->mousePosition;
}

const std::vector<Touch>& PatchEvaluationContext::mouseHovers(void) const {
  return clientState_->mouseHovers;
}

const FloatVec2& PatchEvaluationContext::mouseScrollingDelta(void) const {
#if DEBUG
  if (!instanceEvalPatch_->observesEvent(PatchObservedEvent::ClientMouseData)) {
    DEReportMustFix(
        "Patch must observe ClientMouseData to call mouseScrollingDelta().");
  }
#endif
  return clientState_->mouseScrollingDelta;
}

const std::optional<GameController>& PatchEvaluationContext::gameController(
    void) const {
  return clientState_->gameController;
}

const PhotoLibrary& PatchEvaluationContext::photoLibrary(void) const {
#if DEBUG
  if (!instanceEvalPatch_->observesEvent(
          PatchObservedEvent::ClientPhotoLibrary)) {
    DEReportMustFix(
        "Patch must observe ClientPhotoLibrary to call photoLibrary().");
  }
#endif
  return clientState_->photoLibrary;
}

const std::optional<DetectedFeature> PatchEvaluationContext::detectedFeatures(
    const PatchIndexPath& layerPath) const {
  return clientState_->detectedFeaturesForLayerPath(layerPath);
}

DeviceOrientation PatchEvaluationContext::deviceOrientation(void) const {
  return clientState_->deviceOrientation;
}

InterfaceOrientation PatchEvaluationContext::interfaceOrientation(void) const {
  return clientState_->interfaceOrientation;
}

const std::optional<TimedAssetInfo> PatchEvaluationContext::timedAsset(
    const PatchIndexPath& sourcePath) const {
  return folly::get_optional<std::optional>(
      clientState_->timedAssetInfos, sourcePath);
}

std::optional<MapViewOutput> PatchEvaluationContext::mapViewOutput(
    const PatchIndexPath& sourcePath) const {
  if (clientState_ == nullptr) {
    return std::nullopt;
  }
  return folly::get_optional<std::optional>(
      clientState_->mapViewOutputs, sourcePath);
}

const LocationInfo& PatchEvaluationContext::locationInfo(void) const {
  return clientState_->locationInfo;
}

std::optional<AudioMeteringInfo> PatchEvaluationContext::audioMetering(
    const PatchIndexPath& sourcePath) const {
  return folly::get_default(clientState_->audioMeteringInfos, sourcePath);
}

std::optional<AudioStreamingInfo> PatchEvaluationContext::audioStreaming(
    const PatchIndexPath& sourcePath) const {
  return folly::get_default(clientState_->audioStreamingInfos, sourcePath);
}

const std::optional<RendererTextInput>& PatchEvaluationContext::textInput(
    void) const {
  return clientState_->textInput;
}

const DeviceAppearance PatchEvaluationContext::deviceAppearance(void) const {
  return clientState_->appearance;
}

void PatchEvaluationContext::setImageDetectorRequest(
    const ImageDetectorRequest& request) {
  nextRendererPatchInfo_->setImageDetectorRequest(request);
}

void PatchEvaluationContext::addDataChannelRequest(DataChannelRequest request) {
  nextRendererPatchInfo_->addDataChannelRequest(std::move(request));
}

void PatchEvaluationContext::setAudioMeteringRequest(
    const PatchIndexPath& origin) {
  nextRendererPatchInfo_->setAudioMeteringRequest(origin);
}

const std::vector<DataChannelResponse>&
PatchEvaluationContext::dataChannelResponses(
    const PatchIndexPath& connectionID,
    const DataChannelEvent event) const {
  static std::vector<DataChannelResponse> emptyResponses;
  return folly::get_ref_default(
      clientState_->dataChannelResponses, connectionID, event, emptyResponses);
}

void PatchEvaluationContext::setNeedsGPS(void) {
  nextRendererPatchInfo_->setNeedsGPS();
}

void PatchEvaluationContext::setScanBTPeripherals(const bool scan) {
  nextRendererPatchInfo_->setScanBTPeripherals(scan);
}

const BluetoothInfo& PatchEvaluationContext::bluetoothInfo(void) const {
  return clientState_->bluetoothInfo;
}

void PatchEvaluationContext::setNeedsDeviceMotionData(void) {
  nextRendererPatchInfo_->setNeedsDeviceMotionData();
}

void PatchEvaluationContext::setNeedsHeadphoneMotionData(void) {
  nextRendererPatchInfo_->setNeedsHeadphoneMotionData();
}

void PatchEvaluationContext::setMouseCursorInfo(
    MouseCursorInfo mouseCursorInfo) {
  nextRendererPatchInfo_->setMouseCursorInfo(mouseCursorInfo);
}

void PatchEvaluationContext::addMediaCaptureSettings(
    CaptureSettings captureSettings) {
  nextRendererPatchInfo_->addMediaCaptureSettings(std::move(captureSettings));
}

void PatchEvaluationContext::addPlayingSoundSettings(
    SoundSettings soundSettings) {
  nextRendererPatchInfo_->addPlayingSoundSettings(std::move(soundSettings));
}

void PatchEvaluationContext::addHapticFeedbackSettings(
    HapticSettings hapticSettings) {
  nextRendererPatchInfo_->addHapticFeedbackSettings(std::move(hapticSettings));
}

void PatchEvaluationContext::setRendererBrowserInfo(
    RendererBrowserInfo rendererBrowserInfo) {
  nextRendererPatchInfo_->setRendererBrowserInfo(rendererBrowserInfo);
}

void PatchEvaluationContext::setInterfaceOrientationInfo(
    InterfaceOrientation defaultInterfaceOrientation,
    InterfaceOrientationMask supportedInterfaceOrientations) {
  nextRendererPatchInfo_->setInterfaceOrientationInfo(
      defaultInterfaceOrientation, supportedInterfaceOrientations);
}

void PatchEvaluationContext::setObservedLayerPath(
    const PatchIndexPath& layerPath,
    const LoopIndex loopIndex) {
  evalEventManager_->setObservedLayerPathForPatchInstanceLoopIndex(
      instanceEvalPatch_, loopIndex, layerPath, frameNumber());
}

void PatchEvaluationContext::addObservedLayerPath(
    const PatchIndexPath& layerPath,
    const LoopIndex loopIndex) {
  evalEventManager_->addObservedLayerPathForPatchInstanceLoopIndex(
      instanceEvalPatch_, loopIndex, layerPath, frameNumber());
}

void PatchEvaluationContext::clearObservedLayerPath(const LoopIndex loopIndex) {
  evalEventManager_->clearObservedLayerPathForPatchInstanceLoopIndex(
      instanceEvalPatch_, loopIndex, frameNumber());
}

void PatchEvaluationContext::setObservedConnection(
    const PatchIndexPath& connectionID,
    const LoopIndex loopIndex) {
  evalEventManager_->setObservedConnectionForPatchInstanceLoopIndex(
      instanceEvalPatch_, loopIndex, connectionID);
}

void PatchEvaluationContext::clearObservedConnection(
    const LoopIndex loopIndex) {
  evalEventManager_->clearObservedConnectionForPatchInstanceLoopIndex(
      instanceEvalPatch_, loopIndex);
}

void PatchEvaluationContext::setOpenURL(std::string url) const {
  nextRendererPatchInfo_->setOpenURL(std::move(url));
}

const OpenURLResponse& PatchEvaluationContext::openURLResponse(void) const {
  return clientState_->openURLResponse;
}

void PatchEvaluationContext::addSpeechSynthesisRequest(
    SpeechSynthesisRequest request) {
  nextRendererPatchInfo_->addSpeechSynthesisRequest(std::move(request));
}

const std::optional<SpeechSynthesisResponse>
PatchEvaluationContext::speechSynthesisResponse(
    const PatchIndexPath& path) const {
  for (const auto& response : clientState_->speechSynthesisResponses) {
    if (response.indexPath == path) {
      return response;
    }
  }
  return std::nullopt;
}

void PatchEvaluationContext::addWorldTrackingRequest(
    WorldTrackingRequest request) {
  nextRendererPatchInfo_->addWorldTrackingRequest(std::move(request));
}

const std::optional<WorldTrackingResponse>
PatchEvaluationContext::worldTrackingResponse(
    const PatchIndexPath& path) const {
  for (const auto& response : clientState_->worldTrackingResponses) {
    if (response.indexPath == path) {
      return response;
    }
  }
  return std::nullopt;
}
} // namespace diamond::engine
