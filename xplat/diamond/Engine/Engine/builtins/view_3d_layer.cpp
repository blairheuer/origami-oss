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

#include "view_3d_layer.h"

#include <PreferencesEngine/Preferences.h>
#include <diamond/foundation/layer_defaults.h>
#include <diamond/foundation/layer_ports.h>
#include "../util/layer_port_creation.h"

namespace diamond::engine {
namespace {

Port makeModel3DPort() {
  LayerPortInfo info = infoForLayerPort(LayerPorts::Model3D);
  info.displayName = "Model";
  return makePortFromInfo(info, Value::Model3D(IDInvalid));
}

Port makeModel3DAnimationPort(
    LayerPorts::LayerPortTag tag,
    Value defaultValue) {
  return makeLayerPortForTag(
      tag, defaultValue, PortEditorData{.category = "Animation"});
}

Port makeModel3DAnimationIndexPort() {
  LayerPortInfo info = infoForLayerPort(LayerPorts::Model3DAnimation);
  info.displayName = "Animation Index";
  return makePortFromInfo(
      info, Integer{0}, PortEditorData{.category = "Animation"});
}

Port makeModel3DOriginPort() {
  return makeLayerPortForTag(
      LayerPorts::Model3DOrigin,
      FloatVec3{0.0, 0.0, 0.0},
      PortEditorData{.category = "Setup"});
}

Port makeModel3DOriginRotationPort() {
  return makeLayerPortForTag(
      LayerPorts::Model3DOriginRotation,
      FloatVec3{0.0, 0.0, 0.0},
      PortEditorData{.category = "Setup"});
}

Port makeModel3DOriginScalePort() {
  return makeLayerPortForTag(
      LayerPorts::Model3DOriginScale, 1.0, PortEditorData{.category = "Setup"});
}

Port makeModel3DOriginOrientationPort() {
  return makeLayerPortForTag(
      LayerPorts::Model3DOriginOrientation,
      Integer(2),
      PortEditorData{
          .category = "Setup",
          .enumOptions = {
              "+X",
              "-X",
              "+Y",
              "-Y",
              "+Z",
              "-Z",
          }});
}

// Toggles the setup-mode gizmo used to see and adjust this node's anchor
// point while authoring; shared by every spatial 3D child layer.
Port makeSetup3DPort() {
  return makeLayerPortForTag(
      LayerPorts::Setup3D, false, PortEditorData{.category = "Setup"});
}

// Generic so each render-settings category does not need its own wrapper,
// which would differ only by name and this one hardcoded category string.
// Introduced at the point a second category (Clipping) joined Camera.
Port makeView3DPort(
    LayerPorts::LayerPortTag tag,
    Value defaultValue,
    std::string category,
    PortEditorData editorData = {}) {
  editorData.category = std::move(category);
  return makeLayerPortForTag(tag, defaultValue, editorData);
}

Port makeView3DImageBasedLightingEnabledPort() {
  return makeView3DPort(
      LayerPorts::View3DImageBasedLightingEnabled,
      true,
      "Image Based Lighting");
}

Port makeView3DImageBasedLightingImagePort() {
  return makeView3DPort(
      LayerPorts::View3DImageBasedLightingImage,
      Value::Image(IDInvalid),
      "Image Based Lighting");
}

Port makeView3DImageBasedLightingIntensityPort() {
  return makeView3DPort(
      LayerPorts::View3DImageBasedLightingIntensity,
      1.0,
      "Image Based Lighting");
}

Port makeView3DImageBasedLightingShowBackgroundPort() {
  return makeView3DPort(
      LayerPorts::View3DImageBasedLightingShowBackground,
      false,
      "Image Based Lighting");
}

Port makeView3DCameraPositionPort() {
  return makeView3DPort(
      LayerPorts::View3DCameraPosition, FloatVec3{0.0, 0.0, 100.0}, "Camera");
}

Port makeView3DCameraRotationPort() {
  return makeView3DPort(
      LayerPorts::View3DCameraRotation, FloatVec3{0.0, 0.0, 0.0}, "Camera");
}

Port makeView3DFieldOfViewPort() {
  return makeView3DPort(LayerPorts::View3DFieldOfView, 60.0, "Camera");
}

Port makeView3DCameraProjectionTypePort() {
  return makeView3DPort(
      LayerPorts::View3DCameraProjectionType,
      Integer(0),
      "Camera",
      PortEditorData{.enumOptions = {"Perspective", "Orthographic"}});
}

Port makeView3DCameraNearPort() {
  return makeView3DPort(LayerPorts::View3DCameraNear, 0.0, "Clipping");
}

Port makeView3DCameraFarPort() {
  return makeView3DPort(LayerPorts::View3DCameraFar, 0.0, "Clipping");
}

} // namespace

std::vector<Patch> Model3DLayerPatch::prototypePatches() const {
  Array<Port> inputs = {
      makeEnablePort(),
      makeModel3DPort(),
      makeModel3DPositionPort(),
      makeModel3DRotationPort(),
      makeModel3DScalePort(),
      makeOpacityPort(),
      makeModel3DAnimationIndexPort(),
      makeModel3DAnimationPort(LayerPorts::Play, LayerDefaults::PLAY),
      makeModel3DAnimationPort(LayerPorts::Loop, LayerDefaults::LOOP),
      makeModel3DAnimationPort(LayerPorts::Scrub, LayerDefaults::SCRUB),
      makeModel3DAnimationPort(
          LayerPorts::ScrubTime, LayerDefaults::SCRUB_TIME),
      makeModel3DAnimationPort(LayerPorts::Rate, LayerDefaults::RATE),
      makeSetup3DPort(),
      makeModel3DOriginPort(),
      makeModel3DOriginRotationPort(),
      makeModel3DOriginScalePort(),
      makeModel3DOriginOrientationPort(),
  };

  return {
      Patch{
          .builtin = Builtin::MODEL_3D_LAYER,
          .name = "3D Model",
          .prototype = "builtin.layer.model3d",
          .inputs = std::move(inputs),
          .editorData =
              PatchEditorData{
                  .libraryInfo =
                      {
                          .category = kEditorDataLibraryInfoCategory3D,
                      }},
      },
  };
}

std::vector<Patch> Group3DLayerPatch::prototypePatches() const {
  Array<Port> inputs = {
      makeEnablePort(),
      makeModel3DPositionPort(),
      makeModel3DRotationPort(),
      makeModel3DScalePort(),
      makeOpacityPort(),
      makeSetup3DPort(),
  };

  return {
      Patch{
          .builtin = Builtin::GROUP_3D_LAYER,
          .name = "3D Group",
          .prototype = "builtin.layer.group3d",
          .inputs = std::move(inputs),
          .editorData =
              PatchEditorData{
                  .libraryInfo =
                      {
                          .category = kEditorDataLibraryInfoCategory3D,
                      }},
      },
  };
}

std::vector<Patch> View3DLayerPatch::prototypePatches() const {
  Array<Port> inputs;
  if (preferences::enableZIndexPort()) {
    inputs = {
        // Main: HF
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        makeZIndexPort(),
        makeSizePort(),
        makeAnchorPort(),
        makeOpacityPort(),
        makeView3DCameraProjectionTypePort(),
        makeView3DCameraPositionPort(),
        makeView3DCameraRotationPort(),
        makeView3DFieldOfViewPort(),
        makeView3DImageBasedLightingEnabledPort(),
        makeView3DImageBasedLightingImagePort(),
        makeView3DImageBasedLightingIntensityPort(),
        makeView3DImageBasedLightingShowBackgroundPort(),
        makeView3DCameraNearPort(),
        makeView3DCameraFarPort(),
        CATEGORY_LAYOUT_CHILD CATEGORY_TRANSFORM CATEGORY_FILTERS};
  } else {
    inputs = {
        // Main: HF
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        makeSizePort(),
        makeAnchorPort(),
        makeOpacityPort(),
        makeView3DCameraProjectionTypePort(),
        makeView3DCameraPositionPort(),
        makeView3DCameraRotationPort(),
        makeView3DFieldOfViewPort(),
        makeView3DImageBasedLightingEnabledPort(),
        makeView3DImageBasedLightingImagePort(),
        makeView3DImageBasedLightingIntensityPort(),
        makeView3DImageBasedLightingShowBackgroundPort(),
        makeView3DCameraNearPort(),
        makeView3DCameraFarPort(),
        CATEGORY_LAYOUT_CHILD CATEGORY_TRANSFORM CATEGORY_FILTERS};
  }

  return {
      Patch{
          .builtin = Builtin::VIEW_3D_LAYER,
          .name = "3D Scene",
          .prototype = "builtin.layer.view3d",
          .inputs = std::move(inputs),
          .editorData =
              PatchEditorData{
                  .libraryInfo =
                      {
                          .category = kEditorDataLibraryInfoCategory3D,
                      }},
      },
  };
}

} // namespace diamond::engine
