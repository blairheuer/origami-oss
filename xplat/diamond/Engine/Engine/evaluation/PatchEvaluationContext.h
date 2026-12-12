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

#include <optional>

#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/log_generated.h>
#include <diamond/foundation/touch.h>
#include <folly/container/F14Set-fwd.h>
#include "../evaluator/IPatchEvaluationContext.h"

namespace diamond::js {
class JSIRuntime;
}

namespace diamond::engine {
class EvalBuiltinInstance;
class EvalFrameState;
class EvalContainer;
class EvalContainerInstance;
class EvalEventManager;
class EvaluationObserver;
class ResourceManager;
class RendererPatchInfo;
class IRenderStateProvider;
class RenderStateBuilder;
class EvalPort;
class IPatchEvaluationContextEvaluator;
class SharedAsyncPromiseStore;
struct BluetoothInfo;
struct ClientState;
struct OpenURLResponse;

/// Context that is passed to patch prototypes from the normalized evaluator
/// to perform evaluation.
/// NOTE: Any pointers passed into this class must have their lifetimes managed
/// *outside* this class.
class PatchEvaluationContext final : public IPatchEvaluationContext {
 public:
  PatchEvaluationContext(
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
      const LoopCount previousLoopCount);
  ~PatchEvaluationContext() = default;

  /// Updates the loop index and patch state for the next loop index to
  /// evaluate.
  void updateForLoopEvaluation(const LoopIndex loopIndex);

 private:
  /// Adds the message to the console; false when this isn't the primary
  /// evaluator.
  bool addConsoleMessage(WireConsoleMessage message);
  // The identifier for this instance.
  const PatchID identifier_ = IDInvalid;

  // The path to the container of this patch.
  const PatchIndexPath& containerPatchIndexPath_;

  /// The container instance that we are being evaluated inside.
  const EvalContainerInstance* containerInstance_;

  // The EvalPatchBuiltin for this instance. This is always for processing
  // builtins.
  EvalBuiltinInstance* const instanceEvalPatch_;

  // The evaluator.
  IPatchEvaluationContextEvaluator* const evaluator_;

  // The current client state.
  const ClientState* const clientState_;

  // The current frame state.
  const EvalFrameState* const evalFrameState_;

  /// The eval layer event manager.
  EvalEventManager* const evalEventManager_;

  // The current render state.
  const IRenderStateProvider* const renderStateProvider_;

  // The renderer patch info output from evaluation.
  RendererPatchInfo* const nextRendererPatchInfo_;

  // The resource manager.
  ResourceManager* const resourceManager_;

  // The set of patches with errors this frame.
  folly::F14FastSet<PortID>& errorPatches_;

  /// The parent container.
  const EvalContainer* const parentContainer_;

  /// The container observer.
  EvaluationObserver* const containerObserver_;

  // The current loop index that is being evaluated.
  LoopIndex loopIndex_ = 0;

  // The number of times this patch instance was looped last time. Used to know
  // if loop indices are new this frame.
  LoopCount previousLoopCount_ = 0;

  /// Helper that checks dirty on a port.
  bool isDirty(const EvalPort* instancePort, const LoopIndex loopIndex) const;

  /// Tells if the patch index path is a virtual sublayer.
  [[nodiscard]] virtual bool isVirtualSublayerPath(
      const PatchIndexPath& path) const;

  /// Returns the virtual sublayer paths. Empty if no virtual sublayers.
  const std::vector<PatchIndexPath>& virtualSublayerPaths(void) const;

  /// If the patch has virtual sublayers, this vector stores their index paths.
  mutable std::optional<std::vector<PatchIndexPath>> sublayerPaths_ =
      std::nullopt;

 public:
#pragma mark - IPatchEvaluationContext

