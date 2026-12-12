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

#include <map>

#include <diamond/foundation/render_layer.h>
#include <diamond/foundation/render_layer_settings_generated.h>
#include <diamond/foundation/type_info.h>
#include <diamond/foundation/types.h>

namespace diamond::engine {
struct PortValuesReader;
struct ExecPatch;

/**
 Some RenderLayers have more state than others. These "helpers" can manage that
 extra state that is only needed for certain patches.
 */
struct RenderLayerConfiguratorHelper {
 public:
  virtual ~RenderLayerConfiguratorHelper() {}

  virtual void updateValue(
      const PortTag tag,
      const TypeInfo& portType,
      const Value& value,
      const Builtin builtin,
      const bool portHasConnection,
      const FrameNumber currentFrame,
      bool& layoutNeedsFinalization) = 0;
  virtual void finalizeConfiguration(
      RenderLayer& renderLayer,
      FrameNumber currentFrame) = 0;
};

struct ImageContentsConfiguratorHelper final
    : public RenderLayerConfiguratorHelper {
 public:
  void updateValue(
      const PortTag tag,
      const TypeInfo& portType,
      const Value& value,
      const Builtin builtin,
      const bool portHasConnection,
      const FrameNumber currentFrame,
      bool& layoutNeedsFinalization) override;
  void finalizeConfiguration(RenderLayer& renderLayer, FrameNumber currentFrame)
      override;

 private:
  ID imageID_ = 0;
  ID networkImageID_ = 0;
  bool needsFinalization_ = true;
};

struct Model3DContentsConfiguratorHelper final
    : public RenderLayerConfiguratorHelper {
 public:
  void updateValue(
      const PortTag tag,
      const TypeInfo& portType,
      const Value& value,
      const Builtin builtin,
      const bool portHasConnection,
      const FrameNumber currentFrame,
      bool& layoutNeedsFinalization) override;
  void finalizeConfiguration(RenderLayer& renderLayer, FrameNumber currentFrame)
      override;

 private:
  ID modelId_ = IDInvalid;
  Model3DPlaybackSettings playbackSettings_ = {
      .playing = true,
      .rate = 1.0,
      .loop = true,
      .scrubbing = false,
      .scrubTime = 0.0,
      .animationIndex = 0,
  };
  bool needsFinalization_ = true;
};

struct ShadowConfiguratorHelper final : public RenderLayerConfiguratorHelper {
 public:
  void updateValue(
      const PortTag tag,
      const TypeInfo& portType,
      const Value& value,
      const Builtin builtin,
      const bool portHasConnection,
      const FrameNumber currentFrame,
      bool& layoutNeedsFinalization) override;
  void finalizeConfiguration(RenderLayer& renderLayer, FrameNumber currentFrame)
      override;

 private:
  ShadowSettings shadowSettings_ = {};
  bool needsFinalization_ = true;
};

struct StaticMapConfiguratorHelper final
    : public RenderLayerConfiguratorHelper {
 public:
  void updateValue(
      const PortTag tag,
      const TypeInfo& portType,
      const Value& value,
      const Builtin builtin,
      const bool portHasConnection,
      const FrameNumber currentFrame,
      bool& layoutNeedsFinalization) override;
  void finalizeConfiguration(RenderLayer& renderLayer, FrameNumber currentFrame)
      override;

 private:
  MapSnapshotSettings mapSettings_ = {};
  bool needsFinalization_ = true;
};

struct MapViewConfiguratorHelper final : public RenderLayerConfiguratorHelper {
 public:
  void updateValue(
      const PortTag tag,
      const TypeInfo& portType,
      const Value& value,
      const Builtin builtin,
      const bool portHasConnection,
      const FrameNumber currentFrame,
      bool& layoutNeedsFinalization) override;
  void finalizeConfiguration(RenderLayer& renderLayer, FrameNumber currentFrame)
      override;

