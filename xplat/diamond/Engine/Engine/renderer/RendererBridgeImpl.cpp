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

#include "RendererBridgeImpl.h"

#include <fstream>

#include <EngineConfig/EngineConfig.h>
#include <diamond/core/didentifier_component_mapping.h>
#include <diamond/foundation/ImageResource.h>
#include <diamond/foundation/KeyframesResource.h>
#include <diamond/foundation/LottieResource.h>
#include <diamond/foundation/Model3DResource.h>
#include <diamond/foundation/SoundResource.h>
#include <diamond/foundation/VideoResource.h>
#include <diamond/foundation/client_state.h>
#include <diamond/foundation/resource_file.h>
#include <folly/MapUtil.h>
#include "../evaluation/IRendererBridgeEvalClientState.h"
#include "../evaluator/EvaluatorType.h"
#include "../evaluator/IRendererBridgeEvaluator.h"
#include "../logging/ctscan.h"
#include "../resource/ResourceManager.h"
#include "RendererPatchInfo.h"

#include <folly/Random.h>

// Initialize the ring buffer with a capacity of only the past 3 frames.
#define kRenderDiffsMaxCapacity 3

namespace diamond::engine {
RendererBridgeImpl::RendererBridgeImpl(
    const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
    std::shared_ptr<ResourceManager> resourceManager,
    std::shared_ptr<IRendererBridgeEvalClientState> evalClientState,
    std::shared_ptr<EngineConfig> config)
    : weakEvaluator_(evaluator),
      resourceManager_(std::move(resourceManager)),
      evalClientState_(std::move(evalClientState)),
      config_(std::move(config)) {}

void RendererBridgeImpl::addChannel(const ChannelPtr& channel) {
  assert(channel != nullptr);

  const ID clientID = folly::Random::rand32();

  {
    std::unique_lock writeLock(channelsClientsMutex_);
    channels_.emplace(clientID, channel);
    clients_.push_back(clientID);
  }

  std::weak_ptr<RendererBridgeImpl> weakThis = shared_from_this();
  channel->onReceive(
      [weakThis,
       clientID](const std::shared_ptr<const WireRendererRequest>& request) {
        if (auto strongThis = weakThis.lock()) {
          strongThis->onReceive(clientID, request);
        }
      });

  channel->onDisconnect([weakThis, clientID]() {
    if (auto strongThis = weakThis.lock()) {
      strongThis->onDisconnect(clientID);
    }
  });
}

void RendererBridgeImpl::removeChannel(const ChannelPtr& channel) {
  channel->disconnect();
}

uint64_t RendererBridgeImpl::identifier() {
  return reinterpret_cast<uint64_t>(this);
}

void RendererBridgeImpl::onReceive(
    const ID clientID,
    const std::shared_ptr<const WireRendererRequest>& request) {
  ChannelPtr channel = nullptr;
  {
    std::shared_lock readLock(channelsClientsMutex_);
    channel = folly::get_default(channels_, clientID);
  }
  if (channel == nullptr) {
    return;
  }

  if (auto strongEvaluator = weakEvaluator_.lock()) {
    processRequest(strongEvaluator, request, clientID, channel);
  }
}

void RendererBridgeImpl::onDisconnect(const ID clientID) {
  evalClientState_->clearClientState(clientID);

  {
    std::unique_lock writeLock(channelsClientsMutex_);
    clients_.remove(clientID);
    channels_.erase(clientID);
  }
}

void RendererBridgeImpl::processRequest(
    const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
    const std::shared_ptr<const WireRendererRequest>& request,
    const ID clientID,
    const ChannelPtr& channel) {
  DECTScanSetEnabled(request->measurePerformance);

  auto response = std::make_shared<WireRendererResponse>(WireRendererResponse({
      .requestId = request->requestId,
      .requestType = request->requestType,
  }));

  switch (request->requestType) {
    case WireRendererRequestType::GET_LAYERS:
      processGetLayersRequest(
          evaluator,
          request->getLayersRequest,
          response->getLayersResponse,
          channel);
      break;
    case WireRendererRequestType::GET_SOUNDS:
      processGetSoundsRequest(
          evaluator, request->getSoundsRequest, response->getSoundsResponse);
      break;
    case WireRendererRequestType::GET_MEDIA_CAPTURES:
      processGetMediaCapturesRequest(
          evaluator,
          request->getMediaCapturesRequest,
          response->getMediaCapturesResponse);
      break;
    case WireRendererRequestType::GET_RESOURCE:
      processGetResourceRequest(
          evaluator,
          request->getResourceRequest,
          response->getResourceResponse);
      break;
    case WireRendererRequestType::PUT_RESOURCE:
      processPutResourceRequest(
          evaluator,
          request->putResourceRequest,
          response->putResourceResponse);
      break;
    case WireRendererRequestType::STEP_FRAME:
      processStepRequest(
          evaluator, request->stepRequest, response->stepResponse);

      if (DECTScanEnabled()) {
        response->performanceMeasurements = DECTScan::getMetricsAndReset();
      }
      break;
    case WireRendererRequestType::UPDATE_CLIENT_STATE:
      processUpdateInputRequest(
          evaluator,
          request->updateInputRequest,
          response->setTouchesResponse,
          clientID);
      break;
    case WireRendererRequestType::FORCE_PRIMARY:
      // Deprecated
      break;
    case WireRendererRequestType::GET_CONFIG:
      processGetConfigRequest(
          evaluator, request->getConfigRequest, response->getConfigResponse);
      break;
    case WireRendererRequestType::SET_RENDER_DISABLED_ARTBOARDS:
      processSetRenderDisabledArtboardsRequest(
          evaluator, request->setRenderDisabledArtboardsRequest);
      break;
    case WireRendererRequestType::OBSERVE_EXECUTION:
      processObserveExecution(
          evaluator,
          request->observeExecutionRequest,
          response->observeExecutionResponse);
      break;
    case WireRendererRequestType::STOP_OBSERVING_EXECUTION:
      processStopObservingExecution(evaluator);
      break;
    case WireRendererRequestType::SNAPSHOT_EXECUTION:
      processSnapshotExecution(
          evaluator,
          request->snapshotExecutionRequest,
          response->snapshotExecutionResponse);
      break;
    case WireRendererRequestType::GET_GPS_SETTINGS:
      processGetGPSSettingsRequest(
          evaluator,
          request->getGPSSettingsRequest,
          response->getGPSSettingsResponse);
      break;
    case WireRendererRequestType::GET_MOTION_DATA_INFO:
      processGetMotionDataInfoRequest(
          evaluator,
          request->getMotionDataInfoRequest,
          response->getMotionDataInfoResponse);
      break;
    case WireRendererRequestType::GET_MOUSE_CURSOR:
      processGetMouseCursorRequest(
          evaluator,
          request->getMouseCursorRequest,
          response->getMouseCursorResponse);
      break;
    case WireRendererRequestType::GET_SPARK_PLAYER_INFO:
      break;
    case WireRendererRequestType::OPEN_URL:
      processGetOpenURLRequest(
          evaluator, request->getOpenURLRequest, response->getOpenURLResponse);
      break;
    case WireRendererRequestType::GET_SMART_GLASSES_INFO:
      break;
    case WireRendererRequestType::GET_DATA_CHANNEL_INFO:
      processDataChannelRequest(
          evaluator,
          request->getDataChannelRequest,
          response->getDataChannelResponse);
      break;
    case WireRendererRequestType::GET_BLUETOOTH_INFO:
      processBluetoothRequest(
          evaluator,
          request->getBluetoothRequest,
          response->getBluetoothResponse);
      break;
    case WireRendererRequestType::GET_SPEECH_SYNTHESIS_INFO:
      processSpeechSynthesisRequest(
          evaluator,
          request->getSpeechSynthesisRequest,
          response->getSpeechSynthesisResponse);
      break;
    case WireRendererRequestType::GET_WORLD_TRACKING_INFO:
      processWorldTrackingRequest(
          evaluator,
          request->getWorldTrackingRequest,
          response->getWorldTrackingResponse);
      break;
    case WireRendererRequestType::UNKNOWN:
      // Error
      break;
  }

  response->currentTime = DECTScanCurrentTime();

  channel->send(response);
}

void RendererBridgeImpl::processGetLayersRequest(
    const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
    WireGetLayersRequest const& request,
    WireGetLayersResponse& response,
    const ChannelPtr& channel) {
  const auto& info = evaluator->rendererPatchInfo();
  response.info = info.rendererBrowserInfo();
  response.engineFrameNumber = evaluator->frameNumber();
  response.textInput = evaluator->textInputStatus();
  response.deviceOrientationState = evaluator->getDeviceOrientationState();

  // If they say they've rendered frame 500, but we are only on frame 10 then it
  // is probably because the prototype has restarted. They renderer will need a
  // full response.
  const bool sendFullResponse = !request.partial ||
      request.lastRenderedFrame >= evaluator->frameNumber() ||
      request.lastRenderedFrame == 0;
  const FrameNumber requestFrameNumber =
      sendFullResponse ? 0 : request.lastRenderedFrame;
  if (channel->canAcceptPointers()) {
    response.renderStatePtr =
        evaluator->sparseRenderStateSinceFramePtr(requestFrameNumber);
  } else {
    response.renderState =
        evaluator->sparseRenderStateSinceFrame(requestFrameNumber);
  }
}

void RendererBridgeImpl::processGetSoundsRequest(
    const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
    WireGetSoundsRequest const& /* request */,
    WireGetSoundsResponse& response) {
  const auto& info = evaluator->rendererPatchInfo();
  response.sounds = info.playingSounds();
  response.haptics = info.playingHaptics();
}

void RendererBridgeImpl::processGetMediaCapturesRequest(
    const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
    WireGetMediaCapturesRequest const& /* request */,
    WireGetMediaCapturesResponse& response) {
  const auto& info = evaluator->rendererPatchInfo();
  response.mediaCaptures = info.mediaCaptures();
  response.needsPhotoLibrary = info.needsPhotoLibrary();
  response.imageDetectorRequests = info.imageDetectorRequests();
  response.audioMeteringRequests = info.audioMeteringRequests();
}

void RendererBridgeImpl::processGetGPSSettingsRequest(
    const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
    WireGetGPSSettingsRequest const& /* request */,
    WireGetGPSSettingsResponse& response) {
  const auto& info = evaluator->rendererPatchInfo();
  response.needsGPS = info.needsGPS();
}

void RendererBridgeImpl::processGetMotionDataInfoRequest(
    const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
    WireGetMotionDataInfoRequest const& /* request */,
    WireGetMotionDataInfoResponse& response) {
  const auto& info = evaluator->rendererPatchInfo();
  response.needsDeviceMotionData = info.needsDeviceMotionData();
  response.needsHeadphoneMotionData = info.needsHeadphoneMotionData();
}

void RendererBridgeImpl::processGetMouseCursorRequest(
    const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
    WireGetMouseCursorRequest const& /* request */,
    WireGetMouseCursorResponse& response) {
  const auto& info = evaluator->rendererPatchInfo();
  response.cursorInfo = info.mouseCursorInfo();
}

void RendererBridgeImpl::processDataChannelRequest(
    const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
    const WireGetDataChannelInfoRequest& /* request */,
    WireGetDataChannelInfoResponse& response) {
  const auto& info = evaluator->rendererPatchInfo();
  response.dataChannelInfo = info.dataChannelRequests();
}

void RendererBridgeImpl::processBluetoothRequest(
    const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
    const WireGetBluetoothInfoRequest& /* request */,
    WireGetBluetoothInfoResponse& response) {
  const auto& info = evaluator->rendererPatchInfo();
  response.scanPeripherals = info.scanBTPeripherals();
}

void RendererBridgeImpl::processSpeechSynthesisRequest(
    const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
    const WireGetSpeechSynthesisInfoRequest& /* request */,
    WireGetSpeechSynthesisInfoResponse& response) {
  const auto& info = evaluator->rendererPatchInfo();
  response.speechSynthesisRequests = info.speechSynthesisRequests();
}

void RendererBridgeImpl::processWorldTrackingRequest(
    const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
    const WireGetWorldTrackingInfoRequest& /* request */,
    WireGetWorldTrackingInfoResponse& response) {
  const auto& info = evaluator->rendererPatchInfo();
  response.worldTrackingRequests = info.worldTrackingRequests();
}

static inline ResourceFile configureFileForResponse_(
    const std::shared_ptr<ResourceFile>& file,
    const WireGetResourceRequest& request) {
  if (!request.includeData) {
    return file->withoutData();
  } else if (request.byteLimit == 0) {
    return *file;
  } else {
    return file->withDataInRange(request.byteOffset, request.byteLimit);
  }
}

void RendererBridgeImpl::processGetResourceRequest(
    const std::shared_ptr<IRendererBridgeEvaluator>&,
    const WireGetResourceRequest& request,
    WireGetResourceResponse& response) {
  // Default in case we do not set anything.
  response.opaque = IDInvalid;

  bool includeData = request.includeData;
  const auto& resource = resourceManager_->getResource(request.opaque);
  if (!resource) {
    std::cout << "Error: Unable to get resource " << request.opaque
              << " as it does not exist." << std::endl;
    return;
  }

  response.opaque = request.opaque;
  response.resourceSize = 0;

  if (resource->type() == Type::SPARK_EFFECT) {
    response.type = WireResourceType::SPARK_EFFECT;
    return;
  }

  const auto& file = resource->file();

  if (!includeData) {
    response.resourceSize = resourceManager_->resourceFileSize(file);
  } else if (!resourceManager_->ensureDataInMemoryForResourceFile(file)) {
    std::cout << "Error: Unable to get resource " << request.opaque
              << " because it cannot be loaded into memory." << std::endl;
    return;
  }

  switch (resource->type()) {
    case Type::IMAGE: {
      const auto& image = resourceAsImage(resource);
      response.type = WireResourceType::IMAGE;

      response.image.format = image->format();
      response.image.width = image->width();
      response.image.height = image->height();
      response.image.scale = image->scale();
      response.image.file = configureFileForResponse_(file, request);
      break;
    }

    case Type::VIDEO: {
      const auto& video = resourceAsVideo(resource);
      response.type = WireResourceType::VIDEO;

      response.video.container = video->container();
      response.video.width = video->width();
      response.video.height = video->height();
      response.video.file = configureFileForResponse_(file, request);
      break;
    }

    case Type::SOUND: {
      const auto& sound = resourceAsSound(resource);
      response.type = WireResourceType::SOUND;

      response.sound.container = sound->container();
      response.sound.file = configureFileForResponse_(file, request);
      break;
    }

    case Type::KEYFRAMES: {
      const auto& keyframes = resourceAsKeyframes(resource);
      response.type = WireResourceType::KEYFRAMES;

      response.keyframes.width = keyframes->width();
      response.keyframes.height = keyframes->height();
      response.keyframes.file = configureFileForResponse_(file, request);
      break;
    }

    case Type::SPARK_EFFECT:
      break;

    case Type::LOTTIE_ANIMATION: {
      const auto& animation = resourceAsLottie(resource);
      response.type = WireResourceType::LOTTIE_ANIMATION;
      response.lottie.file = configureFileForResponse_(file, request);
      response.lottie.width = animation->width();
      response.lottie.height = animation->height();
      response.lottie.duration = animation->duration();
      response.lottie.format = animation->format();
      break;
    }

    case Type::MODEL_3D: {
      const auto& model = resourceAsModel3D(resource);
      response.type = WireResourceType::MODEL_3D;
      response.model.file = configureFileForResponse_(file, request);
      response.model.format = model->format();
      break;
    }

    default: // Unsupported or unknown type.
      break;
  }
}

void RendererBridgeImpl::processPutResourceRequest(
    const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
    const WirePutResourceRequest& request,
    WirePutResourceResponse& response) {
  response.needsData = false;

  std::shared_ptr<const Resource> resource = nullptr;

  switch (request.type) {
    case WireResourceType::IMAGE: {
      auto file = std::make_shared<ResourceFile>(request.image.file);
      auto bookmark = std::make_shared<ResourceFile>(request.image.bookmark);

      resource = std::make_shared<const ImageResource>(
          "Captured Image",
          file,
          bookmark,
          request.image.format,
          request.image.width,
          request.image.height,
          request.image.scale);
      break;
    }

    case WireResourceType::VIDEO: {
      auto file = std::make_shared<ResourceFile>(request.video.file);
      auto bookmark = std::make_shared<ResourceFile>(request.video.bookmark);
      auto preview = std::make_shared<ResourceFile>(request.video.preview);

      resource = std::make_shared<const VideoResource>(
          "Recorded Video",
          file,
          bookmark,
          preview,
          request.video.container,
          request.video.duration,
          (size_t)request.video.width,
          (size_t)request.video.height);
      break;
    }

    case WireResourceType::SOUND: {
      auto file = std::make_shared<ResourceFile>(request.sound.file);
      auto bookmark = std::make_shared<ResourceFile>(request.sound.bookmark);

      resource = std::make_shared<const SoundResource>(
          "Recorded Sound",
          file,
          bookmark,
          request.sound.container,
          request.sound.duration);
      break;
    }

    case WireResourceType::SCRIPT:
    case WireResourceType::DATA_FILE:
    case WireResourceType::KEYFRAMES:
    case WireResourceType::SPARK_EFFECT:
    case WireResourceType::LOTTIE_ANIMATION:
    case WireResourceType::MODEL_3D:
      // TODO: error about not being supported
      return;
  }
  if (!resource) {
    return;
  }

  auto file = resource->file();

  // We need the data for the resource either directly provided to us by this
  // request or by being able to access the file in the cache. If neither of
  // these are true, we'll have to respond that we need data, so that the
  // renderer will resend this request with the data provided directly.
  bool dataAvailable = !file->data.empty();
  if (!dataAvailable) {
    const std::string& cacheFileName = file->cacheFileName;
    const std::string& cacheDirectory = config_->resourceCachePath();
    std::string path = cacheDirectory + "/" + cacheFileName;
    std::ifstream input(path, std::istream::ate | std::istream::binary);
    std::ifstream::pos_type fileSize = input.tellg();
    dataAvailable = fileSize > 0;
  }

  response.needsData = !dataAvailable;

  // Don't add if we do not have the data. The renderer will have to resend this
  // request with the data directly and then we will get past here and add the
  // resource.
  if (!dataAvailable) {
    // TODO: This is where we need to find some way to add the resource sooner
    // so we can have it immediately in the mobile client and just have a
    // placeholder on the desktop until it is fully transferred.
    return;
  }

  resourceManager_->addResource(request.opaque, resource);
  evaluator->addCapturedResource(
      request.recorderPath, request.captureRequestNum, request.opaque);
}

void RendererBridgeImpl::processStepRequest(
    const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
    const WireStepRequest& /* request */,
    WireStepResponse& /* response */) {
  // Ignore if paused
  if (evaluator->paused()) {
    return;
  }

  DECTScanFrameTimeMetricStart("engine");

  evaluator->stepFrame();

  DECTScanFrameTimeMetricEnd("engine");
}

void RendererBridgeImpl::processUpdateInputRequest(
    const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
    const WireRendererUpdateInputRequest& request,
    WireRendererSetTouchesResponse& /* response */,
    const ID clientID) {
  // Ignore input requests that are from a frame number ahead of the evaluator.
  // This can happen when we reset evaluation and get the input from the last
  // frame, which would result in the first frame of the reset evaluation
  // carrying over input from before the reset.
  if (request.frameNumber > evaluator->frameNumber()) {
    return;
  }

  ClientState clientState = (ClientState){
      .isPrimary = request.isPrimary,
      .keysDown = request.keysDown,
      .touches = request.currentTouches,
      .trackpadTouches = request.trackpadTouches,
      .mousePosition = request.mousePosition,
      .mouseHovers = request.mouseHovers,
      .mouseScrollingDelta = request.mouseScrollingDelta,
      .motion = request.motion,
      .headphoneMotion = request.headphoneMotion,
      .gameController = request.gameController,
      .deviceOrientation = request.deviceOrientation,
      .interfaceOrientation = request.interfaceOrientation,
      .locationInfo = request.locationInfo,
      .textInput = request.textInput,
      .audioMeteringInfos = request.audioMeteringInfos,
      .audioStreamingInfos = request.audioStreamingInfos,
      .timedAssetInfos = request.timedAssetInfos,
      .mapViewOutputs = request.mapViewOutputs,
      .photoLibrary = request.photoLibrary,
      .detectedFeatures = request.detectedFeatures,
      .appearance = request.appearance,
      .openURLResponse = request.openURLResponse,
      .dataChannelResponses = request.dataChannelResponses,
      .bluetoothInfo = request.bluetoothInfo,
      .speechSynthesisResponses = request.speechSynthesisResponses,
      .worldTrackingResponses = request.worldTrackingResponses,
  };

  if (request.clientButtons) {
    clientState.clientButtons = *request.clientButtons;
  }

  evalClientState_->setClientState(clientID, clientState);
}

void RendererBridgeImpl::processSetRenderDisabledArtboardsRequest(
    const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
    const WireSetRenderDisabledArtboardsRequest& request) {
  evaluator->setShouldRenderDisabledArtboards(
      request.shouldRenderDisabledArtboards);
}

void RendererBridgeImpl::processObserveExecution(
    const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
    const WireEvaluatorObserveExecutionRequest& request,
    WireEvaluatorObserveExecutionResponse& response) {
  // Map full loop ports into an unordered set.
  const folly::F14FastSet<PortID> fullLoopPorts(
      request.fullLoopPorts.begin(), request.fullLoopPorts.end());

  /*
   The first time this is called, we send back all dynamic port values. After
   that, we can optimize and only send back the *changed* values. We do this by
   having the Evaluator set up an observer context that records the changes as
   ports are written on future frames. It is safe to set up this observer
   context every frame - if it hasn't changed then it won't have any effect.
   */
  evaluator->setObservedValueContext(
      request.evaluatorID,
      request.instancePath,
      request.loopIndex,
      fullLoopPorts);

  /*
   Now that we've set up the context we can get the values and send them back.
   Usually this is just the changed values, but on the first observed frame (or
   when changing the observed instance) then it will be all dynamic values in
   that container.
   */
  evaluator->transferObservedValues(
      response.portValues,
      response.removedValues,
      response.loopedPortIDs,
      response.fullLoopValues,
      response.patchLoopCounts,
      response.layerLoopCounts,
      response.backwardsEdges,
      response.evaluationTimes);

  auto errorPatches = evaluator->getErrorPatches();
  for (const auto errorPatchID : errorPatches) {
    response.errorPatches.insert(errorPatchID);
  }

  response.consoleLogMessages = evaluator->getConsoleLogMessages();
}

void RendererBridgeImpl::processSnapshotExecution(
    const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
    const WireEvaluatorSnapshotExecutionRequest& request,
    WireEvaluatorSnapshotExecutionResponse& response) {
  auto snapshot = evaluator->snapshotObservedValues(
      request.evaluatorID,
      request.instancePath,
      request.loopIndex,
      request.fullLoopPorts);
  response.found = snapshot.has_value();
  response.frameNumber = evaluator->frameNumber();
  if (!snapshot) {
    return;
  }
  response.portValues = std::move(snapshot->portValues);
  response.fullLoopValues = std::move(snapshot->fullLoopValues);
  response.loopedPortIDs = std::move(snapshot->loopedPortIDs);
  response.patchLoopCounts = std::move(snapshot->patchLoopCounts);
  response.layerLoopCounts = std::move(snapshot->layerLoopCounts);
  const auto& errorPatches = evaluator->getErrorPatches();
  response.errorPatches.insert(errorPatches.begin(), errorPatches.end());
}

void RendererBridgeImpl::processStopObservingExecution(
    const std::shared_ptr<IRendererBridgeEvaluator>& evaluator) {
  evaluator->removeValueObserver();
}

void RendererBridgeImpl::processGetConfigRequest(
    const std::shared_ptr<IRendererBridgeEvaluator>& /* evaluator */,
    const WireGetConfigRequest& /* request */,
    WireGetConfigResponse& response) {
  // This asks for config generically, but only wants the RESOURCE_CACHE_PATH.
  response.config = Unstructured::Map{
      {diamond::engine::ConfigKeys::RESOURCE_CACHE_PATH,
       Unstructured(config_->resourceCachePath())},
  };
}

void RendererBridgeImpl::processGetOpenURLRequest(
    const std::shared_ptr<IRendererBridgeEvaluator>& evaluator,
    WireGetOpenURLRequest const& /* request */,
    WireGetOpenURLResponse& response) {
  const auto& info = evaluator->rendererPatchInfo();
  response.url = info.openURL();
}

} // namespace diamond::engine