  const Loop& readLoop(PortTag tag) const override;
  PatchIndexPath layerPatchIndexPathFromLoop(
      const Loop& layerLoop,
      const LoopIndex loopIndex) const override;
  size_t inputCount(void) const override;
  const Loop& readLoopInputAtIndex(size_t index) const override;
  const TypeInfo& inputTypeInfoAtIndex(size_t index) const override;
  const TypeInfo& inputTypeInfo(PortTag tag) const override;
  bool inputExistsWithTag(PortTag tag) const override;
  bool isDirtyAtLoopIndex(const PortTag tag, const LoopIndex loopIndex)
      const override;
  bool isDirtyAtInputIndexLoopIndex(
      const size_t index,
      const LoopIndex loopIndex) const override;
  bool anyInputDirty(void) const override;
  const Loop& readOutputLoop(const PortTag tag) const override;
  Loop copyOutputLoop(const PortTag tag, const LoopCount loopCount)
      const override;
  void writeLoop(const PortTag tag, Loop loop) override;
  size_t outputCount(void) const override;
  void writeLoopOutputAtIndex(const size_t index, Loop loop) override;
  const TypeInfo& outputTypeInfo(PortTag tag) const override;
  bool outputExistsWithTag(PortTag tag) const override;
  PortTag outputTagAtIndex(const size_t index) const override;
  void updateTextInputStatus(
      const PatchIndexPath& patchIndexPath,
      const String& text,
      const KeyboardType keyboardType,
      const KeyboardTheme theme,
      const bool spellcheck) override;
  void clearTextInputStatus(void) override;
  const RendererTextInputStatus& textInputStatus(void) const override;
  PatchIndexPath patchIndexPathAtLoopIndex(
      const LoopIndex loopIndex) const override;
  const TypeInfo& typeInfo(void) const override;
  const LoopCount loopCount(void) const override;
  FrameNumber frameNumber(void) const override;
  Float frameTime(void) const override;
  Float frameDeltaTime(void) const override;
  Float frameRate(void) const override;
  bool isFirstFrame(void) const override;
  bool isPrimaryEvaluator(void) const override;
  bool isPreviewEvaluator(void) const override;
  void consoleLog(const std::string& message, const LogType) override;
  void consoleLogMessages(const std::vector<WireConsoleMessage>& logs) override;
  void consoleLogValue(
      const std::string& message,
      const std::string& valueType,
      const int64_t loopIndex) override;
  void scheduleOnRunLoopNextFrame(void) override;
  void requestReset(void) override;
  void addVirtualTouchesForNextFrame(std::vector<Touch> touches) override;
  const IPatchEvaluationContextEngineConfig* const config(void) const override;
  PatchState* stateAtLoopIndex(const LoopIndex loopIndex) const override;
  std::shared_ptr<SharedAsyncPromise> sharedAsyncPromiseForKey(
      const std::shared_ptr<const SharedAsyncPromiseKey>& key,
      const MakeSharedAsyncPromiseFn& makeSharedAsyncPromiseFn) override;
  std::shared_ptr<IPatchEvaluationContextResourceManager> resourceManager(
      void) const override;
  Value addResource(
      const std::shared_ptr<const Resource>& resource,
      const ID identifier = IDInvalid) override;
  const std::shared_ptr<const Resource>& getResource(
      ID resourceID) const override;
  js::JSIRuntime* javascriptRuntime(void) const override;
  const std::string& getJavascriptScript(
      const ID resourceID,
      std::string* outError) const override;
  bool ensureDataInMemoryForResourceFile(
      const std::shared_ptr<ResourceFile>& file) const override;
  ID getCapturedResourceID(
      const PatchIndexPath& recorderPath,
      const uint16_t captureRequestNum) const override;
  const std::shared_ptr<diamond::network::INetworkRequestManager>&
  networkRequestManager(void) const override;
  const RenderLayer& getLayerMustCheckIfValid(
      const PatchIndexPath& path) const override;
  const PatchIndexPath& getRootLayerPath(void) const override;
  const RenderLayerHierarchy& rootRenderLayerHierarchy(void) const override;
  const std::vector<Touch>& touches(void) const override;
  const std::vector<Touch>& trackpadTouches(void) const override;
  const std::vector<std::string>& keysDown(void) const override;
  const ClientButtons& clientButtons(void) const override;
  const std::optional<RendererMotionInfo>& motion(void) const override;
  const std::optional<RendererMotionInfo>& headphoneMotion(void) const override;
  const std::optional<Touch>& mousePosition(void) const override;
  const std::vector<Touch>& mouseHovers(void) const override;
  const FloatVec2& mouseScrollingDelta(void) const override;
  const std::optional<GameController>& gameController(void) const override;
  const PhotoLibrary& photoLibrary(void) const override;
  const std::optional<DetectedFeature> detectedFeatures(
      const PatchIndexPath& layerPath) const override;
  DeviceOrientation deviceOrientation(void) const override;
  InterfaceOrientation interfaceOrientation(void) const override;
  std::optional<AudioMeteringInfo> audioMetering(
      const PatchIndexPath& sourcePath) const override;
  std::optional<AudioStreamingInfo> audioStreaming(
      const PatchIndexPath& sourcePath) const override;
  const LocationInfo& locationInfo(void) const override;
  const std::optional<TimedAssetInfo> timedAsset(
      const PatchIndexPath& sourcePath) const override;
  std::optional<MapViewOutput> mapViewOutput(
      const PatchIndexPath& sourcePath) const override;
  const std::optional<RendererTextInput>& textInput(void) const override;
  const DeviceAppearance deviceAppearance(void) const override;
  void setNeedsGPS(void) override;
  const BluetoothInfo& bluetoothInfo(void) const override;
  void setScanBTPeripherals(const bool scan) override;
  void setNeedsDeviceMotionData(void) override;
  void setNeedsHeadphoneMotionData(void) override;
  void setMouseCursorInfo(MouseCursorInfo mouseCursorInfo) override;
  void setImageDetectorRequest(const ImageDetectorRequest& request) override;