 private:
  MapViewSettings mapViewSettings_ = {};
  bool needsFinalization_ = true;
};

struct StrokeConfiguratorHelper final : public RenderLayerConfiguratorHelper {
 public:
  void updateValue(
      const PortTag tag,
      const TypeInfo& portType,
      const Value& value,
      const Builtin builtin,
      const bool portHasConnection,
      const FrameNumber currentFrame,
      bool& layoutNeedsFinalization) override;
  void finalizeConfiguration(RenderLayer& renderLayer, FrameNumber currentFrame)
      override;

 private:
  StrokeSettings strokeSettings_ = {};
  bool needsFinalization_ = true;
};

struct GradientConfiguratorHelper final : public RenderLayerConfiguratorHelper {
 public:
  void updateValue(
      const PortTag tag,
      const TypeInfo& portType,
      const Value& value,
      const Builtin builtin,
      const bool portHasConnection,
      const FrameNumber currentFrame,
      bool& layoutNeedsFinalization) override;
  void finalizeConfiguration(RenderLayer& renderLayer, FrameNumber currentFrame)
      override;

 private:
  GradientSettings gradientSettings_ = {};
  GradientColor color1_ = {};
  GradientColor color2_ = {};
  FloatVec2 startPosition_ = {};
  FloatVec2 endPosition_ = {};
  GradientType gradientType_ = GradientType::LINEAR;
  bool needsFinalization_ = true;
};

struct BlurConfiguratorHelper final : public RenderLayerConfiguratorHelper {
 public:
  void updateValue(
      const PortTag tag,
      const TypeInfo& portType,
      const Value& value,
      const Builtin builtin,
      const bool portHasConnection,
      const FrameNumber currentFrame,
      bool& layoutNeedsFinalization) override;
  void finalizeConfiguration(RenderLayer& renderLayer, FrameNumber currentFrame)
      override;

 private:
  BlurSettings blurSettings_ = {};
  bool needsFinalization_ = true;
};

struct ReflectiveConfiguratorHelper final
    : public RenderLayerConfiguratorHelper {
 public:
  void updateValue(
      const PortTag tag,
      const TypeInfo& portType,
      const Value& value,
      const Builtin builtin,
      const bool portHasConnection,
      const FrameNumber currentFrame,
      bool& layoutNeedsFinalization) override;
  void finalizeConfiguration(RenderLayer& renderLayer, FrameNumber currentFrame)
      override;

 private:
  Unstructured::Map reflectiveProps_ = Unstructured::emptyMap();
  bool needsFinalization_ = true;
};

struct ReflectiveContainerConfiguratorHelper final
    : public RenderLayerConfiguratorHelper {
 public:
  void updateValue(
      const PortTag tag,
      const TypeInfo& portType,
      const Value& value,
      const Builtin builtin,
      const bool portHasConnection,
      const FrameNumber currentFrame,
      bool& layoutNeedsFinalization) override;
  void finalizeConfiguration(RenderLayer& renderLayer, FrameNumber currentFrame)
      override;

 private:
  Float smoothness_ = 40.0;
  Float gaussianRadius_ = 0.0;
  Unstructured::Map props_ = Unstructured::emptyMap();
  bool needsFinalization_ = true;
};

struct CloneConfiguratorHelper final : public RenderLayerConfiguratorHelper {
 public:
  void updateValue(
      const PortTag tag,
      const TypeInfo& portType,
      const Value& value,
      const Builtin builtin,
      const bool portHasConnection,
      const FrameNumber currentFrame,
      bool& layoutNeedsFinalization) override;
  void finalizeConfiguration(RenderLayer& renderLayer, FrameNumber currentFrame)
      override;

 private:
  PatchIndexPath cloneSourceLayerPath_ = {};
  bool needsFinalization_ = true;
};

struct ShaderConfiguratorHelper final : public RenderLayerConfiguratorHelper {
 public:
  void updateValue(
      const PortTag tag,
      const TypeInfo& portType,
      const Value& value,
      const Builtin builtin,
      const bool portHasConnection,
      const FrameNumber currentFrame,
      bool& layoutNeedsFinalization) override;
  void finalizeConfiguration(RenderLayer& renderLayer, FrameNumber currentFrame)
      override;
  [[nodiscard]] bool needsDynamicUniformRehydration(void) const;
  [[nodiscard]] bool shouldForceUpdatePort(const PortTag tag) const;

