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

#include "media_capture_patches.h"

#include <diamond/core/didentifier.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/media_capture.h>
#include <diamond/foundation/render_capture_generated.h>
#include <diamond/foundation/subtypes.h>
#include <folly/MapUtil.h>
#include "media_capture_state.h"

namespace diamond::engine {

enum Ports : PortTag {
  Enable = 1,
  CameraType = 2,
  Record = 3,
  CaptureImage = 4,
  Quality = 5,
  AudioFormatInput = 6,

  Stream = 10,
  Video = 11,
  Image = 12,
  Sound = 13,

  AudioMetering = 20,
  AudioFormatOutput = 21,
  AudioRawData = 22,
};

#pragma mark - Camera Patch

std::unique_ptr<PatchState> CameraPatch::initialState() const {
  return std::make_unique<CameraPatchState>();
}

void CameraPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopEnable = ctx.readLoop(Ports::Enable);
  const Loop& inputLoopCameraType = ctx.readLoop(Ports::CameraType);
  const Loop& inputLoopRecord = ctx.readLoop(Ports::Record);
  const Loop& inputLoopCaptureImage = ctx.readLoop(Ports::CaptureImage);
  const Loop& inputLoopQuality = ctx.readLoop(Ports::Quality);

  Loop outputLoopStream = ctx.copyOutputLoop(Ports::Stream, inputLoopCount);
  Loop outputLoopVideo = ctx.copyOutputLoop(Ports::Video, inputLoopCount);
  Loop outputLoopImage = ctx.copyOutputLoop(Ports::Image, inputLoopCount);

  bool needsScheduleOnRunLoopNextFrame = false;
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    auto* const state =
        static_cast<CameraPatchState*>(ctx.stateAtLoopIndex(loopIndex));

    PatchIndexPath recorderPath = ctx.patchIndexPathAtLoopIndex(loopIndex);

    const bool enabled = valueAtLoopIndex(inputLoopEnable, loopIndex);
    uint16_t nextRequestNum = state->nextRequestNum_;

    // Stream
    ID streamID = IDInvalid;
    if (enabled) {
      const enum CameraType desiredCamera =
          static_cast<enum CameraType>(static_cast<Integer>(
              valueAtLoopIndex(inputLoopCameraType, loopIndex)));
      if (desiredCamera == CameraType::FrontFacing) {
        if (ctx.isPrimaryEvaluator()) {
          streamID = cameraVideoStreamFrontCameraID;
        } else {
          streamID = cameraVideoStreamUnavailableFrontID;
        }
      } else if (desiredCamera == CameraType::RearFacing) {
        if (ctx.isPrimaryEvaluator()) {
          streamID = cameraVideoStreamRearCameraID;
        } else {
          streamID = cameraVideoStreamUnavailableRearID;
        }
      } else {
        // Should only happen if someone plugs something invalid into the
        // direction port.
        streamID = cameraVideoStreamUnavailableDirectionID;
      }
      state->cameraType_ = desiredCamera;
    } else {
      streamID = cameraVideoStreamDisabledID;
      state->cameraType_ = CameraType::None;
    }
    if (streamID != state->streamID_) {
      outputLoopStream[loopIndex] = Value::Video(streamID);
      state->streamID_ = streamID;
    }

    // Video
    uint16_t recordVideoRequestNum = state->recordVideoRequestNum_;
    uint16_t lastRecordVideoRequestNum = state->lastRecordVideoRequestNum_;
    const bool record = enabled && valueAtLoopIndex(inputLoopRecord, loopIndex);
    if (record && !recordVideoRequestNum) {
      recordVideoRequestNum = nextRequestNum++;
    } else if (!record && recordVideoRequestNum) {
      lastRecordVideoRequestNum = recordVideoRequestNum;
      recordVideoRequestNum = 0;
    }

    const ID videoID =
        ctx.getCapturedResourceID(recorderPath, lastRecordVideoRequestNum)
        ?: state->videoID_;
    if (videoID != state->videoID_) {
      outputLoopVideo[loopIndex] = Value::Video(videoID);
      state->videoID_ = videoID;
    }

