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

#include "layers.h"

#include <PreferencesEngine/Preferences.h>
#include <diamond/foundation/layer_defaults.h>
#include <diamond/foundation/subtypes.h>
#include <folly/container/F14Set.h>
#include "../util/layer_port_creation.h"
#include "PatchState.h"

namespace diamond::engine {
#pragma mark - Static Port Creation

static Port makeShapePort() {
  return makeLayerPortForTag(LayerPorts::Shape, Path::empty());
}

static Port makeStartPositionPort() {
  return makeLayerPortForTag(
      LayerPorts::StartPosition, LayerDefaults::START_POSITION);
}

static Port makeEndPositionPort() {
  return makeLayerPortForTag(
      LayerPorts::EndPosition, LayerDefaults::END_POSITION);
}

static Port makeStartColorPort() {
  return makeLayerPortForTag(LayerPorts::Color1, LayerDefaults::START_COLOR);
}

static Port makeEndColorPort() {
  return makeLayerPortForTag(LayerPorts::Color2, LayerDefaults::END_COLOR);
}

static Port makeGradientTypePort() {
  return makeLayerPortForTag(
      LayerPorts::GradientType,
      LayerDefaults::GRADIENT_TYPE,
      PortEditorData{
          .enumOptions = {
              "Linear", // GradientType::LINEAR
              "Radial", // GradientType::RADIAL
          }});
}

#pragma mark - layer patches

void LayerPatch::evaluate(IPatchEvaluationContext& ctx) const {}

/*
 * INSPECTOR PROPERTIES ARRANGEMENT
 *
 * The order of the ports and categories set in here, is the order that would be
 * displayed on the Inspector. In order to have a consistency in the ports
 * order, here are some rules:
 *
 * 1. Main Section:
 *  a. Common High Frequency (HF)
 *    - Enable
 *    - Position
 *    - Size
 *    - Anchor
 *  b. Component specific
 *  c. Common Low Frequency (LF)
 *    - Color
 *    - Background color
 *    - Opacity
 *    - Radius
 * 2. Layout when needed otherwise Section specific (e.g. Video)
 * 3. Stroke: (if appropriate use CATEGORY_STROKE macro)
 *  a. Color
 *  b. Width
 *  c. Start
 *  d. End
 *  e. Line Cap
 *  f. Line Join
 *  g. Position
 * 4. Shadow: (if appropriate use CATEGORY_SHADOW macro)
 *  a. Color
 *  b. Opacity
 *  c. Radius
 *  d. Offset
 * 5. Transform: (if appropriate use CATEGORY_TRANSFORM macro)
 *  a. Scale
 *  b. Rotation
 *  c. Pivot
 * 6. Filters (If appropriate use CATEGORY_FILTERS macro)
 *  a. Blend Mode
 *  b. Content Layer Effects
 */

std::vector<Patch> LayerPatch::prototypePatches() const {
  // NOTE: When removing enableZIndexPort, move this back into the inline
  // declaration. Had to move it outside for compilation.
  Array<Port> groupInputs;
  Array<Port> placeholderInputs;
  if (diamond::engine::preferences::enableZIndexPort()) {
    groupInputs = {
        // Main: HF
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        makeZIndexPort(),
        makeSizePort(),
        makeAnchorPort(),
        // Main: Component
        makeMasksToBoundsPort(),
        makeSublayerStackingPort(),
        // Main: LF
        makeBackgroundColorPort("Background", true),
        makeOpacityPort(),
        makeRadiusPort(),
        makeSmoothCornersPort(),
        CATEGORY_LAYOUT_CONTAINER CATEGORY_STROKE CATEGORY_SHADOW
            CATEGORY_TRANSFORM CATEGORY_FILTERS};
    placeholderInputs = {
        makeEnablePort(),
        makePositionPort(),
        makeZIndexPort(),
        makePositionTypePort(),
        makeSizePort(LayerDefaults::LAYOUT_PLACEHOLDER_SIZE),
        makeLayerPortForTag(
            LayerPorts::BackgroundColor,
            LayerDefaults::LAYOUT_PLACEHOLDER_FILL),
        makeAnchorPort(),
        makeLayerPortForTag(
            LayerPorts::Opacity, LayerDefaults::LAYOUT_PLACEHOLDER_OPACITY),
        makeRadiusPort(),
        makeSmoothCornersPort(),
        CATEGORY_LAYOUT_CHILD makeStrokeColorPort(
            "Color", LayerDefaults::LAYOUT_PLACEHOLDER_BORDER),
        makeStrokeWidthPort("Width", LayerDefaults::LAYOUT_PLACEHOLDER_STROKE),
        makeStrokeStartPort(),
        makeStrokeEndPort(),
        makeLineCapPort(),
        makeLineJoinPort(),
        makeBorderPosition(BorderPosition::Inside),
        CATEGORY_SHADOW CATEGORY_TRANSFORM CATEGORY_FILTERS};
  } else {
    groupInputs = {
        // Main: HF
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        makeSizePort(),
        makeAnchorPort(),
        // Main: Component
        makeMasksToBoundsPort(),
        makeSublayerStackingPort(),
        // Main: LF
        makeBackgroundColorPort("Background", true),
        makeOpacityPort(),
        makeRadiusPort(),
        makeSmoothCornersPort(),
        CATEGORY_LAYOUT_CONTAINER CATEGORY_STROKE CATEGORY_SHADOW
            CATEGORY_TRANSFORM CATEGORY_FILTERS};
    placeholderInputs = {
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        makeSizePort(LayerDefaults::LAYOUT_PLACEHOLDER_SIZE),
        makeLayerPortForTag(
            LayerPorts::BackgroundColor,
            LayerDefaults::LAYOUT_PLACEHOLDER_FILL),
        makeAnchorPort(),
        makeLayerPortForTag(
            LayerPorts::Opacity, LayerDefaults::LAYOUT_PLACEHOLDER_OPACITY),
        makeRadiusPort(),
        makeSmoothCornersPort(),
        CATEGORY_LAYOUT_CHILD makeStrokeColorPort(
            "Color", LayerDefaults::LAYOUT_PLACEHOLDER_BORDER),
        makeStrokeWidthPort("Width", LayerDefaults::LAYOUT_PLACEHOLDER_STROKE),
        makeStrokeStartPort(),
        makeStrokeEndPort(),
        makeLineCapPort(),
        makeLineJoinPort(),
        makeBorderPosition(BorderPosition::Inside),
        CATEGORY_SHADOW CATEGORY_TRANSFORM CATEGORY_FILTERS};
  }
  return {
      Patch{
          .builtin = Builtin::LAYER,
          .name = "Group",
          .prototype = "builtin.layer.layer",
          .inputs = std::move(groupInputs),
          .editorData =
              PatchEditorData{
                  .libraryInfo =
                      {
                          .category = kEditorDataLibraryInfoCategoryBasics,
                      }},
      },
      Patch{
          .builtin = Builtin::LAYER,
          .name = "Placeholder",
          .prototype = "builtin.layer.placeholder",
          .inputs = std::move(placeholderInputs),
          .patchIsEphemeral = true,
      },
  };
}

std::vector<Patch> ShapeLayerPatch::prototypePatches() const {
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
        makeAutoSizePort(),
        makeAnchorPort(),
        // Main: Component
        makeShapePort(),
        // Main: LF
        makeForegroundColorPort("Color", LayerDefaults::SHAPE_COLOR),
        makeOpacityPort(),
        CATEGORY_LAYOUT_CHILD CATEGORY_STROKE_WITHOUT_POSITION CATEGORY_SHADOW
            CATEGORY_TRANSFORM CATEGORY_FILTERS};
  } else {
    inputs = {
        // Main: HF
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        makeAutoSizePort(),
        makeAnchorPort(),
        // Main: Component
        makeShapePort(),
        // Main: LF
        makeForegroundColorPort("Color", LayerDefaults::SHAPE_COLOR),
        makeOpacityPort(),
        CATEGORY_LAYOUT_CHILD CATEGORY_STROKE_WITHOUT_POSITION CATEGORY_SHADOW
            CATEGORY_TRANSFORM CATEGORY_FILTERS};
  }
  return {Patch{
      .builtin = Builtin::SHAPE_LAYER,
      .name = "Shape",
      .inputs = std::move(inputs),
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .tags =
                          {
                              kEditorDataLibraryInfoTagShapeLayer,
                          },
                      .category = kEditorDataLibraryInfoCategoryBasics,
                  },
          },
  }};
}