 private:
  ShaderSettings shaderSettings_ = {};
  Unstructured uniformsJSON_ = {};
  std::map<size_t, Unstructured> dynamicUniforms_ = {};
  bool needsDynamicUniformRehydration_ = false;
  bool needsFinalization_ = true;
};

struct View3DConfiguratorHelper final : public RenderLayerConfiguratorHelper {
 public:
  void updateValue(
      const PortTag tag,
      const TypeInfo& portType,
      const Value& value,
      const Builtin builtin,
      const bool portHasConnection,
      const FrameNumber currentFrame,
      bool& layoutNeedsFinalization) override;
  void finalizeConfiguration(RenderLayer& renderLayer, FrameNumber currentFrame)
      override;

 private:
  View3DSettings view3DSettings_ = {
      .imageBasedLightingId = IDInvalid,
      .showImageBasedLightingBackground = false,
      .cameraProjectionType = 0,
      .fieldOfView = 60.0,
      .cameraNear = 0.0,
      .cameraFar = 0.0,
      .cameraPosition = {0.0, 0.0, 100.0},
      .cameraRotation = {0.0, 0.0, 0.0},
      .imageBasedLightingEnabled = true,
  };
  bool needsFinalization_ = true;
};

struct ParticleConfiguratorHelper final : public RenderLayerConfiguratorHelper {
 public:
  void updateValue(
      const PortTag tag,
      const TypeInfo& portType,
      const Value& value,
      const Builtin builtin,
      const bool portHasConnection,
      const FrameNumber currentFrame,
      bool& layoutNeedsFinalization) override;
  void finalizeConfiguration(RenderLayer& renderLayer, FrameNumber currentFrame)
      override;

 private:
  ParticleLayer particleSettings_ = {};
  bool needsFinalization_ = true;
};

struct VideoConfiguratorHelper final : public RenderLayerConfiguratorHelper {
 public:
  VideoConfiguratorHelper();

  void updateValue(
      const PortTag tag,
      const TypeInfo& portType,
      const Value& value,
      const Builtin builtin,
      const bool portHasConnection,
      const FrameNumber currentFrame,
      bool& layoutNeedsFinalization) override;
  void finalizeConfiguration(RenderLayer& renderLayer, FrameNumber currentFrame)
      override;

 private:
  VideoSettings videoSettings_;
  bool needsFinalization_ = true;
};

struct TextConfiguratorHelper final : public RenderLayerConfiguratorHelper {
 public:
  void updateValue(
      const PortTag tag,
      const TypeInfo& portType,
      const Value& value,
      const Builtin builtin,
      const bool portHasConnection,
      const FrameNumber currentFrame,
      bool& layoutNeedsFinalization) override;
  void finalizeConfiguration(RenderLayer& renderLayer, FrameNumber currentFrame)
      override;

 private:
  TextSettings textSettings_ = {};
  TextAttributes textAttributes_ = {};

  TextAttribute attributesWithConnection_ = {};
  TextAttributes attributesOverride_ = {};
  bool needsFinalization_ = true;
};

typedef std::variant<
    ImageContentsConfiguratorHelper,
    Model3DContentsConfiguratorHelper,
    ShadowConfiguratorHelper,
    StaticMapConfiguratorHelper,
    MapViewConfiguratorHelper,
    StrokeConfiguratorHelper,
    GradientConfiguratorHelper,
    BlurConfiguratorHelper,
    ParticleConfiguratorHelper,
    VideoConfiguratorHelper,
    TextConfiguratorHelper,
    ReflectiveConfiguratorHelper,
    ReflectiveContainerConfiguratorHelper,
    CloneConfiguratorHelper,
    ShaderConfiguratorHelper,
    View3DConfiguratorHelper>
    RenderLayerConfiguratorHelperVariant;
} // namespace diamond::engine