    state->recordVideoRequestNum_ = recordVideoRequestNum;
    state->lastRecordVideoRequestNum_ = lastRecordVideoRequestNum;

    // Image

    uint16_t captureImageRequestNum = state->captureImageRequestNum_;
    uint16_t lastCaptureImageRequestNum = state->lastCaptureImageRequestNum_;
    const bool captureImage = enabled &&
        valueAtLoopIndex(inputLoopCaptureImage, loopIndex) &&
        ctx.isDirtyAtLoopIndex(Ports::CaptureImage, loopIndex);
    if (captureImage) {
      captureImageRequestNum = nextRequestNum++;
    } else if (captureImageRequestNum) {
      lastCaptureImageRequestNum = captureImageRequestNum;
      captureImageRequestNum = 0;
    }

    const ID imageID =
        ctx.getCapturedResourceID(recorderPath, lastCaptureImageRequestNum)
        ?: state->imageID_;
    if (imageID != state->imageID_) {
      outputLoopImage[loopIndex] = Value::Image(imageID);
      state->imageID_ = imageID;
    }

    state->captureImageRequestNum_ = captureImageRequestNum;
    state->lastCaptureImageRequestNum_ = lastCaptureImageRequestNum;

    state->nextRequestNum_ = nextRequestNum;

    ctx.addMediaCaptureSettings((CaptureSettings){
        .recorderPath = std::move(recorderPath),
        .recorderType = RecorderType::CAMERA,
        .enabled = enabled,
        .cameraType = state->cameraType_,
        .recordVideoRequestNum = state->recordVideoRequestNum_,
        .captureImageRequestNum = state->captureImageRequestNum_,
        .quality = static_cast<CameraQuality>(static_cast<Integer>(
            valueAtLoopIndex(inputLoopQuality, loopIndex))),
    });

    // If enabled, then keep scheduling to run.
    if (enabled) {
      needsScheduleOnRunLoopNextFrame = true;
    }
  }

  ctx.writeLoop(Ports::Stream, std::move(outputLoopStream));
  ctx.writeLoop(Ports::Video, std::move(outputLoopVideo));
  ctx.writeLoop(Ports::Image, std::move(outputLoopImage));

  if (needsScheduleOnRunLoopNextFrame) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch CameraPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::CAMERA,
      .name = "Camera",
      .prototype = "builtin.camera",
      .inputs =
          {
              Port{
                  .name = "Enable",
                  .tag = Ports::Enable,
                  .typeInfo = TypeInfo{Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "Camera",
                  .tag = Ports::CameraType,
                  .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = (Integer)CameraType::FrontFacing,
                  .editorData =
                      PortEditorData{
                          .enumOptions = cameraTypeNames(),
                      },
              },
              Port{
                  .name = "Quality",
                  .tag = Ports::Quality,
                  .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = (Integer)CameraQuality::Medium,
                  .editorData =
                      PortEditorData{
                          .enumOptions = cameraQualityNames(),
                      },
              },
              Port{
                  .name = "Record Video",
                  .tag = Ports::Record,
                  .typeInfo = TypeInfo{Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "Capture Image",
                  .tag = Ports::CaptureImage,
                  .typeInfo = TypeInfo{Type::BOOLEAN, SubtypeBool::Pulse},
                  .defaultValue = false,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Stream",
                  .tag = Ports::Stream,
                  .typeInfo = {Type::VIDEO},
                  .defaultValue = Value::Video(IDInvalid),
                  .editorData =
                      PortEditorData{
                          .hiddenValue = true,
                      },
              },
              Port{
                  .name = "Video",
                  .tag = Ports::Video,
                  .typeInfo = {Type::VIDEO},
                  .defaultValue = Value::Video(IDInvalid),
              },
              Port{
                  .name = "Image",
                  .tag = Ports::Image,
                  .typeInfo = {Type::IMAGE},
                  .defaultValue = Value::Image(IDInvalid),
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryDevice,
                  },
          },
  };
}

#pragma mark - Microphone Patch