  void addDataChannelRequest(DataChannelRequest request) override;
  void setAudioMeteringRequest(const PatchIndexPath& origin) override;
  const std::vector<DataChannelResponse>& dataChannelResponses(
      const PatchIndexPath& connectionID,
      const DataChannelEvent event) const override;
  const PatchIndexPath& patchIndexPathForVirtualSublayerLoopIndex(
      const LoopIndex loopIndex) const override;
  void addMediaCaptureSettings(CaptureSettings captureSettings) override;
  void addPlayingSoundSettings(SoundSettings soundSettings) override;
  void addHapticFeedbackSettings(HapticSettings hapticSettings) override;
  void setRendererBrowserInfo(RendererBrowserInfo rendererBrowserInfo) override;
  void setInterfaceOrientationInfo(
      InterfaceOrientation defaultInterfaceOrientation,
      InterfaceOrientationMask supportedInterfaceOrientations) override;
  void setObservedLayerPath(
      const PatchIndexPath& layerPath,
      const LoopIndex loopIndex) override;
  void addObservedLayerPath(
      const PatchIndexPath& layerPath,
      const LoopIndex loopIndex) override;
  void setObservedConnection(
      const PatchIndexPath& connectionID,
      const LoopIndex loopIndex) override;
  void clearObservedConnection(const LoopIndex loopIndex) override;
  void clearObservedLayerPath(const LoopIndex loopIndex) override;
  void setOpenURL(std::string url) const override;
  const OpenURLResponse& openURLResponse(void) const override;
  void addSpeechSynthesisRequest(SpeechSynthesisRequest request) override;
  const std::optional<SpeechSynthesisResponse> speechSynthesisResponse(
      const PatchIndexPath& path) const override;
  void addWorldTrackingRequest(WorldTrackingRequest request) override;
  const std::optional<WorldTrackingResponse> worldTrackingResponse(
      const PatchIndexPath& path) const override;
};
} // namespace diamond::engine
