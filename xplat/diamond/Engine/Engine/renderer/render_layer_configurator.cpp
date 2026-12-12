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

#include "render_layer_configurator.h"

#include <PreferencesEngine/Preferences.h>
#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/ExecPatch.h>
#include <diamond/foundation/ExecPort.h>
#include <diamond/foundation/ImageResource.h>
#include <diamond/foundation/Resource.h>
#include <diamond/foundation/VideoResource.h>
#include <diamond/foundation/device_orientation.h>
#include <diamond/foundation/layer_defaults.h>
#include <diamond/foundation/render_layer.h>
#include <diamond/text/TextBuilder.h>
#include <diamond/utils/comparisons.h>
#include <yoga/Yoga.h>
#include "../builtins/layers.h"
#include "../evaluation/EvalBuiltinInstance.h"
#include "IntermediateLayer.h"
#include "YogaNodeContext.h"

#include "CustomYogaMeasurements.h"

#define DSetLayerPropertyAndMarkAsDirty(propertyName, newValue, frameNumber) \
  renderLayer.propertyName = newValue;                                       \
  renderLayer.lastDirtiedEngineFrame = frameNumber;

#define DSetConfigurationForChildrenAndMarkAsDirty(propertyName, newValue) \
  configurationStateForChildren.propertyName = newValue;                   \
  configurationStateForChildrenChanged = true;