std::unique_ptr<PatchState> MicrophonePatch::initialState() const {
  return std::make_unique<MicrophonePatchState>();
}

template <enum Type T, Subtype S>
void MicrophonePatch::evaluateType(IPatchEvaluationContext& ctx) const {
  const bool isStreamingVariant = T == Type::RAW_DATA;

  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopEnable = ctx.readLoop(Ports::Enable);
  const Loop& inputLoopRecord = ctx.readLoop(Ports::Record);
  const Loop& inputLoopFormatOuput = ctx.readLoop(Ports::AudioFormatInput);

  Loop outputLoopSound;
  Loop outputLoopAudioMetering;
  outputLoopAudioMetering.reserve(inputLoopCount);

  Loop outputLoopAudioFormat;
  Loop outputLoopAudioRawData;
  if (isStreamingVariant) {
    outputLoopAudioFormat.reserve(inputLoopCount);
    outputLoopAudioRawData.reserve(inputLoopCount);
  } else {
    outputLoopSound = ctx.copyOutputLoop(Ports::Sound, inputLoopCount);
  }

  bool needsScheduleOnRunLoopNextFrame = false;
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    auto* const state =
        static_cast<MicrophonePatchState*>(ctx.stateAtLoopIndex(loopIndex));

    PatchIndexPath recorderPath = ctx.patchIndexPathAtLoopIndex(loopIndex);

    const bool enabled = valueAtLoopIndex(inputLoopEnable, loopIndex);
    uint16_t nextRequestNum = state->nextRequestNum_;
    const auto inputFormat = valueAtLoopIndex(inputLoopFormatOuput, loopIndex);

    // Sound

    uint16_t recordSoundRequestNum = state->recordSoundRequestNum_;
    uint16_t lastRecordSoundRequestNum = state->lastRecordSoundRequestNum_;
    const bool record = enabled && valueAtLoopIndex(inputLoopRecord, loopIndex);
    if (record && !recordSoundRequestNum) {
      recordSoundRequestNum = nextRequestNum++;
    } else if (!record && recordSoundRequestNum) {
      lastRecordSoundRequestNum = recordSoundRequestNum;
      recordSoundRequestNum = 0;
    }

    if (!isStreamingVariant) {
      const ID soundID =
          ctx.getCapturedResourceID(recorderPath, lastRecordSoundRequestNum)
          ?: state->soundID_;
      if (soundID != state->soundID_) {
        outputLoopSound[loopIndex] = Value::Sound(soundID);
        state->soundID_ = soundID;
      }
    }

    state->recordSoundRequestNum_ = recordSoundRequestNum;
    state->lastRecordSoundRequestNum_ = lastRecordSoundRequestNum;

    state->nextRequestNum_ = nextRequestNum;

    AudioStreamingFormat format = {};
    if (isStreamingVariant) {
      // streaming format input
      const auto uuInputFormat = inputFormat.asUnstructuredRefOrCopy();
      const auto& inputFormatMap = uuInputFormat.unstructured.asMap();
      if (!inputFormatMap.empty()) {
        // format
        format.sampleType =
            folly::get_default(
                inputFormatMap,
                EnumNameAudioFormatKeys(AudioFormatKeys::sampleType),
                Unstructured(""))
                .asString();
        // channels
        format.channels =
            folly::get_default(
                inputFormatMap,
                EnumNameAudioFormatKeys(AudioFormatKeys::channels),
                Unstructured(static_cast<Integer>(0)))
                .asInteger();
        // sampleRate
        format.sampleRate =
            folly::get_default(
                inputFormatMap,
                EnumNameAudioFormatKeys(AudioFormatKeys::sampleRate),
                Unstructured(static_cast<Float>(0)))
                .asFloat();
      }

      Value formatValue = Value(Unstructured::emptyMap());
      Value rawDataValue = Value::defaultValue(Type::RAW_DATA);
      if (const auto info = ctx.audioStreaming(recorderPath);
          info.has_value()) {
        if (!info->format.sampleType.empty()) {
          formatValue = Value(info->format.asUnstructured());
        }
        if (!info->rawData.isEmpty()) {
          rawDataValue = Value(info->rawData);
        }
      }
      outputLoopAudioFormat.emplace_back(std::move(formatValue));
      outputLoopAudioRawData.emplace_back(std::move(rawDataValue));
    }

    ctx.addMediaCaptureSettings((CaptureSettings){
        .recorderPath = recorderPath,
        .recorderType = RecorderType::MICROPHONE,
        .enabled = enabled,
        .recordSoundRequestNum = state->recordSoundRequestNum_,
        .desiredOutputAudioFormat = format,
        .desiredOutput = isStreamingVariant ? RecorderOutput::RAW_DATA
                                            : RecorderOutput::RESOURCE,
    });

    outputLoopAudioMetering.emplace_back(std::move(recorderPath));

    // If enabled, then keep scheduling to run.
    if (enabled) {
      needsScheduleOnRunLoopNextFrame = true;
    }
  }

  ctx.writeLoop(Ports::AudioMetering, std::move(outputLoopAudioMetering));
  if (isStreamingVariant) {
    ctx.writeLoop(Ports::AudioFormatOutput, std::move(outputLoopAudioFormat));
    ctx.writeLoop(Ports::AudioRawData, std::move(outputLoopAudioRawData));
  } else {
    ctx.writeLoop(Ports::Sound, std::move(outputLoopSound));
  }

  if (needsScheduleOnRunLoopNextFrame) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