std::vector<Patch> RectangleLayerPatch::prototypePatches() const {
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
        // Main: LF
        makeBackgroundColorPort("Color"),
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
        // Main: LF
        makeBackgroundColorPort("Color"),
        makeOpacityPort(),
        makeRadiusPort(),
        makeSmoothCornersPort(),
        CATEGORY_LAYOUT_CHILD CATEGORY_STROKE CATEGORY_SHADOW CATEGORY_TRANSFORM
            CATEGORY_FILTERS};
  }
  return {
      Patch{
          .builtin = Builtin::RECTANGLE_LAYER,
          .name = "Rectangle",
          .prototype = "builtin.layer.rectangle",
          .inputs = std::move(inputs),
          .editorData =
              PatchEditorData{
                  .libraryInfo =
                      {
                          .aliases = {"rounded rectangle"},
                          .tags =
                              {
                                  kEditorDataLibraryInfoTagShapeLayer,
                              },
                          .category = kEditorDataLibraryInfoCategoryBasics,
                      },
              },
      },
  };
}

std::vector<Patch> EllipseLayerPatch::prototypePatches() const {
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
        makeSizePort(100),
        makeAnchorPort(),
        // Main: LF
        makeBackgroundColorPort("Color", false),
        makeOpacityPort(),
        CATEGORY_LAYOUT_CHILD CATEGORY_STROKE CATEGORY_SHADOW CATEGORY_TRANSFORM
            CATEGORY_FILTERS};
  } else {
    inputs = {
        // Main: HF
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        makeSizePort(100),
        makeAnchorPort(),
        // Main: LF
        makeBackgroundColorPort("Color", false),
        makeOpacityPort(),
        CATEGORY_LAYOUT_CHILD CATEGORY_STROKE CATEGORY_SHADOW CATEGORY_TRANSFORM
            CATEGORY_FILTERS};
  }
  return {
      Patch{
          .builtin = Builtin::ELLIPSE_LAYER,
          .name = "Oval",
          .prototype = "builtin.layer.ellipse",
          .inputs = std::move(inputs),
          .editorData =
              PatchEditorData{
                  .libraryInfo =
                      {
                          .aliases = {"circle"},
                          .tags =
                              {
                                  kEditorDataLibraryInfoTagShapeLayer,
                              },
                          .category = kEditorDataLibraryInfoCategoryBasics,
                      },
              },
      },
  };
}

