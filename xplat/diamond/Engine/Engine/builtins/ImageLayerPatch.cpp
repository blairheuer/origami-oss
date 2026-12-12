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

#include "ImageLayerPatch.h"

#include <chrono>

#include <PreferencesEngine/Preferences.h>
#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/ImageResource.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/Resource.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/layer_ports.h>
#include <diamond/foundation/type_classes.h>
#include "../network/NetworkRequestHelpers.h"
#include "../network/NetworkRequestPatchState.h"
#include "../network/NetworkRequestSharedAsyncPromise.h"
#include "../promise/PatchIndexPathSharedAsyncPromiseKey.h"
#include "../util/layer_port_creation.h"

namespace diamond::engine {
std::unique_ptr<PatchState> ImageLayerPatch::initialState() const {
  return std::make_unique<NetworkRequestPatchState>();
}

void ImageLayerPatch::evaluate(IPatchEvaluationContext& ctx) const {
  // Do not process on preview evaluators.
  if (ctx.isPreviewEvaluator()) {
    return;
  }

  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopImage = ctx.readLoop(LayerPorts::Image);
  const Loop& inputLoopImageURL = ctx.readLoop(LayerPorts::ImageURL);

  Loop outputLoopLoading = ctx.copyOutputLoop(Ports::Loading, inputLoopCount);
  Loop outputLoopNetworkImage =
      ctx.copyOutputLoop(LayerPorts::NetworkImage, inputLoopCount);
  Loop outputLoopNaturalSize =
      ctx.copyOutputLoop(LayerPorts::NaturalSize, inputLoopCount);
  Loop outputLoopLayerScale =
      ctx.copyOutputLoop(LayerPorts::LayerScale, inputLoopCount);

  bool needsScheduleOnRunLoopNextFrame = false;
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    auto* const state =
        static_cast<NetworkRequestPatchState*>(ctx.stateAtLoopIndex(loopIndex));
    auto promise = state->promise;

    // If we have a URL and that URL just changed, then we should trigger
    // loading the image from that URL.
    const std::string url = valueAtLoopIndex(inputLoopImageURL, loopIndex);
    const bool imageURLPortDirty =
        ctx.isDirtyAtLoopIndex(LayerPorts::ImageURL, loopIndex);
    if (imageURLPortDirty && !url.empty()) {
      // If the URL port changed and we have a URL, then trigger loading it.
      if (promise) {
        // Need to cancel existing promise before starting a new one.
        promise->cancel();
        promise = nullptr;
      }

      // Grab the existing promise for this request or create a new one.
      const auto promiseKey =
          std::make_shared<PatchIndexPathSharedAsyncPromiseKey>(
              ctx.patchIndexPathAtLoopIndex(loopIndex));
      promise = std::dynamic_pointer_cast<NetworkRequestSharedAsyncPromise>(
          ctx.sharedAsyncPromiseForKey(
              promiseKey,
              [&ctx, url = std::move(url)](
                  const std::shared_ptr<const SharedAsyncPromiseKey>& key) {
                return std::make_shared<NetworkRequestSharedAsyncPromise>(
                    key,
                    Type::IMAGE,
                    diamond::network::HTTPRequestMethod::GET,
                    diamond::network::HTTPRequestContentType::AUTO,
                    url,
                    Unstructured::empty(),
                    Unstructured::empty(),
                    diamond::network::NetworkRequestFiles{},
                    ctx.networkRequestManager(),
                    ctx.resourceManager(),
                    Unstructured::empty(),
                    false,
                    false);
              }));
      state->promise = promise;
      outputLoopLoading[loopIndex] = true;
    } else if (
        ctx.isDirtyAtLoopIndex(LayerPorts::Image, loopIndex) ||
        (imageURLPortDirty && url.empty())) {
      // Otherwise, if the static image has changed OR the image URL changed to
      // an empty URL, then update computed items based on the static image.
      if (imageURLPortDirty) {
        // If we got here with the image URL changing, then the URL is empty and
        // we should clear the downloaded result.
        outputLoopNetworkImage[loopIndex] = Value::defaultValue(Type::IMAGE);
        outputLoopLoading[loopIndex] = false;
      }
      setNaturalSizeAndScale(
          ctx,
          loopIndex,
          inputLoopImage,
          outputLoopNaturalSize,
          outputLoopLayerScale);
    }

    // If we have a promise, update state based on it
    if (promise) {
      switch (promise->state()) {
        case SharedAsyncPromiseState::COMPLETED: {
          // Resolves the promise and ignores the result.
          std::shared_ptr<const ImageResource> imageResource = nullptr;
          const Value result =
              network::resolveResourcePromise<Type::IMAGE, ImageResource>(
                  promise, ctx, &imageResource);

          // Store on a hidden port (sneaky sneaky)
          outputLoopNetworkImage[loopIndex] = result;
          outputLoopNaturalSize[loopIndex] = imageResource ? FloatVec2 {
                imageResource->width(),
                imageResource->height(),
              } : FloatVec2Zero;
          outputLoopLayerScale[loopIndex] =
              imageResource ? imageResource->scale() : 1;
          outputLoopLoading[loopIndex] = false;

          promise = nullptr; // Reset our promise
        } break;

        case SharedAsyncPromiseState::ERROR: {
          // Clear out our old image
          outputLoopNetworkImage[loopIndex] = Value::defaultValue(Type::IMAGE);
          outputLoopLoading[loopIndex] = false;
          setNaturalSizeAndScale(
              ctx,
              loopIndex,
              inputLoopImage,
              outputLoopNaturalSize,
              outputLoopLayerScale);

          promise = nullptr; // Reset our promise
          break;
        }

        case SharedAsyncPromiseState::CANCELLED: {
          outputLoopLoading[loopIndex] = false;
          break;
        }

        case SharedAsyncPromiseState::PARTIAL_DATA: {
          DEReportMustFix("Partial data state is invalid in this context");
          break;
        }

        case SharedAsyncPromiseState::PENDING: {
          // No-op
          break;
        }
      }

      // If we have an unresolved promise, schedule to keep checking for it to
      // resolve.
      if (promise && !promise->isResolved()) {
        needsScheduleOnRunLoopNextFrame = true;
      }
    }

    // Store the promise (or nullptr) for the next evaluation
    state->promise = promise;
  }