template <enum Type T, Subtype S>
MicrophonePatch::if_supported<T, S> MicrophonePatch::prototypeByType() const {
  const bool isStreamingVariant = T == Type::RAW_DATA;

  auto enablePort = Port{
      .name = "Enable",
      .tag = Ports::Enable,
      .typeInfo = TypeInfo{Type::BOOLEAN},
      .defaultValue = false,
  };

  auto recordPort = Port{
      .name = "Record",
      .tag = Ports::Record,
      .typeInfo = TypeInfo{Type::BOOLEAN},
      .defaultValue = false,
  };

  auto meteringOutputPort = Port{
      .name = "Metering",
      .tag = Ports::AudioMetering,
      .typeInfo = {Type::PATCH_INDEX_PATH, SubtypePatchIndexPath::Connection},
      .defaultValue = emptyPatchIndexPath(),
  };

  Array<Port> outputs;
  Array<Port> inputs;

  if (isStreamingVariant) {
    inputs = {
        std::move(enablePort),
        std::move(recordPort),
        Port{
            .name = "Format",
            .tag = Ports::AudioFormatInput,
            .typeInfo = {Type::UNSTRUCTURED},
            .defaultValue =
                Unstructured(AudioStreamingFormat{}.asUnstructured()),
        }};
    outputs = {
        Port{
            .name = "Raw Data",
            .tag = Ports::AudioRawData,
            .typeInfo = {T, S},
            .defaultValue = Value::defaultValue(T),
            .editorData =
                PortEditorData{
                    .hiddenValue = true,
                    .isVariant = true,
                },
        },
        Port{
            .name = "Format",
            .tag = Ports::AudioFormatOutput,
            .typeInfo = {Type::UNSTRUCTURED},
            .defaultValue = Unstructured(IDInvalid),
        },
        std::move(meteringOutputPort),
    };
  } else {
    inputs = {std::move(enablePort), std::move(recordPort)};
    outputs = {
        Port{
            .name = "Sound",
            .tag = Ports::Sound,
            .typeInfo = {T, S},
            .defaultValue = Value::defaultValue(T),
            .editorData =
                PortEditorData{
                    .isVariant = true,
                },
        },
        std::move(meteringOutputPort),
    };
  }

  return Patch{
      .builtin = Builtin::MICROPHONE,
      .name = "Microphone",
      .inputs = std::move(inputs),
      .outputs = std::move(outputs),
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryDevice,
                      .isDefaultVariant = (T == Type::SOUND),
                  },
          },
  };
}
template <enum Type T, Subtype S>
MicrophonePatch::not_supported<T, S> MicrophonePatch::prototypeByType() const {
  return std::nullopt;
}

} // namespace diamond::engine