std::vector<Patch> FillLayerPatch::prototypePatches() const {
  return {Patch{
      .builtin = Builtin::COLOR_FILL_LAYER,
      .name = "Color Fill",
      .inputs =
          {makeEnablePort(),
           makeBackgroundColorPort("Color", false),
           makeOpacityPort(),
           CATEGORY_FILTERS},
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryBasics,
                  }},
  }};
}

std::vector<Patch> GradientLayerPatch::prototypePatches() const {
  return {Patch{
      .builtin = Builtin::GRADIENT_LAYER,
      .name = "Gradient Fill",
      .inputs =
          {// Main: HF
           makeEnablePort(),
           // Main: Component
           makeGradientTypePort(),
           makeStartPositionPort(),
           makeEndPositionPort(),
           makeStartColorPort(),
           makeEndColorPort(),
           // Main: LF
           makeOpacityPort(),
           CATEGORY_FILTERS},
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryBasics,
                  }},
  }};
}

#pragma mark - SublayerContainerLayerPatch

std::vector<Patch> SublayerContainerLayerPatch::prototypePatches() const {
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
        makeMasksToBoundsPort(),
        makeSublayerStackingPort(),
        // Main: LF
        makeBackgroundColorPort("Background", true),
        makeOpacityPort(),
        makeRadiusPort(),
        makeSmoothCornersPort(),
        // Category: Sublayers
        CATEGORY_LAYOUT_CONTAINER CATEGORY_STROKE CATEGORY_SHADOW
            CATEGORY_TRANSFORM CATEGORY_FILTERS};
  } else {
    inputs = {
        // Main: HF
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        makeSizePort(),
        makeAnchorPort(),
        makeMasksToBoundsPort(),
        makeSublayerStackingPort(),
        // Main: LF
        makeBackgroundColorPort("Background", true),
        makeOpacityPort(),
        makeRadiusPort(),
        makeSmoothCornersPort(),
        // Category: Sublayers
        CATEGORY_LAYOUT_CONTAINER CATEGORY_STROKE CATEGORY_SHADOW
            CATEGORY_TRANSFORM CATEGORY_FILTERS};
  }
  return {
      Patch{
          .builtin = Builtin::SUBLAYER_CONTAINER,
          .name = "Sublayer Container",
          .prototype =
              "builtin.layer.sublayerPlaceholder", // Sublayer Container initial
                                                   // name was Sublayer
                                                   // Placeholder", we are
                                                   // keeping the name t avoid
                                                   // breaking existing
                                                   // references.
          .inputs = std::move(inputs),
          .editorData =
              PatchEditorData{
                  .libraryInfo =
                      {
                          .category = kEditorDataLibraryInfoCategoryOther,
                          .availableInComponentsOnly = true,
                      },
              },
      },
  };
}