  ctx.writeLoop(Ports::Loading, std::move(outputLoopLoading));
  ctx.writeLoop(LayerPorts::NetworkImage, std::move(outputLoopNetworkImage));
  ctx.writeLoop(LayerPorts::NaturalSize, std::move(outputLoopNaturalSize));
  ctx.writeLoop(LayerPorts::LayerScale, std::move(outputLoopLayerScale));

  if (needsScheduleOnRunLoopNextFrame) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

void ImageLayerPatch::setNaturalSizeAndScale(
    const IPatchEvaluationContext& ctx,
    const LoopIndex loopIndex,
    const Loop& inputLoopImage,
    Loop& outputLoopNaturalSize,
    Loop& outputLoopLayerScale) const {
  const Value& imgIdVal = valueAtLoopIndex(inputLoopImage, loopIndex);
  const auto& resource = ctx.getResource(imgIdVal);
  if (resourceIsImage(resource)) {
    const auto image = resourceAsImage(resource);
    // Return the point size of the image and the scale
    outputLoopNaturalSize[loopIndex] =
        (FloatVec2){image->width(), image->height()};
    outputLoopLayerScale[loopIndex] = image->scale();
  } else {
    outputLoopNaturalSize[loopIndex] = Value::defaultValue(Type::VEC2);
    outputLoopLayerScale[loopIndex] = Value::defaultValue(Type::FLOAT);
  }
}

static Port makeNaturalSizeOutputPort() {
  return Port{
      .name = "Natural Size",
      .tag = LayerPorts::NaturalSize,
      .typeInfo = {Type::VEC2, SubtypeFloat::Size},
      .defaultValue = LayerDefaults::UNKNOWN_SIZE,
  };
}

static Port makeScaleOutputPort() {
  return Port{
      .name = "Scale",
      .tag = LayerPorts::LayerScale,
      .typeInfo = {Type::FLOAT},
      .defaultValue = 1.,
  };
}

static Port makeLoadingOutputPort() {
  return Port{
      .name = "Loading",
      .tag = ImageLayerPatch::Ports::Loading,
      .typeInfo = {Type::BOOLEAN},
      .defaultValue = false,
  };
}

Patch ImageLayerPatch::prototypePatch() const {
  // NOTE: When removing enableZIndexPort, move this back into the inline
  // declaration. Had to move it outside for compilation.
  Array<Port> inputs;
  if (diamond::engine::preferences::enableZIndexPort()) {
    inputs = {
        // Main: HF
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        makeZIndexPort(),
        makeSizePort(),
        makeAnchorPort(),
        // Main: Component
        makeImageURLPort(),
        makeImagePort(),
        makeImageContentModePort(),
        // Main: LF
        makeOpacityPort(),
        makeRadiusPort(),
        makeSmoothCornersPort(),
        CATEGORY_LAYOUT_CHILD CATEGORY_STROKE CATEGORY_SHADOW CATEGORY_TRANSFORM
            CATEGORY_FILTERS};
  } else {
    inputs = {
        // Main: HF
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        makeSizePort(),
        makeAnchorPort(),
        // Main: Component
        makeImageURLPort(),
        makeImagePort(),
        makeImageContentModePort(),
        // Main: LF
        makeOpacityPort(),
        makeRadiusPort(),
        makeSmoothCornersPort(),
        CATEGORY_LAYOUT_CHILD CATEGORY_STROKE CATEGORY_SHADOW CATEGORY_TRANSFORM
            CATEGORY_FILTERS};
  }
  return {
      .builtin = Builtin::IMAGE_LAYER,
      .name = "Image File",
      .prototype = "builtin.layer.image",
      .inputs = std::move(inputs),
      .outputs =
          {
              // Hidden port to store network image
              Port{
                  .tag = LayerPorts::NetworkImage,
                  .typeInfo = {Type::IMAGE},
                  .defaultValue = Value::defaultValue(Type::IMAGE),
                  .editorData =
                      PortEditorData{
                          .hidden = true,
                      },
              },
              makeNaturalSizeOutputPort(),
              makeScaleOutputPort(),
              makeLoadingOutputPort(),
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .tags =
                          {
                              kEditorDataLibraryInfoTagMediaLayer,
                          },
                      .category = kEditorDataLibraryInfoCategoryMedia,
                  },
          },
  };
}
} // namespace diamond::engine
