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

#include "render_layer_configurator_helpers.h"

#include <diamond/foundation/layer_ports.h>
#include <diamond/foundation/unstructured_parser.h>
#include <diamond/unicode/text_segmentation.h>
#include "../builtins/text_layer_patches.h"

#define DSetLayerPropertyAndMarkAsDirty(propertyName, newValue, frameNumber) \
  renderLayer.propertyName = newValue;                                       \
  renderLayer.lastDirtiedEngineFrame = frameNumber;

namespace diamond::engine {
#pragma mark - Image
void ImageContentsConfiguratorHelper::updateValue(
    const PortTag tag,
    const TypeInfo& /* portType */,
    const Value& value,
    const Builtin /* builtin */,
    const bool /* portHasConnection */,
    const FrameNumber /* currentFrame */,
    bool& layoutNeedsFinalization) {
  switch (tag) {
    case LayerPorts::Image:
      imageID_ = value;
      needsFinalization_ = true;
      layoutNeedsFinalization = true;
      break;

    case LayerPorts::NetworkImage:
      networkImageID_ = value;
      needsFinalization_ = true;
      // TODO: If this were a Yoga measurement function we could just
      // mark the yoga node as dirty and delete this extra inout parameter
      layoutNeedsFinalization = true;
      break;
  }
}

void ImageContentsConfiguratorHelper::finalizeConfiguration(
    RenderLayer& renderLayer,
    FrameNumber currentFrame) {
  if (needsFinalization_) {
    // The imageID is used if the networkImageID is blank. This allows the
    // regular image to be used as a loading state / placeholder
    const auto finalContents = networkImageID_ ?: imageID_;
    DSetLayerPropertyAndMarkAsDirty(contents, finalContents, currentFrame)
        needsFinalization_ = false;
  }
}

#pragma mark - 3D Model

void Model3DContentsConfiguratorHelper::updateValue(
    const PortTag tag,
    const TypeInfo& /* portType */,
    const Value& value,
    const Builtin /* builtin */,
    const bool /* portHasConnection */,
    const FrameNumber /* currentFrame */,
    bool& /* layoutNeedsFinalization */) {
  switch (tag) {
    case LayerPorts::Model3D:
      modelId_ = value;
      needsFinalization_ = true;
      break;
    case LayerPorts::Model3DAnimation:
      playbackSettings_.animationIndex = value;
      needsFinalization_ = true;
      break;
    case LayerPorts::Play:
      playbackSettings_.playing = value;
      needsFinalization_ = true;
      break;
    case LayerPorts::Loop:
      playbackSettings_.loop = value;
      needsFinalization_ = true;
      break;
    case LayerPorts::Scrub:
      playbackSettings_.scrubbing = value;
      needsFinalization_ = true;
      break;
    case LayerPorts::ScrubTime:
      playbackSettings_.scrubTime = value;
      needsFinalization_ = true;
      break;
    case LayerPorts::Rate:
      playbackSettings_.rate = value;
      needsFinalization_ = true;
      break;
  }
}

void Model3DContentsConfiguratorHelper::finalizeConfiguration(
    RenderLayer& renderLayer,
    FrameNumber currentFrame) {
  if (needsFinalization_) {
    DSetLayerPropertyAndMarkAsDirty(contents, modelId_, currentFrame)
        DSetLayerPropertyAndMarkAsDirty(
            model3DPlayback, playbackSettings_, currentFrame)
            needsFinalization_ = false;
  }
}

#pragma mark - Map

void StaticMapConfiguratorHelper::updateValue(
    const PortTag tag,
    const TypeInfo& /* portType */,
    const Value& value,
    const Builtin /* builtin */,
    const bool /* portHasConnection */,
    const FrameNumber /* currentFrame */,
    bool& /* layoutNeedsFinalization */) {
  switch (tag) {
    case LayerPorts::MapCenter: {
      mapSettings_.center = value;
      needsFinalization_ = true;
      break;
    }
    case LayerPorts::MapSpan: {
      mapSettings_.span = value;
      needsFinalization_ = true;
      break;
    }
    case LayerPorts::MapPOI: {
      mapSettings_.showPointsOfInterest = value;
      needsFinalization_ = true;
      break;
    }
    case LayerPorts::MapAppearance: {
      mapSettings_.appearance = static_cast<AppearanceTheme>(Integer(value));
      needsFinalization_ = true;
      break;
    }
  }
}

void StaticMapConfiguratorHelper::finalizeConfiguration(
    RenderLayer& renderLayer,
    FrameNumber currentFrame) {
  if (needsFinalization_) {
    DSetLayerPropertyAndMarkAsDirty(mapSnapshot, mapSettings_, currentFrame)
        needsFinalization_ = false;
  }
}

#pragma mark - Map View

void MapViewConfiguratorHelper::updateValue(
    const PortTag tag,
    const TypeInfo& /* portType */,
    const Value& value,
    const Builtin /* builtin */,
    const bool /* portHasConnection */,
    const FrameNumber /* currentFrame */,
    bool& /* layoutNeedsFinalization */) {
  switch (tag) {
    case LayerPorts::MapCenter:
      mapViewSettings_.center = value;
      needsFinalization_ = true;
      break;
    case LayerPorts::MapSpan:
      mapViewSettings_.span = value;
      needsFinalization_ = true;
      break;
    case LayerPorts::MapAnnotations:
      mapViewSettings_.annotations =
          value.asUnstructuredRefOrCopy().unstructured;
      needsFinalization_ = true;
      break;
    case LayerPorts::MapConfiguration:
      mapViewSettings_.configuration =
          static_cast<MapViewConfiguration>(Integer(value));
      needsFinalization_ = true;
      break;
    case LayerPorts::MapPOI:
      mapViewSettings_.showPointsOfInterest = value;
      needsFinalization_ = true;
      break;
    case LayerPorts::MapShowScale:
      mapViewSettings_.showScale = value;
      needsFinalization_ = true;
      break;
    case LayerPorts::MapShowCompass:
      mapViewSettings_.showCompass = value;
      needsFinalization_ = true;
      break;
    case LayerPorts::MapUserLocationMode:
      mapViewSettings_.userLocationMode =
          static_cast<MapViewUserLocationMode>(Integer(value));
      needsFinalization_ = true;
      break;
    case LayerPorts::MapAppearance:
      mapViewSettings_.appearance =
          static_cast<AppearanceTheme>(Integer(value));
      needsFinalization_ = true;
      break;
  }
}

void MapViewConfiguratorHelper::finalizeConfiguration(
    RenderLayer& renderLayer,
    FrameNumber currentFrame) {
  if (needsFinalization_) {
    DSetLayerPropertyAndMarkAsDirty(mapView, mapViewSettings_, currentFrame)
        needsFinalization_ = false;
  }
}

#pragma mark - Shadow
void ShadowConfiguratorHelper::updateValue(
    const PortTag tag,
    const TypeInfo& /* portType */,
    const Value& value,
    const Builtin /* builtin */,
    const bool /* portHasConnection */,
    const FrameNumber /* currentFrame */,
    bool& /* layoutNeedsFinalization */) {
  switch (tag) {
    case LayerPorts::ShadowOpacity:
      shadowSettings_.opacity = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::ShadowRadius:
      shadowSettings_.radius = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::ShadowOffset:
      shadowSettings_.offset = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::ShadowColor:
      shadowSettings_.color = value;
      needsFinalization_ = true;
      break;
  }
}

void ShadowConfiguratorHelper::finalizeConfiguration(
    RenderLayer& renderLayer,
    FrameNumber currentFrame) {
  if (needsFinalization_) {
    if (ShadowSettingsIsVisible(shadowSettings_)) {
      DSetLayerPropertyAndMarkAsDirty(shadow, shadowSettings_, currentFrame)
    } else if (renderLayer.shadow != std::nullopt) {
      DSetLayerPropertyAndMarkAsDirty(shadow, std::nullopt, currentFrame)
    }

    needsFinalization_ = false;
  }
}

#pragma mark - Stroke

void StrokeConfiguratorHelper::updateValue(
    const PortTag tag,
    const TypeInfo& /* portType */,
    const Value& value,
    const Builtin /* builtin */,
    const bool /* portHasConnection */,
    const FrameNumber /* currentFrame */,
    bool& /* layoutNeedsFinalization */) {
  switch (tag) {
    case LayerPorts::StrokeColor:
      strokeSettings_.strokeColor = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::StrokeWidth:
      strokeSettings_.strokeWidth = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::StrokeStart:
      strokeSettings_.strokeStart = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::StrokeEnd:
      strokeSettings_.strokeEnd = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::LineCap:
      strokeSettings_.lineCap = LineCap(Integer(value));
      needsFinalization_ = true;
      break;

    case LayerPorts::LineJoin:
      strokeSettings_.lineJoin = LineJoin(Integer(value));
      needsFinalization_ = true;
      break;

    case LayerPorts::BorderPosition:
      strokeSettings_.borderPosition = BorderPosition(Integer(value));
      needsFinalization_ = true;
      break;
  }
}

void StrokeConfiguratorHelper::finalizeConfiguration(
    RenderLayer& renderLayer,
    FrameNumber currentFrame) {
  if (needsFinalization_) {
    if (StrokeSettingsIsVisible(strokeSettings_)) {
      DSetLayerPropertyAndMarkAsDirty(stroke, strokeSettings_, currentFrame)
    } else if (renderLayer.stroke != std::nullopt) {
      DSetLayerPropertyAndMarkAsDirty(stroke, std::nullopt, currentFrame)
    }

    needsFinalization_ = false;
  }
}

#pragma mark - Gradients

void GradientConfiguratorHelper::updateValue(
    const PortTag tag,
    const TypeInfo& /* portType */,
    const Value& value,
    const Builtin /* builtin */,
    const bool /* portHasConnection */,
    const FrameNumber /* currentFrame */,
    bool& /* layoutNeedsFinalization */) {
  switch (tag) {
    case LayerPorts::StartPosition:
      startPosition_ = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::EndPosition:
      endPosition_ = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::GradientType:
      gradientType_ = GradientType(Integer(value));
      needsFinalization_ = true;
      break;

    case LayerPorts::Color1:
      color1_ = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::Color2:
      color2_ = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::RenderLayerType:
      // Javascript patches can turn themselves into Gradient patches
      needsFinalization_ = true;
      break;
  }
}

void GradientConfiguratorHelper::finalizeConfiguration(
    RenderLayer& renderLayer,
    FrameNumber currentFrame) {
  if (needsFinalization_) {
    if (renderLayer.type ==
        RenderLayerType::GRADIENT) { // Javascript patches can change this and
                                     // we only apply gradient if it is the
                                     // right type
      GradientColor gradientColor;
      gradientColor.type = gradientType_ == GradientType::RADIAL
          ? GradientColorType::RADIAL
          : GradientColorType::LINEAR;

      // merge the two colors into a single gradient
      // location for color1 is 0.0 and for color2 is 1.0
      gradientColor.gradientStops.push_back({0.0, color1_.getFirstColor()});
      gradientColor.gradientStops.push_back({1.0, color2_.getFirstColor()});

      // set start and end positions
      gradientColor.startPosition = startPosition_;
      gradientColor.endPosition = endPosition_;

      const GradientSettings gradient = {
          .gradient = gradientColor,
      };
      DSetLayerPropertyAndMarkAsDirty(gradient, gradient, currentFrame)
    } else {
      DSetLayerPropertyAndMarkAsDirty(stroke, std::nullopt, currentFrame)
    }
    needsFinalization_ = false;
  }
}

#pragma mark - Blurs

void BlurConfiguratorHelper::updateValue(
    const PortTag tag,
    const TypeInfo& /* portType */,
    const Value& value,
    const Builtin /* builtin */,
    const bool /* portHasConnection */,
    const FrameNumber /* currentFrame */,
    bool& /* layoutNeedsFinalization */) {
  switch (tag) {
    case LayerPorts::BlurRadius:
      blurSettings_.radius = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::BlurSaturation:
      blurSettings_.saturation = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::BlurScale:
      blurSettings_.scale = value;
      needsFinalization_ = true;
      break;
  }
}

void BlurConfiguratorHelper::finalizeConfiguration(
    RenderLayer& renderLayer,
    FrameNumber currentFrame) {
  if (needsFinalization_) {
    DSetLayerPropertyAndMarkAsDirty(blur, blurSettings_, currentFrame)
        needsFinalization_ = false;
  }
}

#pragma mark - Reflective Layer

void ReflectiveConfiguratorHelper::updateValue(
    const PortTag tag,
    const TypeInfo& /* portType */,
    const Value& value,
    const Builtin /* builtin */,
    const bool /* portHasConnection */,
    const FrameNumber /* currentFrame */,
    bool& /* layoutNeedsFinalization */) {
  switch (tag) {
    case LayerPorts::ReflectiveProps:
      reflectiveProps_ = value.asUnstructuredRefOrCopy().unstructured.asMap();
      needsFinalization_ = true;
      break;
  }
}

void ReflectiveConfiguratorHelper::finalizeConfiguration(
    RenderLayer& renderLayer,
    FrameNumber currentFrame) {
  if (needsFinalization_) {
    DSetLayerPropertyAndMarkAsDirty(
        reflectiveProps, reflectiveProps_, currentFrame) needsFinalization_ =
        false;
  }
}

#pragma mark - Reflective Container Layer

void ReflectiveContainerConfiguratorHelper::updateValue(
    const PortTag tag,
    const TypeInfo& /* portType */,
    const Value& value,
    const Builtin /* builtin */,
    const bool /* portHasConnection */,
    const FrameNumber /* currentFrame */,
    bool& /* layoutNeedsFinalization */) {
  switch (tag) {
    case LayerPorts::ReflectiveContainerSmoothness:
      smoothness_ = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::ReflectiveContainerGaussianRadius:
      gaussianRadius_ = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::ReflectiveContainerProps:
      props_ = value.asUnstructuredRefOrCopy().unstructured.asMap();
      needsFinalization_ = true;
      break;
  }
}

void ReflectiveContainerConfiguratorHelper::finalizeConfiguration(
    RenderLayer& renderLayer,
    FrameNumber currentFrame) {
  if (needsFinalization_) {
    DSetLayerPropertyAndMarkAsDirty(
        reflectiveContainerSmoothness, smoothness_, currentFrame)
        DSetLayerPropertyAndMarkAsDirty(
            reflectiveContainerGaussianRadius, gaussianRadius_, currentFrame)
            DSetLayerPropertyAndMarkAsDirty(
                reflectiveContainerProps, props_, currentFrame)
                needsFinalization_ = false;
  }
}

#pragma mark - Clone Layer

void CloneConfiguratorHelper::updateValue(
    const PortTag tag,
    const TypeInfo& /* portType */,
    const Value& value,
    const Builtin /* builtin */,
    const bool /* portHasConnection */,
    const FrameNumber /* currentFrame */,
    bool& /* layoutNeedsFinalization */) {
  switch (tag) {
    case LayerPorts::CloneSourceLayer:
      if (value.type() == Type::PATCH_INDEX_PATH) {
        cloneSourceLayerPath_ = value;
      } else {
        cloneSourceLayerPath_ = {};
      }
      needsFinalization_ = true;
      break;
  }
}

void CloneConfiguratorHelper::finalizeConfiguration(
    RenderLayer& renderLayer,
    FrameNumber currentFrame) {
  if (needsFinalization_) {
    DSetLayerPropertyAndMarkAsDirty(
        cloneSourceLayerPath, cloneSourceLayerPath_, currentFrame)
        needsFinalization_ = false;
  }
}

#pragma mark - Shader

void ShaderConfiguratorHelper::updateValue(
    const PortTag tag,
    const TypeInfo& portType,
    const Value& value,
    const Builtin /* builtin */,
    const bool /* portHasConnection */,
    const FrameNumber /* currentFrame */,
    bool& /* layoutNeedsFinalization */) {
  switch (tag) {
    case LayerPorts::SHADER_SKSL_SOURCE: {
      const auto uu = value.asUnstructuredRefOrCopy();
      shaderSettings_.skslSource = uu.unstructured.asString();
      needsFinalization_ = true;
      break;
    }

    case LayerPorts::SHADER_METAL_SOURCE: {
      const auto uu = value.asUnstructuredRefOrCopy();
      shaderSettings_.metalSource = uu.unstructured.asString();
      needsFinalization_ = true;
      break;
    }

    case LayerPorts::SHADER_UNIFORMS: {
      const auto uu = value.asUnstructuredRefOrCopy();
      // The uniforms port contains a JSON string that needs to be parsed.
      // The JSON is an array like: [{"name": "foo", "type": "float"}, ...]
      // Parse the JSON string into an Unstructured array for name lookups.
      std::string jsonStr = uu.unstructured.asString();
      if (!jsonStr.empty()) {
        auto parsed = parseJSONToUnstructured(jsonStr);
        if (parsed.has_value()) {
          // Only clear dynamicUniforms_ if the number of uniforms changed
          // This prevents clearing values that were set before we received the
          // JSON
          if (uniformsJSON_.type() == UnstructuredType::ARRAY) {
            size_t oldCount = uniformsJSON_.asArray().size();
            size_t newCount = parsed->asArray().size();
            if (oldCount != newCount) {
              dynamicUniforms_.clear();
            }
          }
          uniformsJSON_ = *parsed;
          needsDynamicUniformRehydration_ = true;
        }
      } else {
        // Empty JSON string means no uniforms
        uniformsJSON_ = Unstructured::empty();
        dynamicUniforms_.clear();
        needsDynamicUniformRehydration_ = false;
      }
      needsFinalization_ = true;
      break;
    }

    default: {
      // Check if this is a dynamic shader uniform port (tag in range
      // 14100-14199)
      if (tag >= LayerPorts::SHADER_UNIFORM_BASE &&
          tag <= LayerPorts::SHADER_UNIFORM_MAX) {
        // Calculate the uniform index from the tag
        const size_t uniformIndex = tag - LayerPorts::SHADER_UNIFORM_BASE;

        // Convert Value to Unstructured based on port type
        Unstructured uniformValue;
        switch (portType.type) {
          case Type::FLOAT:
            uniformValue = Unstructured(static_cast<double>(Float(value)));
            break;
          case Type::INTEGER:
            uniformValue = Unstructured(static_cast<int64_t>(Integer(value)));
            break;
          case Type::VEC2: {
            FloatVec2 vec = value;
            std::vector<Unstructured> arr;
            arr.emplace_back(static_cast<double>(vec.x));
            arr.emplace_back(static_cast<double>(vec.y));
            uniformValue = Unstructured(std::move(arr));
            break;
          }
          case Type::VEC3: {
            FloatVec3 vec = value;
            std::vector<Unstructured> arr;
            arr.emplace_back(static_cast<double>(vec.x));
            arr.emplace_back(static_cast<double>(vec.y));
            arr.emplace_back(static_cast<double>(vec.z));
            uniformValue = Unstructured(std::move(arr));
            break;
          }
          case Type::VEC4: {
            FloatVec4 vec = value;
            std::vector<Unstructured> arr;
            arr.emplace_back(static_cast<double>(vec.x));
            arr.emplace_back(static_cast<double>(vec.y));
            arr.emplace_back(static_cast<double>(vec.z));
            arr.emplace_back(static_cast<double>(vec.w));
            uniformValue = Unstructured(std::move(arr));
            break;
          }
          case Type::COLOR: {
            const GradientColor color = value;
            const Color firstColor = color.getFirstColor();
            std::vector<Unstructured> arr;
            arr.emplace_back(static_cast<double>(firstColor.x));
            arr.emplace_back(static_cast<double>(firstColor.y));
            arr.emplace_back(static_cast<double>(firstColor.z));
            arr.emplace_back(static_cast<double>(firstColor.w));
            uniformValue = Unstructured(std::move(arr));
            break;
          }
          default:
            // Unsupported type - try to convert as unstructured
            uniformValue = value.asUnstructuredRefOrCopy().unstructured;
            break;
        }
        // Store by index - we'll look up the name from uniformsJSON_ in
        // finalize
        dynamicUniforms_[uniformIndex] = uniformValue;
        needsFinalization_ = true;
      }
      break;
    }
  }
}

void ShaderConfiguratorHelper::finalizeConfiguration(
    RenderLayer& renderLayer,
    FrameNumber currentFrame) {
  if (needsFinalization_) {
    // Build the uniforms as an ARRAY in declaration order.
    // This is critical because Metal uniform buffers must be packed in the
    // same order as the struct declaration, and JSON maps iterate
    // alphabetically which doesn't match declaration order.
    if (uniformsJSON_.type() == UnstructuredType::ARRAY) {
      const auto& uniformsArray = uniformsJSON_.asArray();

      // Build array of {name, value} pairs in declaration order
      std::vector<Unstructured> uniformsList;
      for (size_t i = 0; i < uniformsArray.size(); ++i) {
        const auto& uniformInfo = uniformsArray[i];
        if (uniformInfo.type() == UnstructuredType::MAP) {
          const auto& infoMap = uniformInfo.asMap();
          auto nameIt = infoMap.find("name");
          if (nameIt != infoMap.end()) {
            const std::string name = nameIt->second.asString();

            // Look up the value for this uniform by index
            auto valueIt = dynamicUniforms_.find(i);
            if (valueIt != dynamicUniforms_.end()) {
              // Create {name, value} pair
              Unstructured::Map uniformEntry;
              uniformEntry["name"] = Unstructured(name);
              uniformEntry["value"] = valueIt->second;
              uniformsList.emplace_back(std::move(uniformEntry));
            }
          }
        }
      }
      shaderSettings_.uniforms = Unstructured(std::move(uniformsList));
    } else {
      // No uniform metadata - clear any stale uniforms
      shaderSettings_.uniforms = Unstructured::empty();
    }

    DSetLayerPropertyAndMarkAsDirty(shader, shaderSettings_, currentFrame)
        needsDynamicUniformRehydration_ = false;
    needsFinalization_ = false;
  }
}

bool ShaderConfiguratorHelper::needsDynamicUniformRehydration(void) const {
  return needsDynamicUniformRehydration_;
}

bool ShaderConfiguratorHelper::shouldForceUpdatePort(const PortTag tag) const {
  return needsDynamicUniformRehydration_ &&
      tag >= LayerPorts::SHADER_UNIFORM_BASE &&
      tag <= LayerPorts::SHADER_UNIFORM_MAX;
}

#pragma mark - View 3D

void View3DConfiguratorHelper::updateValue(
    const PortTag tag,
    const TypeInfo& /* portType */,
    const Value& value,
    const Builtin /* builtin */,
    const bool /* portHasConnection */,
    const FrameNumber /* currentFrame */,
    bool& /* layoutNeedsFinalization */) {
  switch (tag) {
    case LayerPorts::View3DImageBasedLightingEnabled:
      view3DSettings_.imageBasedLightingEnabled = value;
      needsFinalization_ = true;
      break;
    case LayerPorts::View3DImageBasedLightingImage:
      view3DSettings_.imageBasedLightingId = value;
      needsFinalization_ = true;
      break;
    case LayerPorts::View3DImageBasedLightingIntensity:
      view3DSettings_.imageBasedLightingIntensity = value;
      needsFinalization_ = true;
      break;
    case LayerPorts::View3DImageBasedLightingShowBackground:
      view3DSettings_.showImageBasedLightingBackground = value;
      needsFinalization_ = true;
      break;
    case LayerPorts::View3DFieldOfView:
      view3DSettings_.fieldOfView = value;
      needsFinalization_ = true;
      break;
    case LayerPorts::View3DCameraNear:
      view3DSettings_.cameraNear = value;
      needsFinalization_ = true;
      break;
    case LayerPorts::View3DCameraFar:
      view3DSettings_.cameraFar = value;
      needsFinalization_ = true;
      break;
    case LayerPorts::View3DCameraProjectionType:
      view3DSettings_.cameraProjectionType = value;
      needsFinalization_ = true;
      break;
    case LayerPorts::View3DCameraPosition:
      view3DSettings_.cameraPosition = value;
      needsFinalization_ = true;
      break;
    case LayerPorts::View3DCameraRotation:
      view3DSettings_.cameraRotation = value;
      needsFinalization_ = true;
      break;
  }
}

void View3DConfiguratorHelper::finalizeConfiguration(
    RenderLayer& renderLayer,
    FrameNumber currentFrame) {
  if (needsFinalization_) {
    DSetLayerPropertyAndMarkAsDirty(view3D, view3DSettings_, currentFrame)
        needsFinalization_ = false;
  }
}

#pragma mark - Particles

void ParticleConfiguratorHelper::updateValue(
    const PortTag tag,
    const TypeInfo& /* portType */,
    const Value& value,
    const Builtin /* builtin */,
    const bool /* portHasConnection */,
    const FrameNumber /* currentFrame */,
    bool& /* layoutNeedsFinalization */) {
  switch (tag) {
    case LayerPorts::Lifetime:
      particleSettings_.lifetime = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::BirthRate:
      particleSettings_.birthrate = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::Velocity:
      particleSettings_.velocity = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::VelocityVariance:
      particleSettings_.velocityRange = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::Angle:
      particleSettings_.angle = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::AngleVariance:
      particleSettings_.angleRange = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::Acceleration:
      particleSettings_.acceleration = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::ColorChange:
      particleSettings_.colorChange = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::SizeDelta:
      particleSettings_.scaleChange = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::RandomSeed:
      particleSettings_.randomSeed = (unsigned int)(Integer)value;
      needsFinalization_ = true;
      break;
  }
}

void ParticleConfiguratorHelper::finalizeConfiguration(
    RenderLayer& renderLayer,
    FrameNumber currentFrame) {
  if (needsFinalization_) {
    DSetLayerPropertyAndMarkAsDirty(particles, particleSettings_, currentFrame)
        needsFinalization_ = false;
  }
}

#pragma mark - Videos

VideoConfiguratorHelper::VideoConfiguratorHelper() {
  // This struct isn't declared with default values, so we initialize it with
  // them here. The real default values should come from ports themselves, but
  // there is a chance this layer doesn't have all the ports.
  videoSettings_ = {
      .currentTime = 0.0,
      .duration = 0.0,
      .naturalSize = {0, 0},
      .playing = false,
      .scrubbing = false,
      .rate = 1.0,
      .volume = 1.0,
      .loop = false,
      .playbackType = VideoPlaybackType::ASYNCHRONOUS,
      .HLSURL = "",
      .vectorData = {},
      .scrubTime = 0.0,
  };
}

void VideoConfiguratorHelper::updateValue(
    const PortTag tag,
    const TypeInfo& /* portType */,
    const Value& value,
    const Builtin /* builtin */,
    const bool /* portHasConnection */,
    const FrameNumber /* currentFrame */,
    bool& layoutNeedsFinalization) {
  switch (tag) {
    case LayerPorts::URL:
      videoSettings_.HLSURL = (std::string)value;
      needsFinalization_ = true;
      break;

    case LayerPorts::VectorData:
      videoSettings_.vectorData = (Unstructured)value;
      needsFinalization_ = true;
      break;

    case LayerPorts::CurrentTime: // This is an output port
      videoSettings_.currentTime = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::Duration: // This is an output port
      videoSettings_.duration = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::NaturalSize: // This is an output port
      videoSettings_.naturalSize = value;
      layoutNeedsFinalization = true;
      needsFinalization_ = true;
      break;

    case LayerPorts::Play:
      videoSettings_.playing = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::Scrub:
      videoSettings_.scrubbing = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::Rate:
      videoSettings_.rate = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::Volume:
      videoSettings_.volume = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::Loop:
      videoSettings_.loop = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::PlaybackType:
      videoSettings_.playbackType = VideoPlaybackType(Integer(value));
      needsFinalization_ = true;
      break;

    case LayerPorts::ScrubTime:
      videoSettings_.scrubTime = value;
      needsFinalization_ = true;
      break;
  }
}

void VideoConfiguratorHelper::finalizeConfiguration(
    RenderLayer& renderLayer,
    FrameNumber currentFrame) {
  if (needsFinalization_) {
    DSetLayerPropertyAndMarkAsDirty(video, videoSettings_, currentFrame)
        needsFinalization_ = false;
  }
}

#pragma mark - Text

void TextConfiguratorHelper::updateValue(
    const PortTag tag,
    const TypeInfo& /* portType */,
    const Value& value,
    const Builtin builtin,
    const bool portHasConnection,
    const FrameNumber /* currentFrame */,
    bool& /* layoutNeedsFinalization */) {
  switch (tag) {
    case LayerPorts::Text:
      // Ignore if TEXT_INPUT_LAYER as that gets text from an output.
      if (builtin != Builtin::TEXT_INPUT_LAYER) {
        textSettings_.text = static_cast<String>(value);
        needsFinalization_ = true;
      }
      break;

    case TextInputLayerPatch::Ports::TextOutput:
      // Special case for TEXT_INPUT_LAYER to get text from an output.
      if (builtin == Builtin::TEXT_INPUT_LAYER) {
        textSettings_.text = static_cast<String>(value);
        needsFinalization_ = true;
      }
      break;

    case LayerPorts::FontName:
      // The font value may be a bare string or a {"name": …, <axis>: …} Map;
      // keep the base name and (for a variable font) the descriptor, which the
      // renderer applies as OpenType variation axes.
      textSettings_.fontName = fontNameFromValue(value);
      textSettings_.fontDescriptor = fontDescriptorFromValue(value);
      attributesWithConnection_.fontName =
          portHasConnection ? textSettings_.fontName : "";
      attributesWithConnection_.fontDescriptor =
          portHasConnection ? textSettings_.fontDescriptor : Unstructured();
      needsFinalization_ = true;
      break;

    case LayerPorts::FontSize:
      textSettings_.fontSize = value;
      attributesWithConnection_.fontSize =
          portHasConnection ? std::optional<Float>(value) : std::nullopt;
      needsFinalization_ = true;
      break;

    case LayerPorts::CharacterSpacing:
      textSettings_.characterSpacing = value;
      attributesWithConnection_.characterSpacing =
          portHasConnection ? std::optional<Float>(value) : std::nullopt;
      needsFinalization_ = true;
      break;

    case LayerPorts::LineHeight:
      textSettings_.lineHeight = value;
      attributesWithConnection_.lineHeight =
          portHasConnection ? std::optional<Float>(value) : std::nullopt;
      needsFinalization_ = true;
      break;

    case LayerPorts::ParagraphSpacing:
      textSettings_.paragraphSpacing = value;
      attributesWithConnection_.paragraphSpacing =
          portHasConnection ? std::optional<Float>(value) : std::nullopt;
      needsFinalization_ = true;
      break;

    case LayerPorts::TextAlignment:
      textSettings_.alignment = TextAlignment(Integer(value));
      needsFinalization_ = true;
      break;

    case LayerPorts::VerticalAlignment:
      textSettings_.verticalAlignment = VerticalAlignment(Integer(value));
      needsFinalization_ = true;
      break;

    case LayerPorts::TextDecorator:
      textSettings_.decoratorStyle = TextDecoratorStyle(Integer(value));
      attributesWithConnection_.decoratorStyle = portHasConnection
          ? std::optional<TextDecoratorStyle>(textSettings_.decoratorStyle)
          : std::nullopt;
      needsFinalization_ = true;
      break;

    case LayerPorts::TextTransform:
      textSettings_.textTransform = TextTransformType(Integer(value));
      attributesWithConnection_.textTransform = portHasConnection
          ? std::optional<TextTransformType>(textSettings_.textTransform)
          : std::nullopt;
      needsFinalization_ = true;
      break;

    case LayerPorts::TextAttributes:
      textAttributes_ = value;
      needsFinalization_ = true;
      break;

    case LayerPorts::TextTruncation:
      textSettings_.truncation = TextTruncation(Integer(value));
      needsFinalization_ = true;
      break;

#pragma mark Connected override only values
    case LayerPorts::ForegroundColor:
      // This is set on the renderLayer already, but we need to know if it was
      // connected or not
      attributesWithConnection_.foregroundColor = portHasConnection
          ? std::optional<GradientColor>(value)
          : std::nullopt;
      needsFinalization_ = true;
      break;

    case LayerPorts::BackgroundColor:
      // This is set on the renderLayer already, but we need to know if it was
      // connected or not.
      attributesWithConnection_.backgroundColor = portHasConnection
          ? std::optional<GradientColor>(value)
          : std::nullopt;
      needsFinalization_ = true;
      break;

    case LayerPorts::StrokeColor:
      // This is set on the stroke already, but we need to know if it was
      // connected or not
      attributesWithConnection_.strokeColor = portHasConnection
          ? std::optional<GradientColor>(value)
          : std::nullopt;
      needsFinalization_ = true;
      break;

    case LayerPorts::StrokeWidth:
      // This is set on the stroke already, but we need to know if it was
      // connected or not
      attributesWithConnection_.strokeWidth =
          portHasConnection ? std::optional<Float>(value) : std::nullopt;
      needsFinalization_ = true;
      break;

    case LayerPorts::AttributesOverride:
      if (portHasConnection) {
        attributesOverride_ = value;
      } else {
        attributesOverride_ = {};
      }
      needsFinalization_ = true;
      break;
  }
}

void TextConfiguratorHelper::finalizeConfiguration(
    RenderLayer& renderLayer,
    FrameNumber currentFrame) {
  if (needsFinalization_) {
    DSetLayerPropertyAndMarkAsDirty(text, textSettings_, currentFrame)

        auto textAttributesCopy = textAttributes_;

    // Force to the actual length of the string, as computed in the engine.
    const auto textLength =
        diamond::unicode::segmentation::count(textSettings_.text);
    textAttributesCopy.forceNewLength(textLength);

    if (attributesWithConnection_.hasAttributesSet()) {
      // overrideAttributes_ contains the values where the port has a
      // connection. It is used to give a precedence of those connected ports to
      // be even stronger than the textAttributes port.
      attributesWithConnection_.range = Range(0, textAttributesCopy.length);

      textAttributesCopy.pushAttribute(attributesWithConnection_);
    }

    if (!attributesOverride_.isEmpty()) {
      textAttributesCopy.mergeAttributes(attributesOverride_);
    }

    renderLayer.text->attributes = std::move(textAttributesCopy);

    // Need to re-measure
    YGNodeMarkDirty(renderLayer.yogaNode);

    needsFinalization_ = false;
  }
}
} // namespace diamond::engine