#pragma mark - LayerInfoPatch

const folly::F14FastSet<PatchObservedEvent>& LayerInfoPatch::observedEvents(
    void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {
      PatchObservedEvent::LayerInfo,
      PatchObservedEvent::LayerLoopCount,
  };
  return observedEvents;
}

void LayerInfoPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopLayerID = ctx.readLoop(LayerPorts::LayerID);

  Loop outputLoopEnabled;
  outputLoopEnabled.reserve(inputLoopCount);
  Loop outputLoopPosition;
  outputLoopPosition.reserve(inputLoopCount);
  Loop outputLoopSize;
  outputLoopSize.reserve(inputLoopCount);
  Loop outputLoopScale;
  outputLoopScale.reserve(inputLoopCount);
  Loop outputLoopAnchor;
  outputLoopAnchor.reserve(inputLoopCount);
  Loop outputLoopParent;
  outputLoopParent.reserve(inputLoopCount);

  bool needsScheduleOnRunLoopNextFrame = false;
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const auto layerPatchIndexPath =
        ctx.layerPatchIndexPathFromLoop(inputLoopLayerID, loopIndex);
    const RenderLayer& l = ctx.getLayerMustCheckIfValid(layerPatchIndexPath);

    if (ctx.isDirtyAtLoopIndex(LayerPorts::LayerID, loopIndex)) {
      if (layerPatchIndexPath.empty()) {
        ctx.clearObservedLayerPath(loopIndex);
      } else {
        ctx.setObservedLayerPath(layerPatchIndexPath, loopIndex);
      }
    }

    bool layerEnabled = false;
    FloatVec2 layerSize = LayerDefaults::UNKNOWN_SIZE;
    FloatVec2 layerAnchor = LayerDefaults::ANCHOR;
    FloatVec3 layerScale = LayerDefaults::SCALE;
    PatchIndexPath layerParent = emptyPatchIndexPath();
    FloatVec3 layerPosition = LayerDefaults::POSITION;

    if (ctx.isFirstFrame()) {
      // Layers are always a frame behind, so skip the first frame and run on
      // the next one.
      needsScheduleOnRunLoopNextFrame = true;
    } else if (l.isValid()) {
      // Enabled layers will have layer information in the layer hierarchy, but
      // disabled layers will not.
      layerEnabled = true;

      // If the parent layer is deeper than the target layer, then this layer is
      // likely in the sublayer container of a component and returning the
      // direct parent would leak internals of the component. Instead, find the
      // parent at the same depth as this layer which should be the component,
      // which we appear to be inside.
      const auto layerDepth = layerPatchIndexPath.depth();
      auto parentLayerPath = l.parentLayerPath;
      while (parentLayerPath.depth() > layerDepth) {
        const auto grandparent = parentLayerPath.parent();
        if (!grandparent.has_value()) {
          // We should never get here, but just bail if we do.
          break;
        }
        parentLayerPath = std::move(*grandparent);
      }

      layerPosition = l.position;
      layerSize = l.size;
      layerScale = l.scale;
      layerAnchor = l.relativeTo;
      layerParent = std::move(parentLayerPath);
    }

    outputLoopEnabled.emplace_back(layerEnabled);
    outputLoopPosition.emplace_back(layerPosition);
    outputLoopSize.emplace_back(layerSize);
    outputLoopScale.emplace_back(layerScale);
    outputLoopAnchor.emplace_back(layerAnchor);
    outputLoopParent.emplace_back(std::move(layerParent));
  }

  ctx.writeLoop(Ports::LayerEnabled, std::move(outputLoopEnabled));
  ctx.writeLoop(Ports::LayerPosition, std::move(outputLoopPosition));
  ctx.writeLoop(Ports::LayerSize, std::move(outputLoopSize));
  ctx.writeLoop(Ports::LayerScale, std::move(outputLoopScale));
  ctx.writeLoop(Ports::LayerAnchor, std::move(outputLoopAnchor));
  ctx.writeLoop(Ports::LayerParent, std::move(outputLoopParent));

  if (needsScheduleOnRunLoopNextFrame) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch LayerInfoPatch::prototypePatch() const {
  return {
      .builtin = Builtin::LAYER_INFO,
      .name = "Layer Info",
      .inputs =
          {
              Port{
                  .name = "Layer",
                  .tag = LayerPorts::LayerID,
                  .typeInfo =
                      {Type::UNSTRUCTURED, SubtypeUnstructured::LayerID},
                  .defaultValue = Unstructured(IDInvalid),
              },
          },
      .outputs =
          {
              Port{
                  .name = "Enabled",
                  .tag = Ports::LayerEnabled,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = true,
              },
              Port{
                  .name = "Position",
                  .tag = Ports::LayerPosition,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Position},
                  .defaultValue = LayerDefaults::POSITION,
              },
              Port{
                  .name = "Size",
                  .tag = Ports::LayerSize,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Size},
                  .defaultValue = LayerDefaults::UNKNOWN_SIZE,
              },
              Port{
                  .name = "Scale",
                  .tag = Ports::LayerScale,
                  .typeInfo = {Type::VEC3, SubtypeFloat::Percent},
                  .defaultValue = LayerDefaults::SCALE,
              },
              Port{
                  .name = "Anchor",
                  .tag = Ports::LayerAnchor,
                  .typeInfo = {Type::VEC2, SubtypeFloat::Anchor},
                  .defaultValue = LayerDefaults::ANCHOR,
              },
              Port{
                  .name = "Parent",
                  .tag = Ports::LayerParent,
                  .typeInfo =
                      {Type::UNSTRUCTURED, SubtypeUnstructured::LayerID},
                  .defaultValue = LayerDefaults::UNKNOWN_PARENT,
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

#pragma mark - LayerPerspectiveGroupPatch

static Port makePerspectivePort() {
  return makeLayerPortForTag(
      LayerPorts::Perspective,
      LayerDefaults::PERSPECTIVE,
      PortEditorData{
          .category = LayerDefaults::Categories::PERSPECTIVE,
      });
}

static Port makePerspectiveOriginPort() {
  return makeLayerPortForTag(
      LayerPorts::PerspectiveOrigin,
      LayerDefaults::PERSPECTIVE_ORIGIN,
      PortEditorData{
          .category = LayerDefaults::Categories::PERSPECTIVE,
      });
}

static Port makePerspectiveRotationPort() {
  return makeLayerPortForTag(
      LayerPorts::PerspectiveRotation,
      LayerDefaults::PERSPECTIVE_ROTATION,
      PortEditorData{
          .category = LayerDefaults::Categories::PERSPECTIVE,
      });
}

std::vector<Patch> LayerPerspectiveGroupPatch::prototypePatches() const {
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
        // Main: LF
        // Background color, radius, smooth corners, and masks-to-bounds (clip)
        // are intentionally omitted: a Perspective Group is backed by a
        // CATransformLayer, which ignores these 2D-chrome properties.
        makeOpacityPort(),
        // Perspective Section
        makePerspectivePort(),
        makePerspectiveOriginPort(),
        makePerspectiveRotationPort(),
        // Content (placed below Perspective and directly above Layout)
        makeSublayerStackingPort(),
        // Stroke and Shadow are intentionally omitted: a Perspective Group is
        // a unified 3D perspective camera / non-perspective 2.5D container, not
        // a 2D chrome surface. Wrap it in a regular Group for stroke/shadow.
        CATEGORY_LAYOUT_CONTAINER CATEGORY_TRANSFORM CATEGORY_FILTERS};
  } else {
    inputs = {
        // Main: HF
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        makeSizePort(),
        makeAnchorPort(),
        // Main: LF
        // Background color, radius, smooth corners, and masks-to-bounds (clip)
        // are intentionally omitted: a Perspective Group is backed by a
        // CATransformLayer, which ignores these 2D-chrome properties.
        makeOpacityPort(),
        // Perspective Section
        makePerspectivePort(),
        makePerspectiveOriginPort(),
        makePerspectiveRotationPort(),
        // Content (placed below Perspective and directly above Layout)
        makeSublayerStackingPort(),
        // Stroke and Shadow are intentionally omitted: a Perspective Group is
        // a unified 3D perspective camera / non-perspective 2.5D container, not
        // a 2D chrome surface. Wrap it in a regular Group for stroke/shadow.
        CATEGORY_LAYOUT_CONTAINER CATEGORY_TRANSFORM CATEGORY_FILTERS};
  }
  return {
      Patch{
          .builtin = Builtin::LAYER_3D_SCENE_GROUP,
          .name = "Perspective Group",
          .prototype = "builtin.layer.scene3dgroup",
          .inputs = std::move(inputs),
          .editorData =
              PatchEditorData{
                  .libraryInfo =
                      {
                          .category = kEditorDataLibraryInfoCategoryBasics,
                      }},
      },
  };
}
} // namespace diamond::engine