using namespace diamond::text;
namespace diamond::engine {
RenderLayerConfigurator::RenderLayerConfigurator(const bool enabled)
    : renderLayer({
          .enable = enabled,
      }), // Invalid render layer if false
      builtin_(Builtin::DO_NOTHING) {}

RenderLayerConfigurator::RenderLayerConfigurator(
    const renderer::IntermediateLayer* const intermediateLayer)
    : configurationStateForChildren(), builtin_(intermediateLayer->builtin()) {
  if (intermediateLayer != nullptr) {
    renderLayer.layerPath = intermediateLayer->layerPath();

    instance_ = intermediateLayer->instance();

    if (intermediateLayer->layerPath() !=
        intermediateLayer->originalLayerPath()) {
      originalLayerPath_ = intermediateLayer->originalLayerPath();
    }
  }

  YGConfigRef config = YGConfigNew();

  // NOTE: We cannot use Yoga rounding, as we lay out all of our layers with
  // Yoga and turning this on will result in choppy animations. Rounding must be
  // applied manually where necessary.
  YGConfigSetPointScaleFactor(config, 0.0f);
  YGConfigSetErrata(config, YGErrataClassic);

  YGNodeRef node = YGNodeNewWithConfig(config);
  renderLayer.yogaNode = node;
  YogaNodeContext* context = new YogaNodeContext(renderLayer.layerPath, config);
  YGNodeSetContext(node, context);

  YGNodeStyleSetPositionType(node, YGPositionTypeAbsolute);
  YGNodeStyleSetPosition(node, YGEdgeLeft, 0);
  YGNodeStyleSetPosition(node, YGEdgeTop, 0);
  YGNodeStyleSetJustifyContent(node, YGJustifyFlexStart);
  layoutNeedsFinalization = true;

  bool hasStrokeAndShadow = true; // Most layers have these two helpers

  // Note that the Javascript patch will change the type based on an input port
  switch (builtin_) {
    // Shapes
    case Builtin::SHAPE_LAYER:
      renderLayer.type = RenderLayerType::SHAPE;
      break;
    case Builtin::RECTANGLE_LAYER:
    case Builtin::ELLIPSE_LAYER:
      renderLayer.type = RenderLayerType::STANDARD_SHAPE;
      if (builtin_ == Builtin::RECTANGLE_LAYER) {
        renderLayer.standardShape = StandardShape::RECTANGLE;
      } else if (builtin_ == Builtin::ELLIPSE_LAYER) {
        renderLayer.standardShape = StandardShape::ELLIPSE;
      }
      break;

    // Fills
    case Builtin::GRADIENT_LAYER:
      renderLayer.type = RenderLayerType::GRADIENT;
      helpers_.emplace_back(GradientConfiguratorHelper());
      hasStrokeAndShadow = false;
      break;
    case Builtin::COLOR_FILL_LAYER:
      renderLayer.type = RenderLayerType::COLOR_FILL;
      hasStrokeAndShadow = false;
      break;

    // Videos
    case Builtin::VIDEO_LAYER:
      renderLayer.type = RenderLayerType::VIDEO;
      helpers_.emplace_back(VideoConfiguratorHelper());
      break;
    case Builtin::KEYFRAMES1_LAYER:
      renderLayer.type = RenderLayerType::KEYFRAMES1;
      helpers_.emplace_back(VideoConfiguratorHelper());
      break;
    case Builtin::KEYFRAMES_LAYER:
      renderLayer.type = RenderLayerType::KEYFRAMES;
      helpers_.emplace_back(VideoConfiguratorHelper());
      break;
    case Builtin::HLS_LAYER:
      renderLayer.type = RenderLayerType::HLS;
      helpers_.emplace_back(VideoConfiguratorHelper());
      break;
    case Builtin::LOTTIE_LAYER:
      renderLayer.type = RenderLayerType::LOTTIE;
      helpers_.emplace_back(VideoConfiguratorHelper());
      break;

    // Text
    case Builtin::TEXT_LAYER:
    case Builtin::TEXT_INPUT_LAYER:
      renderLayer.type = RenderLayerType::TEXT;
      helpers_.emplace_back(TextConfiguratorHelper());
      break;

    // Effects
    case Builtin::PARTICLE_LAYER:
      renderLayer.type = RenderLayerType::PARTICLE;
      helpers_.emplace_back(ParticleConfiguratorHelper());
      helpers_.emplace_back(ImageContentsConfiguratorHelper());
      hasStrokeAndShadow = false;
      break;

    case Builtin::PRIVATE_BLUR_LAYER:
      renderLayer.type = RenderLayerType::PRIVATE_BLUR;
      helpers_.emplace_back(BlurConfiguratorHelper());
      hasStrokeAndShadow = false;
      break;

    case Builtin::PRIVATE_REFLECTIVE_LAYER:
      renderLayer.type = RenderLayerType::PRIVATE_REFLECTIVE_LAYER;
      helpers_.emplace_back(ReflectiveConfiguratorHelper());
      hasStrokeAndShadow = false;
      break;

    case Builtin::PRIVATE_REFLECTIVE_CONTAINER:
      renderLayer.type = RenderLayerType::PRIVATE_REFLECTIVE_CONTAINER;
      helpers_.emplace_back(ReflectiveContainerConfiguratorHelper());
      // Reflective glass supports shadow but not stroke.
      helpers_.emplace_back(ShadowConfiguratorHelper());
      hasStrokeAndShadow = false;
      break;

    case Builtin::PRIVATE_REFLECTIVE_ELEMENT:
      renderLayer.type = RenderLayerType::PRIVATE_REFLECTIVE_ELEMENT;
      // Reflective glass supports shadow but not stroke.
      helpers_.emplace_back(ShadowConfiguratorHelper());
      hasStrokeAndShadow = false;
      break;

    case Builtin::SHADER_LAYER:
      renderLayer.type = RenderLayerType::SHADER;
      helpers_.emplace_back(ShaderConfiguratorHelper());
      hasStrokeAndShadow = false;
      break;

    case Builtin::VIEW_3D_LAYER:
      renderLayer.type = RenderLayerType::VIEW_3D;
      helpers_.emplace_back(View3DConfiguratorHelper());
      hasStrokeAndShadow = false;
      break;

    case Builtin::MODEL_3D_LAYER:
      renderLayer.type = RenderLayerType::MODEL_3D;
      helpers_.emplace_back(Model3DContentsConfiguratorHelper());
      hasStrokeAndShadow = false;
      break;

    case Builtin::GROUP_3D_LAYER:
      renderLayer.type = RenderLayerType::GROUP_3D;
      hasStrokeAndShadow = false;
      break;

    case Builtin::CLONE_LAYER:
      renderLayer.type = RenderLayerType::CLONE_LAYER;
      helpers_.emplace_back(CloneConfiguratorHelper());
      break;

    case Builtin::IMAGE_LAYER:
      helpers_.emplace_back(ImageContentsConfiguratorHelper());
      renderLayer.type = RenderLayerType::IMAGE;
      break;

    case Builtin::LAYER:
    case Builtin::YOGA_LAYER:
    case Builtin::SUBLAYER_CONTAINER:
      helpers_.emplace_back(ImageContentsConfiguratorHelper());
      renderLayer.type = RenderLayerType::DEFAULT;
      break;

    case Builtin::LAYER_3D_SCENE_GROUP:
      renderLayer.type = RenderLayerType::SCENE_GROUP;
      // Perspective Group does not support stroke or shadow (see layers.cpp).
      // Skip attaching those helpers so any stale values from older documents
      // are not rendered.
      hasStrokeAndShadow = false;
      break;

    case Builtin::STATIC_MAP_LAYER:
      helpers_.emplace_back(StaticMapConfiguratorHelper());
      renderLayer.type = RenderLayerType::STATIC_MAP;
      break;

    case Builtin::MAP_VIEW_LAYER:
      helpers_.emplace_back(MapViewConfiguratorHelper());
      renderLayer.type = RenderLayerType::MAP_VIEW;
      break;

    default:
      DEReportMustFix(
          "Layer was created from an unknown Patch type %hu",
          static_cast<uint16_t>(builtin_));
      renderLayer.type = RenderLayerType::DEFAULT;
      break;
  }

  if (hasStrokeAndShadow) {
    helpers_.emplace_back(ShadowConfiguratorHelper());
    helpers_.emplace_back(StrokeConfiguratorHelper());
  }

  // Configure the measure functions
  switch (builtin_) {
    case Builtin::TEXT_LAYER:
    case Builtin::TEXT_INPUT_LAYER: {
      // This is captured by the lambda and re-used, which makes it faster
      std::shared_ptr<TextBuilder> textBuilder =
          std::make_shared<TextBuilder>();

      YogaNodeContext::setYogaMeasureLambda(
          renderLayer.yogaNode,
          [textBuilder, this](
              YGNodeConstRef node,
              YogaNodeContext* nodeContext,
              float width,
              YGMeasureMode widthMode,
              float height,
              YGMeasureMode heightMode) {
            // Only use capheight baseline if enabled in parent and our height
            // is auto-size.
            const bool useCapHeightBaseline =
                parentUsesCapHeightBaseline_ && _size.y.isAuto();
            const auto text = renderLayer.text.value_or(TextSettings());
            return measureText(
                textBuilder,
                _size,
                text,
                nodeContext,
                width,
                height,
                useCapHeightBaseline);
          });

      hasCustomYogaMeasure_ = true;

      break;
    }

    case Builtin::SHAPE_LAYER: {
      // Older shaper layers didn't have a size port and don't auto-size. The
      // upgrade was breaking, so we support the old behavior. If there is a
      // size port is is new behavior.
      const bool isNewStyleShapeLayer = instance_
          ? (instance_->inputPortWithTag(LayerPorts::Size) != nullptr)
          : false;
      if (isNewStyleShapeLayer) {
        YogaNodeContext::setYogaMeasureLambda(
            renderLayer.yogaNode,
            [this](
                YGNodeConstRef node,
                YogaNodeContext* nodeContext,
                float width,
                YGMeasureMode widthMode,
                float height,
                YGMeasureMode heightMode) {
              return measureShape(_size, renderLayer.path, width, height);
            });
        hasCustomYogaMeasure_ = true;
      } else {
        // Old-style shape layers also have a different default anchor point
        // (and no anchor port, so the default is always used)
        relativeTo_ = {0.5f, 0.5f};
      }
      break;
    }

    default:
      // Most layers do not use a custom measure function
      break;
  }
}

RenderLayerConfigurator::~RenderLayerConfigurator() {
  if (YGNodeRef yogaNode = renderLayer.yogaNode) {
    void* context = YGNodeGetContext(yogaNode);
    YGNodeSetContext(yogaNode, nullptr);
    YGNodeFree(yogaNode);
    if (context) {
      delete static_cast<YogaNodeContext*>(context);
    }

    renderLayer.yogaNode = nullptr;
  } else if (!hasNeverConfigured_) {
    DEReportMustFix(
        "The yoga node has already been freed (by another configurator?). Each RenderLayer should have a single configurator. No one else should be freeing our Yoga node.");
  }
}

bool RenderLayerConfigurator::isValid(void) const {
  return renderLayer.isValid();
}

void RenderLayerConfigurator::configure(
    const bool forceUpdate,
    const FrameNumber currentFrame) {
  const LoopIndex loopIndex = renderLayer.layerPath.legacyLoopIndex();
  const bool innerForceUpdate = hasNeverConfigured_ || forceUpdate;
  hasNeverConfigured_ = false;

  bool foundChangedPort = false;

  // There are a few rare output ports that layers have. They are used to store
  // derived state that the layer patch calculated, such as NetworkImage loaded
  // from the network. We have to check each one, because EvalBuiltinInstance's
  // inputIsDirtyOrMainHasChanged doesn't know if outputs have changed.
  for (const auto& output : instance_->outputs()) {
    if (configurePort(
            &output, loopIndex, innerForceUpdate, false, currentFrame)) {
      foundChangedPort = true;
    }
  }

  if (!innerForceUpdate && !foundChangedPort &&
      !instance_->inputIsDirtyOrMainHasChanged(currentFrame)) {
    // Nothing to do. Can bail early
    return;
  }

  // Process Inputs
  for (const auto& input : instance_->inputs()) {
    if (configurePort(
            &input, loopIndex, innerForceUpdate, false, currentFrame)) {
      foundChangedPort = true;
    }
  }

  if (needsHelperDrivenPortUpdate()) {
    for (const auto& input : instance_->inputs()) {
      if (configurePort(&input, loopIndex, false, true, currentFrame)) {
        foundChangedPort = true;
      }
    }
  }

  // Finalize if anything changed
  if (foundChangedPort) {
    finalizeConfiguration(currentFrame);
  }
}

bool RenderLayerConfigurator::configurePort(
    const EvalPort* port,
    const LoopIndex loopIndex,
    const bool forceUpdate,
    const bool helperDrivenUpdate,
    const FrameNumber currentFrame) {
  const bool shouldUpdate = forceUpdate || port->isDirty(currentFrame) ||
      (helperDrivenUpdate && helperShouldForceUpdatePort(port->tag()));
  if (shouldUpdate) {
    const auto& value = port->readValue(loopIndex);
    const auto& typeInfo = port->execPort()->typeInfo();
    updateValue(port->tag(), typeInfo, value, currentFrame);

    const bool hasConnection = port->execPort()->rawReadsFrom() != nullptr;
    for (auto& helper : helpers_) {
      // TODO: Once we are macOS 14+ we can use std::visit here.
      if (auto imageHelper =
              std::get_if<ImageContentsConfiguratorHelper>(&helper)) {
        imageHelper->updateValue(
            port->tag(),
            typeInfo,
            value,
            builtin_,
            hasConnection,
            currentFrame,
            layoutNeedsFinalization);
      } else if (
          auto model3DHelper =
              std::get_if<Model3DContentsConfiguratorHelper>(&helper)) {
        model3DHelper->updateValue(
            port->tag(),
            typeInfo,
            value,
            builtin_,
            hasConnection,
            currentFrame,
            layoutNeedsFinalization);
      } else if (
          auto shadowHelper = std::get_if<ShadowConfiguratorHelper>(&helper)) {
        shadowHelper->updateValue(
            port->tag(),
            typeInfo,
            value,
            builtin_,
            hasConnection,
            currentFrame,
            layoutNeedsFinalization);
      } else if (
          auto staticMapHelper =
              std::get_if<StaticMapConfiguratorHelper>(&helper)) {
        staticMapHelper->updateValue(
            port->tag(),
            typeInfo,
            value,
            builtin_,
            hasConnection,
            currentFrame,
            layoutNeedsFinalization);
      } else if (
          auto mapViewHelper =
              std::get_if<MapViewConfiguratorHelper>(&helper)) {
        mapViewHelper->updateValue(
            port->tag(),
            typeInfo,
            value,
            builtin_,
            hasConnection,
            currentFrame,
            layoutNeedsFinalization);
      } else if (
          auto strokeHelper = std::get_if<StrokeConfiguratorHelper>(&helper)) {
        strokeHelper->updateValue(
            port->tag(),
            typeInfo,
            value,
            builtin_,
            hasConnection,
            currentFrame,
            layoutNeedsFinalization);
      } else if (
          auto gradientHelper =
              std::get_if<GradientConfiguratorHelper>(&helper)) {
        gradientHelper->updateValue(
            port->tag(),
            typeInfo,
            value,
            builtin_,
            hasConnection,
            currentFrame,
            layoutNeedsFinalization);
      } else if (
          auto blurHelper = std::get_if<BlurConfiguratorHelper>(&helper)) {
        blurHelper->updateValue(
            port->tag(),
            typeInfo,
            value,
            builtin_,
            hasConnection,
            currentFrame,
            layoutNeedsFinalization);
      } else if (
          auto reflectiveHelper =
              std::get_if<ReflectiveConfiguratorHelper>(&helper)) {
        reflectiveHelper->updateValue(
            port->tag(),
            typeInfo,
            value,
            builtin_,
            hasConnection,
            currentFrame,
            layoutNeedsFinalization);
      } else if (
          auto reflectiveContainerHelper =
              std::get_if<ReflectiveContainerConfiguratorHelper>(&helper)) {
        reflectiveContainerHelper->updateValue(
            port->tag(),
            typeInfo,
            value,
            builtin_,
            hasConnection,
            currentFrame,
            layoutNeedsFinalization);
      } else if (
          auto cloneHelper = std::get_if<CloneConfiguratorHelper>(&helper)) {
        cloneHelper->updateValue(
            port->tag(),
            typeInfo,
            value,
            builtin_,
            hasConnection,
            currentFrame,
            layoutNeedsFinalization);
      } else if (
          auto particleHelper =
              std::get_if<ParticleConfiguratorHelper>(&helper)) {
        particleHelper->updateValue(
            port->tag(),
            typeInfo,
            value,
            builtin_,
            hasConnection,
            currentFrame,
            layoutNeedsFinalization);
      } else if (
          auto videoHelper = std::get_if<VideoConfiguratorHelper>(&helper)) {
        videoHelper->updateValue(
            port->tag(),
            typeInfo,
            value,
            builtin_,
            hasConnection,
            currentFrame,
            layoutNeedsFinalization);
      } else if (
          auto textHelper = std::get_if<TextConfiguratorHelper>(&helper)) {
        textHelper->updateValue(
            port->tag(),
            typeInfo,
            value,
            builtin_,
            hasConnection,
            currentFrame,
            layoutNeedsFinalization);
      } else if (
          auto shaderHelper = std::get_if<ShaderConfiguratorHelper>(&helper)) {
        shaderHelper->updateValue(
            port->tag(),
            typeInfo,
            value,
            builtin_,
            hasConnection,
            currentFrame,
            layoutNeedsFinalization);
      } else if (
          auto view3DHelper = std::get_if<View3DConfiguratorHelper>(&helper)) {
        view3DHelper->updateValue(
            port->tag(),
            typeInfo,
            value,
            builtin_,
            hasConnection,
            currentFrame,
            layoutNeedsFinalization);
      } else {
        assert(0); // Unhandled RenderLayerConfiguratorHelper. Be sure to add
                   // check here!
      }
    }
  }
  return shouldUpdate;
}

bool RenderLayerConfigurator::needsHelperDrivenPortUpdate(void) const {
  for (const auto& helper : helpers_) {
    if (const auto shaderHelper =
            std::get_if<ShaderConfiguratorHelper>(&helper)) {
      if (shaderHelper->needsDynamicUniformRehydration()) {
        return true;
      }
    }
  }
  return false;
}

bool RenderLayerConfigurator::helperShouldForceUpdatePort(
    const PortTag tag) const {
  for (const auto& helper : helpers_) {
    if (const auto shaderHelper =
            std::get_if<ShaderConfiguratorHelper>(&helper)) {
      if (shaderHelper->shouldForceUpdatePort(tag)) {
        return true;
      }
    }
  }
  return false;
}

void RenderLayerConfigurator::updateValue(
    PortTag tag,
    const TypeInfo& portTypeInfo,
    const Value& value,
    FrameNumber currentFrame) {
  switch (tag) {
#pragma mark Default Configuration
    case LayerPorts::Rotation:
      DSetLayerPropertyAndMarkAsDirty(rotation, value, currentFrame) break;

    case LayerPorts::ReflectiveElementOperation:
      DSetLayerPropertyAndMarkAsDirty(
          reflectiveElementOperation, value, currentFrame) break;

    case LayerPorts::Pivot:
      DSetLayerPropertyAndMarkAsDirty(pivot, value, currentFrame)
          // When the pivot changes, it will chang our logic to copy from yoga
          // to the layer, which factors in the pivot, so we have to trigger
          // layout to run to mark the yoga node as dirty even though this does
          // not affect yoga layout itself directly.
          layoutNeedsFinalization = true;
      break;

    case LayerPorts::BackgroundColor:
      DSetLayerPropertyAndMarkAsDirty(
          backgroundColor, value, currentFrame) break;

    case LayerPorts::ForegroundColor:
      DSetLayerPropertyAndMarkAsDirty(
          foregroundColor, value, currentFrame) break;

    case LayerPorts::Opacity:
      DSetLayerPropertyAndMarkAsDirty(opacity, value, currentFrame) break;

    case LayerPorts::Scale:
      // The only valid types we can have for scale is Float and Vec3
      if (portTypeInfo.type == Type::FLOAT) {
        // For Float this will be later casted as a Vec3 with all components set
        // as the float value.
        // In case the underlying value was stored as a different type we make
        // sure to convert it to Float first.
        DSetLayerPropertyAndMarkAsDirty(
            scale, Value(static_cast<Float>(value)), currentFrame)
      } else if (portTypeInfo.type == Type::VEC3) {
        DSetLayerPropertyAndMarkAsDirty(
            scale, resolveVectorDependency(value, portTypeInfo), currentFrame)
      }
      break;

    case LayerPorts::MasksToBounds:
      DSetLayerPropertyAndMarkAsDirty(masksToBounds, value, currentFrame) break;

    case LayerPorts::Radius:
      // The only valid types we can have for cornerRadius is Float and Vec4
      if (portTypeInfo.type == Type::FLOAT) {
        // For Float this will be later casted as a vec4 with all components set
        // as the float value
        DSetLayerPropertyAndMarkAsDirty(cornerRadius, value, currentFrame)
      } else if (portTypeInfo.type == Type::VEC4) {
        DSetLayerPropertyAndMarkAsDirty(
            cornerRadius,
            resolveVectorDependency(value, portTypeInfo),
            currentFrame)
      }
      break;

    case LayerPorts::SmoothCorners:
      DSetLayerPropertyAndMarkAsDirty(
          smoothCorners, static_cast<Bool>(value), currentFrame) break;

    case LayerPorts::Shape:
      DSetLayerPropertyAndMarkAsDirty(
          path, value, currentFrame) if (hasCustomYogaMeasure_) {
        // Invalidate the calculated size
        YGNodeMarkDirty(renderLayer.yogaNode);
      }
      break;

    case LayerPorts::ContentMode:
      DSetLayerPropertyAndMarkAsDirty(
          contentMode, ContentMode(Integer(value)), currentFrame) break;

#pragma mark Javascript patches
    /*
     Javascript patches are odd in that they can reconfigure themselves.
     */
    case LayerPorts::RenderLayerType:
      DSetLayerPropertyAndMarkAsDirty(
          type, RenderLayerType(Integer(value)), currentFrame)
          layoutNeedsFinalization = true;
      break;

    case LayerPorts::StandardShape:
      DSetLayerPropertyAndMarkAsDirty(
          standardShape, StandardShape(Integer(value)), currentFrame) break;

#pragma mark Contents
    case LayerPorts::Video:
      DSetLayerPropertyAndMarkAsDirty(contents, value, currentFrame) break;

    case LayerPorts::KeyframesFile:
      DSetLayerPropertyAndMarkAsDirty(contents, value, currentFrame) break;

    case LayerPorts::LottieAnimation:
      DSetLayerPropertyAndMarkAsDirty(contents, value, currentFrame) break;

#pragma mark Perspective Group
    case LayerPorts::Perspective:
      DSetLayerPropertyAndMarkAsDirty(perspective, value, currentFrame) break;

    case LayerPorts::PerspectiveOrigin:
      DSetLayerPropertyAndMarkAsDirty(sceneOrigin, value, currentFrame) break;

    case LayerPorts::PerspectiveRotation:
      DSetLayerPropertyAndMarkAsDirty(sceneRotation, value, currentFrame) break;

    case LayerPorts::Model3DOrigin:
      DSetLayerPropertyAndMarkAsDirty(model3DOrigin, value, currentFrame) break;
    case LayerPorts::Model3DOriginRotation:
      DSetLayerPropertyAndMarkAsDirty(
          model3DOriginRotation, value, currentFrame) break;
    case LayerPorts::Model3DOriginScale:
      DSetLayerPropertyAndMarkAsDirty(
          model3DOriginScale, value, currentFrame) break;
    case LayerPorts::Model3DOriginOrientation:
      DSetLayerPropertyAndMarkAsDirty(
          model3DOriginOrientation, value, currentFrame) break;
    case LayerPorts::Setup3D:
      DSetLayerPropertyAndMarkAsDirty(setup3D, value, currentFrame) break;

#pragma mark Layout Configuration
    case LayerPorts::FlexLayoutEnabled:
      DSetConfigurationForChildrenAndMarkAsDirty(layoutEnabled, value)
          layoutNeedsFinalization = true;
      break;

    case LayerPorts::FlexDirection:
      DSetConfigurationForChildrenAndMarkAsDirty(
          flexDirection, FlexDirection(Integer(value)))
          DSetConfigurationForChildrenAndMarkAsDirty(
              flexWrap,
              configurationStateForChildren.flexDirection ==
                  FlexDirection::GRID) layoutNeedsFinalization = true;
      break;

    case LayerPorts::FlexAlignItems:
      layoutAlignItems_ = value;
      layoutNeedsFinalization = true;
      break;

    case LayerPorts::FlexAlignSelf:
      layoutAlignSelf_ = FlexAlignSelf(Integer(value));
      layoutNeedsFinalization = true;
      break;

    case LayerPorts::FlexSpacing:
      layoutSpacing_ = value;
      layoutNeedsFinalization = true;

      DSetConfigurationForChildrenAndMarkAsDirty(
          flexSpacing, layoutSpacing_.asFloatVec2()) break;

    case LayerPorts::FlexMargin:
      layoutMargin_ = value;
      layoutNeedsFinalization = true;
      break;

    case LayerPorts::FlexPadding:
      layoutPadding_ = value;
      layoutNeedsFinalization = true;
      break;

    case LayerPorts::LayoutWithCapHeightBaseline:
      DSetConfigurationForChildrenAndMarkAsDirty(withCapHeightBaseline, value);
      break;

    case LayerPorts::SublayerStacking:
      DSetConfigurationForChildrenAndMarkAsDirty(
          layoutSublayerStacking,
          static_cast<SublayerStacking>(static_cast<Integer>(value)));
      break;

    case LayerPorts::PositionType:
      positionType_ = static_cast<PositionType>(Integer(value));
      layoutNeedsFinalization = true;
      break;

    case LayerPorts::Anchor:
      relativeTo_ = value;
      layoutNeedsFinalization = true;
      break;

    case LayerPorts::Position:
      positionFloats_ = value;
      layoutNeedsFinalization = true;
      break;

    case LayerPorts::Size:
      _size = value;
      // Anything other than DimensionVec2 should be treated as a legacy size
      sizeIsLegacyType_ = portTypeInfo.type != Type::DIMENSION_VEC2;
      layoutNeedsFinalization = true;
      break;

    case LayerPorts::BlendMode:
      DSetLayerPropertyAndMarkAsDirty(
          blendMode, BlendMode(Integer(value)), currentFrame);
      break;

    case LayerPorts::ContentLayerEffects:
      DSetLayerPropertyAndMarkAsDirty(
          contentLayerEffects, LayerEffects(value), currentFrame);
      break;

    default:
      break;
  }
}

inline bool isAuto(const Dimension& d, bool legacy) {
  if (legacy) {
    return d.value == 0;
  }
  return d.type == DimensionType::AUTO;
};

// Adjusts layer size to account for auto-sized dimensions, if any. Do this in
// the engine where possible so layout knows the true size. Keep in sync with
// adjustLayerSize() in DRViewRenderer.mm.
// TODO: This method should probably not exist. Auto sizing is
// supported by Yoga without this pre-config
inline FloatVec2 adjustLayerSize(
    const DimensionVec2& specifiedDimension,
    const FloatVec2& containerSize,
    const FloatVec2& naturalSize,
    ContentMode contentMode,
    bool legacySize) {
  FloatVec2 specifiedSize = specifiedDimension.asFloatVec2();
  if (diamond::math::FloatIsZero(naturalSize.x) ||
      diamond::math::FloatIsZero(naturalSize.y)) {
    return specifiedSize; // if either dimension not specified in natural size,
                          // we cannot adjust
  } else if (
      isAuto(specifiedDimension.x, legacySize) &&
      isAuto(specifiedDimension.y, legacySize)) {
    return naturalSize;
  } else if (isAuto(specifiedDimension.x, legacySize)) {
    if (contentMode == ContentMode::TILE) {
      return FloatVec2{naturalSize.x, specifiedSize.y};
    } else {
      return FloatVec2{
          specifiedSize.y / naturalSize.y * naturalSize.x, specifiedSize.y};
    }
  } else if (isAuto(specifiedDimension.y, legacySize)) {
    if (contentMode == ContentMode::TILE) {
      return FloatVec2{specifiedSize.x, naturalSize.y};
    } else {
      return FloatVec2{
          specifiedSize.x, specifiedSize.x / naturalSize.x * naturalSize.y};
    }
  } else {
    return specifiedSize;
  }
}

// This method is a sort of "combiner" when there are multiple port values that
// are combined together into RenderLayer properties. This way we can update
// those single properties, mark that meta-property for RenderLayer as dirty,
// and then combine them all at once.
void RenderLayerConfigurator::finalizeConfiguration(FrameNumber currentFrame) {
  for (auto& helper : helpers_) {
    // TODO: Once we are macOS 14+ we can use std::visit here.
    if (auto imageHelper =
            std::get_if<ImageContentsConfiguratorHelper>(&helper)) {
      imageHelper->finalizeConfiguration(renderLayer, currentFrame);
    } else if (
        auto model3DHelper =
            std::get_if<Model3DContentsConfiguratorHelper>(&helper)) {
      model3DHelper->finalizeConfiguration(renderLayer, currentFrame);
    } else if (
        auto shadowHelper = std::get_if<ShadowConfiguratorHelper>(&helper)) {
      shadowHelper->finalizeConfiguration(renderLayer, currentFrame);
    } else if (
        auto staticMapHelper =
            std::get_if<StaticMapConfiguratorHelper>(&helper)) {
      staticMapHelper->finalizeConfiguration(renderLayer, currentFrame);
    } else if (
        auto mapViewHelper = std::get_if<MapViewConfiguratorHelper>(&helper)) {
      mapViewHelper->finalizeConfiguration(renderLayer, currentFrame);
    } else if (
        auto strokeHelper = std::get_if<StrokeConfiguratorHelper>(&helper)) {
      strokeHelper->finalizeConfiguration(renderLayer, currentFrame);
    } else if (
        auto gradientHelper =
            std::get_if<GradientConfiguratorHelper>(&helper)) {
      gradientHelper->finalizeConfiguration(renderLayer, currentFrame);
    } else if (auto blurHelper = std::get_if<BlurConfiguratorHelper>(&helper)) {
      blurHelper->finalizeConfiguration(renderLayer, currentFrame);
    } else if (
        auto reflectiveHelper =
            std::get_if<ReflectiveConfiguratorHelper>(&helper)) {
      reflectiveHelper->finalizeConfiguration(renderLayer, currentFrame);
    } else if (
        auto reflectiveContainerHelper =
            std::get_if<ReflectiveContainerConfiguratorHelper>(&helper)) {
      reflectiveContainerHelper->finalizeConfiguration(
          renderLayer, currentFrame);
    } else if (
        auto cloneHelper = std::get_if<CloneConfiguratorHelper>(&helper)) {
      cloneHelper->finalizeConfiguration(renderLayer, currentFrame);
    } else if (
        auto particleHelper =
            std::get_if<ParticleConfiguratorHelper>(&helper)) {
      particleHelper->finalizeConfiguration(renderLayer, currentFrame);
    } else if (
        auto videoHelper = std::get_if<VideoConfiguratorHelper>(&helper)) {
      videoHelper->finalizeConfiguration(renderLayer, currentFrame);
    } else if (auto textHelper = std::get_if<TextConfiguratorHelper>(&helper)) {
      textHelper->finalizeConfiguration(renderLayer, currentFrame);
    } else if (
        auto shaderHelper = std::get_if<ShaderConfiguratorHelper>(&helper)) {
      shaderHelper->finalizeConfiguration(renderLayer, currentFrame);
    } else if (
        auto view3DHelper = std::get_if<View3DConfiguratorHelper>(&helper)) {
      view3DHelper->finalizeConfiguration(renderLayer, currentFrame);
    } else {
      assert(0); // Unhandled RenderLayerConfiguratorHelper. Be sure to add
                 // check here!
    }
  }
}

static inline void clearMargins(const YGNodeRef yogaNode) {
  YGNodeStyleSetMargin(yogaNode, YGEdgeTop, YGUndefined);
  YGNodeStyleSetMargin(yogaNode, YGEdgeRight, YGUndefined);
  YGNodeStyleSetMargin(yogaNode, YGEdgeBottom, YGUndefined);
  YGNodeStyleSetMargin(yogaNode, YGEdgeLeft, YGUndefined);
}

void RenderLayerConfigurator::finalizeLayoutConfiguration(
    const ParentToChildLayerConfigurationState& parentContext,
    const ImageSizeGetter& imageSizeGetter,
    const bool isFirstChild,
    const FrameNumber currentFrame) {
  renderLayer.lastDirtiedEngineFrame = currentFrame;

  // Propagate isInsideScene3DGroup from parent context
  // A layer is "inside" a Perspective Group if its parent propagated that
  // context
  renderLayer.isInsideScene3DGroup = parentContext.isInsideScene3DGroup;

  // For our children: ONLY Perspective Groups propagate the 3D context.
  // Standard Groups act as flattening boundaries and reset the context.
  // This allows a Perspective Group wrapped in a Standard Group to have its own
  // perspective.
  const bool childrenAreInside3DSceneGroup =
      (renderLayer.type == RenderLayerType::SCENE_GROUP);
  if (configurationStateForChildren.isInsideScene3DGroup !=
      childrenAreInside3DSceneGroup) {
    DSetConfigurationForChildrenAndMarkAsDirty(
        isInsideScene3DGroup, childrenAreInside3DSceneGroup);
  }

  parentUsesCapHeightBaseline_ =
      parentContext.layoutEnabled && parentContext.withCapHeightBaseline;
  if (hasCustomYogaMeasure_) {
    // TODO: I don't believe this should be needed unless we change
    // something invisible to Yoga (such as text, path, withCapHeightBaseline,
    // etc). However, it is needed even for Yoga-visible things, for example we
    // don't get re-measured when changing from a definite size to Auto. I
    // believe it is because we are configuring the YogaNode incorrectly. See
    // other comments for this same task.
    YGNodeMarkDirty(renderLayer.yogaNode);
  }

  const YGNodeRef yogaNode = renderLayer.yogaNode;

  if (!parentContext.layoutEnabled) {
    if (renderLayer.isKindOfFillType()) {
      // If the layer is not inside a layout container, then just defaults to
      // 100% in both axis.
      YGNodeStyleSetWidthPercent(yogaNode, 100);
      YGNodeStyleSetHeightPercent(yogaNode, 100);
      YGNodeStyleSetPositionType(yogaNode, YGPositionTypeAbsolute);
      YGNodeStyleSetPosition(yogaNode, YGEdgeLeft, 0);
      YGNodeStyleSetPosition(yogaNode, YGEdgeTop, 0);
      YGNodeStyleSetJustifyContent(yogaNode, YGJustifyFlexStart);
      layoutNeedsFinalization = false;
      return;
    }
  }

  // Helper functions
  const auto yogaAlign = [](const Float& anchor) -> YGAlign {
    if (anchor < 1.0 / 3.f) {
      return YGAlignFlexStart;
    } else if (anchor > 2.0f / 3.f) {
      return YGAlignFlexEnd;
    } else {
      return YGAlignCenter;
    }
  };

  // Helper Fn to work out our YGJustify enum value from our Spacing type
  const auto yogaJustify = [](const Spacing& s,
                              const Float& anchor) -> YGJustify {
    if (s.type == SpacingType::AROUND) {
      return YGJustifySpaceEvenly;
    } else if (s.type == SpacingType::BETWEEN) {
      return YGJustifySpaceBetween;
    } else {
      // Fall back to using the anchor
      if (anchor < 1.0 / 3) {
        return YGJustifyFlexStart;
      } else if (anchor > 2.0 / 3) {
        return YGJustifyFlexEnd;
      } else {
        return YGJustifyCenter;
      }
    }
  };

  const auto yogaDirection =
      [](const FlexDirection& direction) -> YGFlexDirection {
    switch (direction) {
      case FlexDirection::COLUMN:
        return YGFlexDirectionColumn;
      case FlexDirection::ROW:
      case FlexDirection::GRID:
      default:
        return YGFlexDirectionRow;
    }
  };

  const FloatVec2 spacing = layoutSpacing_.asFloatVec2();

  // Configure container properties (if layout is off then we don't need to
  // configure a lot)
  if (configurationStateForChildren.layoutEnabled) {
    // Flex Direction (We only support vertical/horizontal and not the reverse
    // options)
    YGFlexDirection yogaFlexDirection =
        yogaDirection(configurationStateForChildren.flexDirection);
    YGNodeStyleSetFlexDirection(yogaNode, yogaFlexDirection);

    // If we have selected "Grid" then we also want to enable Wrap
    YGNodeStyleSetFlexWrap(
        yogaNode,
        configurationStateForChildren.flexWrap ? YGWrapWrap : YGWrapNoWrap);

    // layoutAlignItems_ maps to align/justify (based on direction)
    // layoutSpacing_ - will be passed down to child layers and used as
    // additional margin
    YGAlign alignItems;
    YGJustify justifyItems;
    if (flexDirectionIsVertical(configurationStateForChildren.flexDirection)) {
      // X will apply to align
      // Y will apply to justify
      alignItems = yogaAlign(layoutAlignItems_.y);
      justifyItems = yogaJustify(layoutSpacing_.x, layoutAlignItems_.x);
    } else {
      // Y will apply to align
      // X will apply to justify
      alignItems = yogaAlign(layoutAlignItems_.x);
      justifyItems = yogaJustify(layoutSpacing_.y, layoutAlignItems_.y);
    }
    YGNodeStyleSetAlignItems(yogaNode, alignItems);
    YGNodeStyleSetAlignContent(yogaNode, alignItems);
    YGNodeStyleSetJustifyContent(yogaNode, justifyItems);
    if (configurationStateForChildren.flexJustify !=
        (FlexJustifyContent)justifyItems) {
      // Be careful when setting configurationStateForChildrenChanged in this
      // method. If we always raise the flag then we will run this for the
      // children, which will also raise the flag and so on.
      DSetConfigurationForChildrenAndMarkAsDirty(
          flexJustify, (FlexJustifyContent)justifyItems);
    }

    // Set spacing for this layer on the node itself, but Yoga only supports
    // positive gap values, so only set it if it is positive. We handle negative
    // values separately by adjusting margins.
    YGNodeStyleSetGap(
        yogaNode, YGGutterColumn, spacing.x > 0.f ? spacing.x : YGUndefined);
    YGNodeStyleSetGap(
        yogaNode, YGGutterRow, spacing.y > 0.f ? spacing.y : YGUndefined);

    // Padding (only applicable for layout containers)
    YGNodeStyleSetPadding(yogaNode, YGEdgeTop, layoutPadding_.x);
    YGNodeStyleSetPadding(yogaNode, YGEdgeRight, layoutPadding_.y);
    YGNodeStyleSetPadding(yogaNode, YGEdgeBottom, layoutPadding_.z);
    YGNodeStyleSetPadding(yogaNode, YGEdgeLeft, layoutPadding_.w);
  } else {
    // Reset values to defaults.
    YGNodeStyleSetAlignItems(yogaNode, YGAlignAuto);
    YGNodeStyleSetAlignContent(yogaNode, YGAlignAuto);
    YGNodeStyleSetJustifyContent(yogaNode, YGJustifyFlexStart);

    YGNodeStyleSetFlexWrap(yogaNode, YGWrapNoWrap);
    YGNodeStyleSetFlexDirection(yogaNode, YGFlexDirectionColumn);

    YGNodeStyleSetGap(yogaNode, YGGutterColumn, YGUndefined);
    YGNodeStyleSetGap(yogaNode, YGGutterRow, YGUndefined);

    YGNodeStyleSetPadding(yogaNode, YGEdgeTop, YGUndefined);
    YGNodeStyleSetPadding(yogaNode, YGEdgeRight, YGUndefined);
    YGNodeStyleSetPadding(yogaNode, YGEdgeBottom, YGUndefined);
    YGNodeStyleSetPadding(yogaNode, YGEdgeLeft, YGUndefined);
  }

  // We need to calculate these properties regardless of layout status (as
  // everything passes through layout)
  Position position = Position(
      parentContext.layoutEnabled ? positionType_ : PositionType::ABSOLUTE,
      positionFloats_);
  FloatVec3 calculatedPosition = position.calculatedPosition();
  YGNodeStyleSetPosition(yogaNode, YGEdgeLeft, calculatedPosition.x);
  YGNodeStyleSetPosition(yogaNode, YGEdgeTop, calculatedPosition.y);

  FloatVec2 size = _size.asFloatVec2();
  const bool growX = _size.x.type == DimensionType::GROW;
  const bool growY = _size.y.type == DimensionType::GROW;

  // Fills still need to size to the parent manually. We cannot just set to grow
  // because grow will ignore the padding and we have to fill the whole thing.
  const bool isKindOfFillType = renderLayer.isKindOfFillType();

  // Set up whether we are auto sized so in the renderer we can be sure to size
  // this layer properly
  renderLayer.widthIsAuto = isAuto(_size.x, sizeIsLegacyType_);
  renderLayer.heightIsAuto = isAuto(_size.y, sizeIsLegacyType_);

  // If this layer is auto sized, then we have to always run this for its
  // children to make sure that we are auto-sized properly.
  if (renderLayer.widthIsAuto || renderLayer.heightIsAuto) {
    configurationStateForChildrenChanged = true;
  }

  if (renderLayer.widthIsAuto || renderLayer.heightIsAuto) {
    FloatVec2 naturalSize = {0, 0};

    switch (builtin_) {
      case Builtin::LAYER:
      case Builtin::IMAGE_LAYER:
      case Builtin::PARTICLE_LAYER: {
        // Image auto-sizing
        if (renderLayer.contents) {
          naturalSize = imageSizeGetter(renderLayer.contents);
        }
        break;
      }

      case Builtin::VIDEO_LAYER:
      case Builtin::HLS_LAYER:
      case Builtin::LOTTIE_LAYER:
      case Builtin::KEYFRAMES1_LAYER: {
        // Video/Keyframes/Lottie auto-sizing
        if (renderLayer.video.has_value()) {
          naturalSize = renderLayer.video->naturalSize;
        }
        break;
      }

      default:
        // Nothing to do here.
        break;
    }

    // We need to pass in what we think the parent size will be so that we can
    // support cases where we have FlexGrow in one axis and Auto size in the
    // other, otherwise we will try to auto size to 0 width/height
    size = adjustLayerSize(
        _size,
        parentContext.parentEstimatedSize,
        naturalSize,
        renderLayer.contentMode,
        sizeIsLegacyType_);
  }

  // Set the size on the layer now as we may read it during a yoga layout
  // function
  renderLayer.size = size;
  // Also set the position on the renderLayer as we will use this for position.z
  // (not affected by Yoga)
  renderLayer.position = calculatedPosition;

  // For layers set to auto which can't contain children (e.g. Images) we can't
  // use Yoga's auto sizing as it has no idea of our content size.
  // Checking below if we can auto size.

  // Default configuration for all other layers, with auto-sizing.
  const bool layoutEnabled = configurationStateForChildren.layoutEnabled;
  Float width = yogaCanAutoSize(renderLayer.widthIsAuto, layoutEnabled)
      ? YGUndefined
      : fabs(size.x);
  Float height = yogaCanAutoSize(renderLayer.heightIsAuto, layoutEnabled)
      ? YGUndefined
      : fabs(size.y);

  // These props can apply to both layout containers and layers inside of layout
  // so create them here
  YGAlign alignSelf = YGAlignAuto;
  Float grow = 0.f;

  // Set min Width/Height to 'auto' by default
  YGNodeStyleSetMinWidth(yogaNode, YGUndefined);
  YGNodeStyleSetMinHeight(yogaNode, YGUndefined);

  // Set Width/Height to 'auto' by default
  YGNodeStyleSetWidth(yogaNode, YGUndefined);
  YGNodeStyleSetHeight(yogaNode, YGUndefined);

  // Configure style properties that only apply to layers inside of a layout
  // system
  if (parentContext.layoutEnabled) {
    // Set some default properties - these may be mutated by the logic below
    // before being applied
    const bool absolutePositioning = positionType_ == PositionType::ABSOLUTE
        // Process Fill type layers as if they had absolute positioning.
        || isKindOfFillType;
    // Apply layout
    if (absolutePositioning) {
      // Reset our positioning and flag that we should fill our parent if needed
      YGNodeStyleSetPositionType(yogaNode, YGPositionTypeAbsolute);
      renderLayer.isPartOfLayoutSystem = false;
      if (growX) {
        YGNodeStyleSetWidthPercent(yogaNode, 100);
      }
      if (growY) {
        YGNodeStyleSetWidthPercent(yogaNode, 100);
      }
      if (isKindOfFillType) {
        renderLayer.shouldSizeToParentWidth = true;
        renderLayer.shouldSizeToParentHeight = true;
      } else {
        renderLayer.shouldSizeToParentWidth = growX;
        renderLayer.shouldSizeToParentHeight = growY;
      }
      // Apply min width/height so this will render correctly if only 1 grow
      // axis is enabled
      YGNodeStyleSetMinWidth(yogaNode, width);
      YGNodeStyleSetMinHeight(yogaNode, height);

      // Clear margins on absolutely positioned layers.
      clearMargins(yogaNode);
    } else {
      YGNodeStyleSetPositionType(yogaNode, YGPositionTypeRelative);
      renderLayer.isPartOfLayoutSystem = parentContext.layoutEnabled;

      // If the spacing for the parent is negative, then we have to apply it to
      // the child margins, because gap set on the container can only be
      // positive. But the first child which visually will be the last, should
      // not have this margin added or it will add an extra amount of spacing
      // that adjusts the size of our container. Also, only apply this the
      // layout direction is not in the other direction (same and
      // FlexDirection::GRID should be allowed).
      // NOTE: Negative spacing on grids will not work correctly because we do
      // not know which children will be "last" in terms of being on the
      // right/bottom edge.
      const Float dx =
          isFirstChild || parentContext.flexDirection == FlexDirection::COLUMN
          ? 0.f
          : std::min(parentContext.flexSpacing.x, Float{0.});
      const Float dy =
          isFirstChild || parentContext.flexDirection == FlexDirection::ROW
          ? 0.f
          : std::min(parentContext.flexSpacing.y, Float{0.});

      // Apply margins
      YGNodeStyleSetMargin(yogaNode, YGEdgeTop, layoutMargin_.x);
      YGNodeStyleSetMargin(yogaNode, YGEdgeRight, layoutMargin_.y + dx);
      YGNodeStyleSetMargin(yogaNode, YGEdgeBottom, layoutMargin_.z + dy);
      YGNodeStyleSetMargin(yogaNode, YGEdgeLeft, layoutMargin_.w);
    }
  } else if (renderLayer.isPartOfLayoutSystem) {
    // Make sure to reset this flags in case a layer with layout stops being
    // part of a parent with layout.
    YGNodeStyleSetPositionType(yogaNode, YGPositionTypeAbsolute);
    renderLayer.isPartOfLayoutSystem = false;
    clearMargins(yogaNode);
  }

  // Size layers and set some other layout props that apply to both containers
  // and layers inside of layout
  if (configurationStateForChildren.layoutEnabled ||
      parentContext.layoutEnabled) {
    // If we are growing then set our align-self or grow
    if (growY) {
      if (flexDirectionIsHorizontal(parentContext.flexDirection)) {
        grow = 1.f;
        YGNodeStyleSetHeight(yogaNode, 0.f);
      } else {
        alignSelf = YGAlignStretch;
      }
    } else if (_size.y.type == DimensionType::PERCENTAGE) {
      YGNodeStyleSetHeightPercent(yogaNode, _size.y.asPercentageToOneHundred());
    } else if (!YGFloatIsUndefined(height)) {
      YGNodeStyleSetHeight(yogaNode, height);
    }

    // Do we have width specified?
    if (growX) {
      if (flexDirectionIsVertical(parentContext.flexDirection)) {
        grow = 1.f;
        YGNodeStyleSetWidth(yogaNode, 0.);
      } else {
        alignSelf = YGAlignStretch;
      }
    } else if (_size.x.type == DimensionType::PERCENTAGE) {
      YGNodeStyleSetWidthPercent(yogaNode, _size.x.asPercentageToOneHundred());
    } else if (!YGFloatIsUndefined(width)) {
      YGNodeStyleSetWidth(yogaNode, width);
    }

    // Apply our alignment and grow
    YGNodeStyleSetFlexGrow(yogaNode, grow);
    YGNodeStyleSetFlexShrink(yogaNode, grow);
    YGNodeStyleSetAlignSelf(yogaNode, alignSelf);
  } else {
    // If NOT in layout, then just set width/height
    if (_size.x.type == DimensionType::PERCENTAGE) {
      YGNodeStyleSetWidthPercent(yogaNode, _size.x.asPercentageToOneHundred());
    } else {
      YGNodeStyleSetWidth(yogaNode, width);
    }
    if (_size.y.type == DimensionType::PERCENTAGE) {
      YGNodeStyleSetHeightPercent(yogaNode, _size.y.asPercentageToOneHundred());
    } else {
      YGNodeStyleSetHeight(yogaNode, height);
    }

    YGNodeStyleSetPositionType(yogaNode, YGPositionTypeAbsolute);

    YGNodeStyleSetMinWidth(yogaNode, YGUndefined);
    YGNodeStyleSetMinHeight(yogaNode, YGUndefined);

    YGNodeStyleSetFlexGrow(yogaNode, YGUndefined);
    YGNodeStyleSetFlexShrink(yogaNode, YGUndefined);
    YGNodeStyleSetAlignSelf(yogaNode, YGAlignAuto);

    renderLayer.isPartOfLayoutSystem = false;
  }

  if (renderLayer.isPartOfLayoutSystem) {
    renderLayer.relativeTo = {0, 0};
  } else {
    renderLayer.relativeTo = relativeTo_;
  }

  if (!diamond::comparisons::isEqual(
          renderLayer.size,
          configurationStateForChildren.parentEstimatedSize)) {
    // Be careful when setting configurationStateForChildrenChanged in this
    // method. If we always raise the flag then we will run this for the
    // children, which will also raise the flag and so on.
    DSetConfigurationForChildrenAndMarkAsDirty(
        parentEstimatedSize, renderLayer.size);
  }

  layoutNeedsFinalization = false;
}

bool RenderLayerConfigurator::isValidForIntermediateLayer(
    const renderer::IntermediateLayer* const intermediateLayer) const {
  // If the associated IntermediateLayer has changed, then this is not valid.
  // This can happen if this layer was a previously directly looped component,
  // but is no longer looped directly, but it still looped by a parent layer, so
  // instead of a separate instance for each loop index, there is one instance
  // that is reused for each loop index.
  if (intermediateLayer->instance() != instance_) {
    return false;
  }

  // Components are represented by their first enabled sublayer, which uses the
  // layerPath of the component itself. If the enabled state of the sublayers
  // changes such that another sublayer is used, we want to use a new
  // configurator as the layer is completely different. The layerPath will be
  // the same, but the originalLayerPath will point to the specific sublayer, so
  // we can confirm that is also the same before reusing a configurator.
  if (originalLayerPath_.has_value() &&
      *originalLayerPath_ != intermediateLayer->originalLayerPath()) {
    return false;
  }

  return true;
}

bool RenderLayerConfigurator::yogaCanAutoSize(
    bool autoOnAxis,
    bool layoutEnabled) {
  return (hasCustomYogaMeasure_ || (layoutEnabled && autoOnAxis));
}
} // namespace diamond::engine
