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

#include "FaceDetectionPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/face.h>
#include <diamond/foundation/image_detector_request_generated.h>
#include <diamond/foundation/value.h>
#include "image_detection_patches_utils.h"

namespace diamond::engine {
using namespace image_detection;

#pragma mark - FaceDetectionPatch

std::unique_ptr<PatchState> FaceDetectionPatch::initialState() const {
  return std::make_unique<ImageDetectionPatchState>();
}

void FaceDetectionPatch::evaluate(IPatchEvaluationContext& ctx) const {
  // This patch only runs on the primary evaluator.
  if (!ctx.isPrimaryEvaluator()) {
    return;
  }

  const Loop& inputLoopEnable = ctx.readLoop(Ports::Enable);
  const Loop& inputLoopStreamLayer = ctx.readLoop(Ports::StreamLayer);
  const Loop& inputLoopMaxFaces =
      ctx.readLoop(FaceDetectionPatch::Ports::MaxFaces);
  const Loop& inputLoopQuality =
      ctx.readLoop(FaceDetectionPatch::Ports::Quality);
  const Loop& inputLoopRelative =
      ctx.readLoop(FaceDetectionPatch::Ports::Relative);

  // Note: This only uses the 0th loop index as it can output a loop of faces.
  const LoopIndex loopIndex = 0;

  std::vector<Face> faces;
  std::optional<RenderLayer> l = std::nullopt;

  const bool enabled = valueAtLoopIndex(inputLoopEnable, loopIndex);
  if (enabled) {
    const auto layerPath =
        ctx.layerPatchIndexPathFromLoop(inputLoopStreamLayer, loopIndex);

    auto feature = ctx.detectedFeatures(layerPath);
    if (feature.has_value()) {
      // NOTE: Currently a copy so that we can set locally
      faces = feature->faces;
    }

    auto* const state =
        static_cast<ImageDetectionPatchState*>(ctx.stateAtLoopIndex(loopIndex));
    state->layerPath = layerPath;

    const auto& layer = ctx.getLayerMustCheckIfValid(layerPath);
    if (layer.isValid()) {
      const ImageDetectorQuality quality = static_cast<ImageDetectorQuality>(
          static_cast<Integer>(valueAtLoopIndex(inputLoopQuality, loopIndex)));
      if (renderLayerNeedsImageDetection(layer, ctx, state, feature)) {
        ctx.setImageDetectorRequest({
            .detectorType = ImageDetectorType::FACE,
            .layerPath = layerPath,
            .quality = quality,
        });
        state->type = layer.type;
        state->lastDirtiedEngineFrame = layer.lastDirtiedEngineFrame;
      }
    } else {
      state->type = RenderLayerType::DEFAULT;
      state->lastDirtiedEngineFrame = 0;
    }
  }

  const Integer maxFaces = valueAtLoopIndex(inputLoopMaxFaces, loopIndex);
  const Integer numFacesDetected = std::min((Integer)faces.size(), maxFaces);

  image_detection::PositioningAdjustment adjustment;
  if (enabled && numFacesDetected > 0) {
    const bool relativePositioning =
        static_cast<image_detection::DetectorPositionType>(static_cast<Integer>(
            valueAtLoopIndex(inputLoopRelative, loopIndex))) ==
        image_detection::DetectorPositionType::Relative;
    if (l.has_value() && relativePositioning) {
      adjustment = image_detection::positioningAdjustment(
          ctx, *l, faces.front().imageSize);
    }
  } else if (numFacesDetected) {
    faces = {};
  }

  // Not std::clamp: Max Faces may be 0, below the lower bound of 1.
  const size_t detectedCount = static_cast<size_t>(numFacesDetected);
  const size_t maxCount = static_cast<size_t>(maxFaces);
  const size_t count = detectedCount < 1
      ? 1
      : (maxCount < detectedCount ? maxCount : detectedCount);

  Loop faceDetected;
  faceDetected.reserve(count);
  Loop facePosition;
  facePosition.reserve(count);
  Loop faceSize;
  faceSize.reserve(count);
  Loop faceAngle;
  faceAngle.reserve(count);
  Loop leftEyeDetected;
  leftEyeDetected.reserve(count);
  Loop leftEyePosition;
  leftEyePosition.reserve(count);
  Loop rightEyeDetected;
  rightEyeDetected.reserve(count);
  Loop rightEyePosition;
  rightEyePosition.reserve(count);
  Loop mouthDetected;
  mouthDetected.reserve(count);
  Loop mouthPosition;
  mouthPosition.reserve(count);
  Loop trackingIds;
  trackingIds.reserve(count);

  if (faces.empty()) {
    // Fill for no Face detected
    faceDetected.emplace_back(false);
    facePosition.emplace_back(FloatVec2Zero);
    faceSize.emplace_back(FloatVec2Zero);
    faceAngle.emplace_back(0.);
    leftEyeDetected.emplace_back(false);
    leftEyePosition.emplace_back(FloatVec2Zero);
    rightEyeDetected.emplace_back(false);
    rightEyePosition.emplace_back(FloatVec2Zero);
    mouthDetected.emplace_back(false);
    mouthPosition.emplace_back(FloatVec2Zero);
    trackingIds.emplace_back((Integer)0);
  } else {
    // Compute all the face positions.
    for (auto it = faces.begin(); it <= faces.begin() + (count - 1); it++) {
      const auto& face = *it;
      faceDetected.emplace_back(face.identifier != IDInvalid);
      trackingIds.emplace_back(static_cast<Integer>(face.identifier));

      facePosition.emplace_back(
          image_detection::adjustPosition(face.facePosition, adjustment));
      faceSize.emplace_back(
          FloatVec2{
              .x = face.faceSize.x * adjustment.scale.x,
              .y = face.faceSize.y * adjustment.scale.y,
          });
      if (face.faceAngle.has_value()) {
        faceAngle.emplace_back(*face.faceAngle);
      } else {
        faceAngle.emplace_back(0.);
      }

      leftEyeDetected.emplace_back(face.leftEyePosition.has_value());
      if (face.leftEyePosition.has_value()) {
        leftEyePosition.emplace_back(
            image_detection::adjustPosition(*face.leftEyePosition, adjustment));
      } else {
        leftEyePosition.emplace_back(FloatVec2Zero);
      }

      rightEyeDetected.emplace_back(face.rightEyePosition.has_value());
      if (face.rightEyePosition.has_value()) {
        rightEyePosition.emplace_back(
            image_detection::adjustPosition(
                *face.rightEyePosition, adjustment));
      } else {
        rightEyePosition.emplace_back(FloatVec2Zero);
      }

      mouthDetected.emplace_back(face.mouthPosition.has_value());
      if (face.mouthPosition.has_value()) {
        mouthPosition.emplace_back(
            image_detection::adjustPosition(*face.mouthPosition, adjustment));
      } else {
        mouthPosition.emplace_back(FloatVec2Zero);
      }
    }
  }

  // Write out all the ports!
  ctx.writeLoop(Ports::FaceDetected, std::move(faceDetected));
  ctx.writeLoop(Ports::FacePosition, std::move(facePosition));
  ctx.writeLoop(Ports::FaceSize, std::move(faceSize));
  ctx.writeLoop(Ports::FaceAngle, std::move(faceAngle));
  ctx.writeLoop(Ports::LeftEyeDetected, std::move(leftEyeDetected));
  ctx.writeLoop(Ports::LeftEyePosition, std::move(leftEyePosition));
  ctx.writeLoop(Ports::RightEyeDetected, std::move(rightEyeDetected));
  ctx.writeLoop(Ports::RightEyePosition, std::move(rightEyePosition));
  ctx.writeLoop(Ports::MouthDetected, std::move(mouthDetected));
  ctx.writeLoop(Ports::MouthPosition, std::move(mouthPosition));
  ctx.writeLoop(Ports::TrackingID, std::move(trackingIds));

  // If enabled, keep running on the next frame.
  if (enabled) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch FaceDetectionPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::FACE_DETECTION,
      .name = "Face Detection",
      .prototype = "builtin.faceDetection",
      .inputs =
          {
              Port{
                  .name = "Enable",
                  .tag = FaceDetectionPatch::Ports::Enable,
                  .typeInfo = TypeInfo{Type::BOOLEAN},
                  .defaultValue = true,
              },
              Port{
                  .name = "Layer",
                  .tag = FaceDetectionPatch::Ports::StreamLayer,
                  .typeInfo =
                      TypeInfo{
                          Type::UNSTRUCTURED, SubtypeUnstructured::LayerID},
                  .defaultValue = Unstructured(IDInvalid),
              },
              Port{
                  .name = "Max Faces",
                  .tag = FaceDetectionPatch::Ports::MaxFaces,
                  .typeInfo =
                      TypeInfo{
                          Type::INTEGER,
                          SubtypeGeneric,
                          TypeInfo::MinimumValue(Integer(1)),
                      },
                  .defaultValue = 10,
              },
              Port{
                  .name = "Quality",
                  .tag = FaceDetectionPatch::Ports::Quality,
                  .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = (Integer)ImageDetectorQuality::LOW,
                  .editorData =
                      PortEditorData{
                          .enumOptions =
                              image_detection::DetectorQualityEnumStrings(),
                      },
              },
              Port{
                  .name = "Positioning",
                  .tag = FaceDetectionPatch::Ports::Relative,
                  .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue =
                      (Integer)image_detection::DetectorPositionType::Relative,
                  .editorData =
                      PortEditorData{
                          .enumOptions =
                              image_detection::DetectorPositionEnumStrings(),
                      },
              },
          },
      .outputs =
          {
              Port{
                  .name = "Face Detected",
                  .tag = Ports::FaceDetected,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "Face Position",
                  .tag = Ports::FacePosition,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Position},
                  .defaultValue = Value::defaultValue(Type::VEC2),
              },
              Port{
                  .name = "Face Size",
                  .tag = Ports::FaceSize,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Size},
                  .defaultValue = Value::defaultValue(Type::VEC2),
              },
              Port{
                  .name = "Face Angle",
                  .tag = Ports::FaceAngle,
                  .typeInfo = {Type::FLOAT, SubtypeFloat::Angle},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Left Eye Detected",
                  .tag = Ports::LeftEyeDetected,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "Left Eye Position",
                  .tag = Ports::LeftEyePosition,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Position},
                  .defaultValue = Value::defaultValue(Type::VEC2),
              },
              Port{
                  .name = "Right Eye Detected",
                  .tag = Ports::RightEyeDetected,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "Right Eye Position",
                  .tag = Ports::RightEyePosition,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Position},
                  .defaultValue = Value::defaultValue(Type::VEC2),
              },
              Port{
                  .name = "Mouth Detected",
                  .tag = Ports::MouthDetected,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "Mouth Position",
                  .tag = Ports::MouthPosition,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Position},
                  .defaultValue = Value::defaultValue(Type::VEC2),
              },
              Port{
                  .name = "Tracking ID",
                  .tag = Ports::TrackingID,
                  .typeInfo = {Type::INTEGER},
                  .defaultValue = static_cast<Integer>(IDInvalid),
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryUtility,
                  },
          },
  };
}
} // namespace diamond::engine
