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

#include <diamond/foundation/DataChannel_generated.h>
#include <diamond/foundation/IRenderLayerInfoGetter.h>
#include <diamond/foundation/IScriptingPatchEval.h>
#include <diamond/foundation/Loop.h>
#include <diamond/foundation/audio_metering_info.h>
#include <diamond/foundation/audio_streaming_info.h>
#include <diamond/foundation/device_info_generated.h>
#include <diamond/foundation/device_orientation_generated.h>
#include <diamond/foundation/keyboard_type_generated.h>
#include <diamond/foundation/location_info.h>
#include <diamond/foundation/log_generated.h>
#include <diamond/foundation/media_capture_generated.h>
#include <diamond/foundation/world_tracking_info_generated.h>
#include "../promise/SharedAsyncPromiseStore.h"

namespace diamond::js {
class JSIRuntime;
}

namespace diamond::network {
class INetworkRequestManager;
}

namespace diamond::engine {
class IPatchEvaluationContextEngineConfig;
class IPatchEvaluationContextResourceManager;
class SharedAsyncPromise;
class SharedAsyncPromiseKey;
class Resource;
struct BluetoothInfo;
struct CaptureSettings;
struct ClientButtons;
struct Face;
struct GameController;
struct HapticSettings;
struct MouseCursorInfo;
struct PatchIndexPath;
struct PatchState;
struct PatchIndexPath;
struct PhotoLibrary;
struct RendererBrowserInfo;
struct RendererMotionInfo;
struct RendererTextInput;
struct RendererTextInputStatus;
struct RenderLayer;
struct ResourceFile;
struct SoundSettings;
struct TimedAssetInfo;
struct Touch;
struct TypeInfo;
struct DetectedFeature;
struct ImageDetectorRequest;
struct MapViewOutput;
struct OpenURLResponse;
struct SpeechSynthesisRequest;
struct SpeechSynthesisResponse;

class IPatchEvaluationContext : public IRenderLayerInfoGetter,
                                public IScriptingPatchEval {
 public:
#pragma mark - Inputs/Reading

  /// Reads loop from input port with given tag.
  virtual const Loop& readLoop(PortTag tag) const = 0;

  /// Reads value from loop for loop index as layer PatchIndexPath,
  /// building path for local static layers and remapping if needed.
  virtual PatchIndexPath layerPatchIndexPathFromLoop(
      const Loop& layerLoop,
      const LoopIndex loopIndex) const = 0;

  /// The number of inputs.
  virtual size_t inputCount(void) const = 0;

  /// The loop of the input port at the given index.
  virtual const Loop& readLoopInputAtIndex(size_t index) const = 0;

  /// The type info of the input port at the given index.
  virtual const TypeInfo& inputTypeInfoAtIndex(size_t index) const = 0;

  /// The type info of the input port with the given tag.
  virtual const TypeInfo& inputTypeInfo(PortTag tag) const = 0;

  /// Whether an input exists with the given tag.
  virtual bool inputExistsWithTag(PortTag tag) const = 0;

  /// Whether the input port with the given tag is dirty at the given loop
  /// index. Note that an entire port is dirty, but sometimes there are new loop
  /// indices which we also consider dirty even if the port is not dirty, so we
  /// must call this method for each loop index instead of just getting dirty
  /// for the port.
  virtual bool isDirtyAtLoopIndex(const PortTag tag, const LoopIndex loopIndex)
      const = 0;

  /// Whether the input port at the given index is dirty for the given loop
  /// index.
  virtual bool isDirtyAtInputIndexLoopIndex(
      const size_t index,
      const LoopIndex loopIndex) const = 0;

  /// Whether any input port is dirty.
  virtual bool anyInputDirty(void) const = 0;

#pragma mark - Outputs/Writing

  /// Reads loop from output port with given tag.
  virtual const Loop& readOutputLoop(const PortTag tag) const = 0;

  /// Copies loop from output port with given tag and ensures specified size.
  virtual Loop copyOutputLoop(const PortTag tag, const LoopCount loopCount)
      const = 0;

  /// Writes loop to the output port with the given tag. Will mark the port as
  /// dirty if changed.
  virtual void writeLoop(const PortTag tag, Loop loop) = 0;

  /// The number of outputs.
  virtual size_t outputCount(void) const = 0;

  /// Writes the loop to the output at the given index.
  virtual void writeLoopOutputAtIndex(const LoopIndex index, Loop loop) = 0;

  /// The type info of the output port with the given tag.
  virtual const TypeInfo& outputTypeInfo(PortTag tag) const = 0;

  /// Whether an output exists with the given tag.
  virtual bool outputExistsWithTag(PortTag tag) const = 0;

  /// The tag for the output at the given index.
  virtual PortTag outputTagAtIndex(const size_t index) const = 0;

#pragma mark - Text Input

  /// Updates the current text input.
  virtual void updateTextInputStatus(
      const PatchIndexPath& patchIndexPath,
      const String& text,
      const KeyboardType keyboardType,
      const KeyboardTheme theme,
      const bool spellcheck) = 0;

  /// Clears out the current text input.
  virtual void clearTextInputStatus(void) = 0;

  /// Returns the current text input status.
  virtual const RendererTextInputStatus& textInputStatus(void) const = 0;

#pragma mark - Patch

  /// The path to this instance at the given loop index.
  virtual PatchIndexPath patchIndexPathAtLoopIndex(
      const LoopIndex loopIndex) const = 0;

  /// The type info of the current patch.
  virtual const TypeInfo& typeInfo(void) const = 0;

#pragma mark - Special For Loop Aware

  /// The max input loop size of the patch. Can only be called in loop aware
  /// patches.
  virtual const LoopCount loopCount(void) const = 0;

#pragma mark - Evaluation

  /// The evaluation frame number. Starts with 1.
  virtual FrameNumber frameNumber(void) const = 0;

  /// The frame rate of the system.
  virtual Float frameRate(void) const = 0;

  /// The evaluation frame time.
  virtual Float frameTime(void) const = 0;

  /// The time delta between evaluation frames.
  virtual Float frameDeltaTime(void) const = 0;

  /// Whether this is the first frame.
  virtual bool isFirstFrame(void) const = 0;

  /// Whether this is inside the primary evaluator.
  virtual bool isPrimaryEvaluator(void) const = 0;

  /// Whether this is inside a preview evaluator.
  virtual bool isPreviewEvaluator(void) const = 0;

  /// Log a message to the (Javascript) console.
  virtual void consoleLog(const std::string& message, const LogType type) = 0;

  /// Log a series of message to the (Javascript) console.
  virtual void consoleLogMessages(
      const std::vector<WireConsoleMessage>& logs) = 0;

  /// Log a value to the console: its text, its type, and its loop index (-1
  /// when the value isn't looped).
  virtual void consoleLogValue(
      const std::string& message,
      const std::string& valueType,
      const int64_t loopIndex) = 0;

  /// Request that evaluation reset.
  virtual void requestReset(void) = 0;

  /// Add a touch for the next frame.
  virtual void addVirtualTouchesForNextFrame(std::vector<Touch> touches) = 0;

#pragma mark - Run Loop

  /// Schedule this patch to run on the next run loop.
  virtual void scheduleOnRunLoopNextFrame(void) = 0;

#pragma mark - Config

  /// Returns the engine config.
  virtual const IPatchEvaluationContextEngineConfig* const config(
      void) const = 0;

#pragma mark - PatchState

  /// The PatchState for this current patch instance at the loop index.
  virtual PatchState* stateAtLoopIndex(const LoopIndex loopIndex) const = 0;

  /// Returns the shared async promise for the given key. If a callback function
  /// is provided, it will be called when an async promise does not exist in
  /// order to create it.
  virtual std::shared_ptr<SharedAsyncPromise> sharedAsyncPromiseForKey(
      const std::shared_ptr<const SharedAsyncPromiseKey>& key,
      const MakeSharedAsyncPromiseFn& makeSharedAsyncPromiseFn) = 0;

#pragma mark - Resources

  /// Returns the resource manager with a limited interface.
  virtual std::shared_ptr<IPatchEvaluationContextResourceManager>
  resourceManager(void) const = 0;

  /// Adds the provided resource to the resource manager and returns a value
  /// referencing it. optionally pass an identifier as the second parameter if
  /// you explicitly have an id for it.
  virtual Value addResource(
      const std::shared_ptr<const Resource>& resource,
      const ID identifier = IDInvalid) = 0;

  /// Returns the resource from the resource manager, if it exists.
  virtual const std::shared_ptr<const Resource>& getResource(
      const ID resourceID) const = 0;

  /// Returns the Javascript Runtime for Javascript patches.
  virtual js::JSIRuntime* javascriptRuntime(void) const = 0;

  /// Returns the Javascript script from the resource manager, if it exists.
  virtual const std::string& getJavascriptScript(
      const ID resourceID,
      std::string* outError) const = 0;

  /// Makes sure that the ResourceFile has its data available in memory.
  virtual bool ensureDataInMemoryForResourceFile(
      const std::shared_ptr<ResourceFile>& file) const = 0;

  /// Returns the identifier of the cpature resource for the recorder and
  /// capture request.
  virtual ID getCapturedResourceID(
      const PatchIndexPath& recorderPath,
      const uint16_t captureRequestNum) const = 0;

#pragma mark - Network

  /// Returns the resource manager with a limited interface.
  virtual const std::shared_ptr<diamond::network::INetworkRequestManager>&
  networkRequestManager(void) const = 0;

#pragma mark - Information From Renderer

  /// Returns the RenderLayer for the specified layer PatchIndexPath. This will
  /// always return a result, so the caller should check RenderLayer::isValid()
  /// on the result to know if it exists. One frame behind.
  [[nodiscard]] virtual const RenderLayer& getLayerMustCheckIfValid(
      const PatchIndexPath& path) const = 0;

  /// Returns the PatchIndexPath for the root layer.
  virtual const PatchIndexPath& getRootLayerPath(void) const = 0;

  /// Returns the root RenderLayerHierarchy.
  virtual const RenderLayerHierarchy& rootRenderLayerHierarchy(void) const = 0;

  /// Active screen touches or mouse clicks, if any.
  virtual const std::vector<Touch>& touches(void) const = 0;

  /// Active touches on a trackpad, if any.
  virtual const std::vector<Touch>& trackpadTouches(void) const = 0;

  /// Actively down keys, if any.
  virtual const std::vector<std::string>& keysDown(void) const = 0;

  /// State of device buttons (hardware or software).
  virtual const ClientButtons& clientButtons(void) const = 0;

  /// Motion information, if any.
  virtual const std::optional<RendererMotionInfo>& motion(void) const = 0;

  /// Headphone motion information, if any.
  virtual const std::optional<RendererMotionInfo>& headphoneMotion(
      void) const = 0;

  /// The position of the mouse, if any.
  virtual const std::optional<Touch>& mousePosition(void) const = 0;

  /// Active mouse hovers, if any.
  virtual const std::vector<Touch>& mouseHovers(void) const = 0;

  /// The change in scrolling of the mouse, if any.
  virtual const FloatVec2& mouseScrollingDelta(void) const = 0;

  /// State from the game controller, if any.
  virtual const std::optional<GameController>& gameController(void) const = 0;

  /// State of the user photo library.
  virtual const PhotoLibrary& photoLibrary(void) const = 0;

  /// Actively detected features (faces), if any.
  virtual const std::optional<DetectedFeature> detectedFeatures(
      const PatchIndexPath& layerPath) const = 0;

  /// The current device orientation.
  virtual DeviceOrientation deviceOrientation(void) const = 0;

  /// The current interface orientation.
  virtual InterfaceOrientation interfaceOrientation(void) const = 0;

  /// State of timed asset (keyframes and videos) for given PatchIndexPath.
  virtual const std::optional<TimedAssetInfo> timedAsset(
      const PatchIndexPath& sourcePath) const = 0;

  virtual std::optional<MapViewOutput> mapViewOutput(
      const PatchIndexPath& sourcePath) const = 0;

  /// State of audio metering.
  virtual std::optional<AudioMeteringInfo> audioMetering(
      const PatchIndexPath& sourcePath) const = 0;

  /// State of audio streaming.
  virtual std::optional<AudioStreamingInfo> audioStreaming(
      const PatchIndexPath& sourcePath) const = 0;

  /// State of current location.
  virtual const LocationInfo& locationInfo(void) const = 0;

  /// Returns the current text input from renderer, if any.
  virtual const std::optional<RendererTextInput>& textInput(void) const = 0;

  virtual const DeviceAppearance deviceAppearance(void) const = 0;

  virtual const BluetoothInfo& bluetoothInfo(void) const = 0;

  /// Returns the DataChannelResponses for the given connectionID/event.
  virtual const std::vector<DataChannelResponse>& dataChannelResponses(
      const PatchIndexPath& connectionID,
      const DataChannelEvent event) const = 0;

  /// Returns the index path for a virtual sublayer on a given loop index.
  [[nodiscard]] virtual const PatchIndexPath&
  patchIndexPathForVirtualSublayerLoopIndex(
      const LoopIndex loopIndex) const = 0;

#pragma mark - Information For Renderer

  /// Sets that we need image detection.
  virtual void setImageDetectorRequest(const ImageDetectorRequest& request) = 0;

  /// Adds a DataChannelRequest.
  virtual void addDataChannelRequest(DataChannelRequest request) = 0;

  virtual void setAudioMeteringRequest(const PatchIndexPath& origin) = 0;

  /// Sets that we need the GPS.
  virtual void setNeedsGPS(void) = 0;

  /// Sets that we need to scan for Bluetooth peripherals.
  virtual void setScanBTPeripherals(const bool scan) = 0;

  /// Sets needsMotionData for device
  virtual void setNeedsDeviceMotionData(void) = 0;

  /// Sets needsMotionData for airpods
  virtual void setNeedsHeadphoneMotionData(void) = 0;

  /// Sets the current mouse cursor info. Overwrites previous info.
  virtual void setMouseCursorInfo(MouseCursorInfo mouseCursorInfo) = 0;

  /// Add settings for a media capture.
  virtual void addMediaCaptureSettings(CaptureSettings captureSettings) = 0;

  /// Add settings for a playing sound.
  virtual void addPlayingSoundSettings(SoundSettings soundSettings) = 0;

  /// Add settings for a haptic feedback.
  virtual void addHapticFeedbackSettings(HapticSettings hapticSettings) = 0;

  /// Sets the current browser info. Overwrites previous info.
  virtual void setRendererBrowserInfo(
      RendererBrowserInfo rendererBrowserInfo) = 0;

  /// Sets the default and supported interface orientation. Only the first
  /// per-frame is used.
  virtual void setInterfaceOrientationInfo(
      InterfaceOrientation defaultInterfaceOrientation,
      InterfaceOrientationMask supportedInterfaceOrientations) = 0;

  /// Sets the layer path as observed for the patch at the specified loop index.
  /// The type of observation depends on the which layer path event the
  /// PatchPrototype observes. This DOES remove other observed layer paths; this
  /// will be the only layer path observed.
  virtual void setObservedLayerPath(
      const PatchIndexPath& layerPath,
      const LoopIndex loopIndex) = 0;

  /// Adds the layer path as observed for the patch at the specified loop index.
  /// The type of observation depends on the which layer path event the
  /// PatchPrototype observes. This does NOT remove other observed layer paths;
  /// existing layer paths will still be observed.
  virtual void addObservedLayerPath(
      const PatchIndexPath& layerPath,
      const LoopIndex loopIndex) = 0;

  /// Clears the layer path as observed for this patch at the specified loop
  /// index. The type of observation depends on the which layer path event the
  /// PatchPrototype observes.
  virtual void clearObservedLayerPath(const LoopIndex loopIndex) = 0;

  /// Sets the connectionID as observed for the patch at the specified loop
  /// index.
  virtual void setObservedConnection(
      const PatchIndexPath& connectionID,
      const LoopIndex loopIndex) = 0;

  /// Clears the observed connectionID for this patch at the specified loop
  /// index.
  virtual void clearObservedConnection(const LoopIndex loopIndex) = 0;

  /// Sets a URL to be opened.
  virtual void setOpenURL(std::string url) const = 0;

  /// Returns success state of an attempt to open a given URL.
  virtual const OpenURLResponse& openURLResponse(void) const = 0;

  /// Adds a speech synthesis request for text-to-speech.
  virtual void addSpeechSynthesisRequest(SpeechSynthesisRequest request) = 0;

  /// Adds a world tracking request for AR world tracking.
  virtual void addWorldTrackingRequest(WorldTrackingRequest request) = 0;

  /// Returns the speech synthesis response for the given patch index path.
  virtual const std::optional<SpeechSynthesisResponse> speechSynthesisResponse(
      const PatchIndexPath& path) const = 0;

  /// Returns the world tracking response for the given patch index path.
  virtual const std::optional<WorldTrackingResponse> worldTrackingResponse(
      const PatchIndexPath& path) const = 0;
};
} // namespace diamond::engine
