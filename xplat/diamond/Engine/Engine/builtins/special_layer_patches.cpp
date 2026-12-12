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

#include "special_layer_patches.h"

#include <PreferencesEngine/Preferences.h>
#include <diamond/foundation/layer_defaults.h>
#include <folly/container/F14Set.h>
#include "../util/layer_port_creation.h"

namespace diamond::engine {
std::vector<Patch> BlurLayerPatch::prototypePatches() const {
  return {Patch{
      .builtin = Builtin::PRIVATE_BLUR_LAYER,
      .name = "Blur Effect",
      .inputs =
          {// Main: HF
           makeEnablePort(),
           // Main: Component
           Port{
               .name = "Blur Radius",
               .tag = LayerPorts::BlurRadius,
               .typeInfo =
                   {
                       Type::FLOAT,
                       SubtypeGeneric,
                       TypeInfo::MinimumValue(LayerDefaults::BLUR_RADIUS_MIN),
                       TypeInfo::MaximumValue(LayerDefaults::BLUR_RADIUS_MAX),
                   },
               .defaultValue = LayerDefaults::BLUR_RADIUS,
           },
           Port{
               .name = "Blur Scale",
               .tag = LayerPorts::BlurScale,
               .typeInfo =
                   {
                       Type::FLOAT,
                       SubtypeFloat::Percent,
                       TypeInfo::MinimumValue(0),
                       TypeInfo::MaximumValue(1),
                   },
               .defaultValue = LayerDefaults::BLUR_SCALE,
           },
           Port{
               .name = "Saturation",
               .tag = LayerPorts::BlurSaturation,
               .typeInfo =
                   {
                       Type::FLOAT,
                       SubtypeFloat::Percent,
                       TypeInfo::MinimumValue(
                           LayerDefaults::BLUR_SATURATION_MIN),
                       TypeInfo::MaximumValue(
                           LayerDefaults::BLUR_SATURATION_MAX),
                   },
               .defaultValue = LayerDefaults::BLUR_SATURATION,
           },
           // Main: LF
           makeOpacityPort(),
           CATEGORY_FILTERS},
      .editorData = PatchEditorData{
          .libraryInfo = {
              .tags = {kEditorDataLibraryInfoTagHidden},
              .category = kEditorDataLibraryInfoCategoryOther,
          }}}};
}

std::vector<Patch> ParticleLayerPatch::prototypePatches() const {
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
        // Main: Component
        Port{
            .name = "Size Range",
            .tag = LayerPorts::SizeVariance,
            .typeInfo = {Type::FLOAT},
            .defaultValue = LayerDefaults::ParticleSystem::SIZE_VARIANCE,
        },
        Port{
            .name = "Size Delta",
            .tag = LayerPorts::SizeDelta,
            .typeInfo = {Type::FLOAT},
            .defaultValue = LayerDefaults::ParticleSystem::SIZE_DELTA,
        },
        makeImagePort(),
        // Main: LF
        makeForegroundColorPort(
            "Color Start", LayerDefaults::ParticleSystem::COLOR_START),
        Port{
            .name = "Color End",
            .tag = LayerPorts::ColorChange,
            .typeInfo = {Type::COLOR},
            .defaultValue = LayerDefaults::ParticleSystem::COLOR_END,
        },
        makeOpacityPort(),
        // Category: Particle System
        Port{
            .name = "Lifetime",
            .tag = LayerPorts::Lifetime,
            .typeInfo = {Type::FLOAT, SubtypeFloat::Duration},
            .defaultValue = LayerDefaults::ParticleSystem::LIFE_TIME,
            .editorData =
                PortEditorData{
                    .category = "Particle System",
                },
        },
        Port{
            .name = "Birthrate",
            .tag = LayerPorts::BirthRate,
            .typeInfo = {Type::FLOAT},
            .defaultValue = LayerDefaults::ParticleSystem::BIRTH_RATE,
            .editorData =
                PortEditorData{
                    .category = "Particle System",
                },
        },
        Port{
            .name = "Velocity",
            .tag = LayerPorts::Velocity,
            .typeInfo = {Type::FLOAT},
            .defaultValue = LayerDefaults::ParticleSystem::VELOCITY,
            .editorData =
                PortEditorData{
                    .category = "Particle System",
                },
        },
        Port{
            .name = "Velocity Variance",
            .tag = LayerPorts::VelocityVariance,
            .typeInfo = {Type::FLOAT},
            .defaultValue = LayerDefaults::ParticleSystem::VELOCITY_VARIANCE,
            .editorData =
                PortEditorData{
                    .category = "Particle System",
                },
        },
        Port{
            .name = "Angle",
            .tag = LayerPorts::Angle,
            .typeInfo = {Type::FLOAT, SubtypeFloat::Angle},
            .defaultValue = LayerDefaults::ParticleSystem::ANGLE,
            .editorData =
                PortEditorData{
                    .category = "Particle System",
                },
        },
        Port{
            .name = "Angle Range",
            .tag = LayerPorts::AngleVariance,
            .typeInfo = {Type::FLOAT, SubtypeFloat::Angle},
            .defaultValue = LayerDefaults::ParticleSystem::ANGLE_VARIANCE,
            .editorData =
                PortEditorData{
                    .category = "Particle System",
                },
        },
        Port{
            .name = "Acceleration",
            .tag = LayerPorts::Acceleration,
            .typeInfo = {Type::VEC3},
            .defaultValue = LayerDefaults::ParticleSystem::ACCELERATION,
            .editorData =
                PortEditorData{
                    .category = "Particle System",
                },
        },
        Port{
            .name = "Random Seed",
            .tag = LayerPorts::RandomSeed,
            .typeInfo = {Type::INTEGER},
            .defaultValue = LayerDefaults::ParticleSystem::RANDOM_SEED,
            .editorData =
                PortEditorData{
                    .category = "Particle System",
                },
        },
        CATEGORY_LAYOUT_CHILD
            // Category: Transform
            // Not a layer scale, but a 1D scale of the particles.
            Port{
                .name = "Scale",
                .tag = LayerPorts::LayerScale,
                .typeInfo = {Type::FLOAT},
                .defaultValue = 1.,
                .editorData =
                    PortEditorData{
                        .category = LayerDefaults::Categories::TRANSFORM,
                    },
            },
        CATEGORY_FILTERS};
  } else {
    inputs = {
        // Main: HF
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        // Main: Component
        Port{
            .name = "Size Range",
            .tag = LayerPorts::SizeVariance,
            .typeInfo = {Type::FLOAT},
            .defaultValue = LayerDefaults::ParticleSystem::SIZE_VARIANCE,
        },
        Port{
            .name = "Size Delta",
            .tag = LayerPorts::SizeDelta,
            .typeInfo = {Type::FLOAT},
            .defaultValue = LayerDefaults::ParticleSystem::SIZE_DELTA,
        },
        makeImagePort(),
        // Main: LF
        makeForegroundColorPort(
            "Color Start", LayerDefaults::ParticleSystem::COLOR_START),
        Port{
            .name = "Color End",
            .tag = LayerPorts::ColorChange,
            .typeInfo = {Type::COLOR},
            .defaultValue = LayerDefaults::ParticleSystem::COLOR_END,
        },
        makeOpacityPort(),
        // Category: Particle System
        Port{
            .name = "Lifetime",
            .tag = LayerPorts::Lifetime,
            .typeInfo = {Type::FLOAT, SubtypeFloat::Duration},
            .defaultValue = LayerDefaults::ParticleSystem::LIFE_TIME,
            .editorData =
                PortEditorData{
                    .category = "Particle System",
                },
        },
        Port{
            .name = "Birthrate",
            .tag = LayerPorts::BirthRate,
            .typeInfo = {Type::FLOAT},
            .defaultValue = LayerDefaults::ParticleSystem::BIRTH_RATE,
            .editorData =
                PortEditorData{
                    .category = "Particle System",
                },
        },
        Port{
            .name = "Velocity",
            .tag = LayerPorts::Velocity,
            .typeInfo = {Type::FLOAT},
            .defaultValue = LayerDefaults::ParticleSystem::VELOCITY,
            .editorData =
                PortEditorData{
                    .category = "Particle System",
                },
        },
        Port{
            .name = "Velocity Variance",
            .tag = LayerPorts::VelocityVariance,
            .typeInfo = {Type::FLOAT},
            .defaultValue = LayerDefaults::ParticleSystem::VELOCITY_VARIANCE,
            .editorData =
                PortEditorData{
                    .category = "Particle System",
                },
        },
        Port{
            .name = "Angle",
            .tag = LayerPorts::Angle,
            .typeInfo = {Type::FLOAT, SubtypeFloat::Angle},
            .defaultValue = LayerDefaults::ParticleSystem::ANGLE,
            .editorData =
                PortEditorData{
                    .category = "Particle System",
                },
        },
        Port{
            .name = "Angle Range",
            .tag = LayerPorts::AngleVariance,
            .typeInfo = {Type::FLOAT, SubtypeFloat::Angle},
            .defaultValue = LayerDefaults::ParticleSystem::ANGLE_VARIANCE,
            .editorData =
                PortEditorData{
                    .category = "Particle System",
                },
        },
        Port{
            .name = "Acceleration",
            .tag = LayerPorts::Acceleration,
            .typeInfo = {Type::VEC3},
            .defaultValue = LayerDefaults::ParticleSystem::ACCELERATION,
            .editorData =
                PortEditorData{
                    .category = "Particle System",
                },
        },
        Port{
            .name = "Random Seed",
            .tag = LayerPorts::RandomSeed,
            .typeInfo = {Type::INTEGER},
            .defaultValue = LayerDefaults::ParticleSystem::RANDOM_SEED,
            .editorData =
                PortEditorData{
                    .category = "Particle System",
                },
        },
        CATEGORY_LAYOUT_CHILD
            // Category: Transform
            // Not a layer scale, but a 1D scale of the particles.
            Port{
                .name = "Scale",
                .tag = LayerPorts::LayerScale,
                .typeInfo = {Type::FLOAT},
                .defaultValue = 1.,
                .editorData =
                    PortEditorData{
                        .category = LayerDefaults::Categories::TRANSFORM,
                    },
            },
        CATEGORY_FILTERS};
  }
  return {
      Patch{
          .builtin = Builtin::PARTICLE_LAYER,
          .name = "Particle System",
          .inputs = std::move(inputs),
          .editorData =
              PatchEditorData{
                  .libraryInfo =
                      {
                          .category = kEditorDataLibraryInfoCategoryBasics,
                      }},
      },
  };
};

std::vector<Patch> ReflectiveLayerPatch::prototypePatches() const {
  return {Patch{
      .builtin = Builtin::PRIVATE_REFLECTIVE_LAYER,
      .name = "Reflective Layer",
      .inputs =
          {
              // Main: HF
              makeEnablePort(),
              makePositionPort(),
              makeZIndexPort(),
              makeAnchorPort(),
              makeSizePort(),
              makeBackgroundColorPort("Background", true),
              makeOpacityPort(),

              makeRadiusPort(),
              // Main: Component
              Port{
                  .name = "Props",
                  .tag = LayerPorts::ReflectiveProps,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(Unstructured::Map()),
              },
          },
      .editorData = PatchEditorData{
          .libraryInfo = {
              .tags = {kEditorDataLibraryInfoTagHidden},
              .category = kEditorDataLibraryInfoCategoryOther,
          }}}};
}

std::vector<Patch> ReflectiveContainerLayerPatch::prototypePatches() const {
  return {Patch{
      .builtin = Builtin::PRIVATE_REFLECTIVE_CONTAINER,
      .name = "Reflective Container",
      .inputs =
          {// Main: HF
           makeEnablePort(),
           makePositionPort(),
           makePositionTypePort(),
           makeZIndexPort(),
           makeAnchorPort(),
           makeSizePort(),
           // Main: Component
           makeMasksToBoundsPort(),
           makeSublayerStackingPort(),
           // Tints the merged glass. Transparent by default; when opaque
           // enough it fills the merged silhouette (follows the neck) via a
           // fill effect. Reuses the standard background-color port.
           makeBackgroundColorPort("Background", true),
           makeOpacityPort(),
           // Main: Component. Smooth-union blend radius of the merged glass
           // (maps ~1:1 to UIGlassContainerEffect.spacing).
           Port{
               .name = "Smoothness",
               .tag = LayerPorts::ReflectiveContainerSmoothness,
               .typeInfo =
                   {
                       Type::FLOAT,
                       SubtypeGeneric,
                       // Blend radius in points (not a percentage): only
                       // clamped to be non-negative, otherwise unbounded.
                       TypeInfo::MinimumValue(0),
                   },
               .defaultValue = 40.,
           },
           // Gaussian softening of the merged field, in points. 0 disables
           // it. Only takes effect on iOS/macOS 26.1+ (no-op below).
           Port{
               .name = "Gaussian Radius",
               .tag = LayerPorts::ReflectiveContainerGaussianRadius,
               .typeInfo =
                   {
                       Type::FLOAT,
                       SubtypeGeneric,
                       TypeInfo::MinimumValue(0),
                   },
               .defaultValue = 0.,
           },
           // Shared glass material (frost / refraction / highlight), routed
           // to the merged base + highlight subtrees via the bundled
           // propRouting.
           Port{
               .name = "Props",
               .tag = LayerPorts::ReflectiveContainerProps,
               .typeInfo = {Type::UNSTRUCTURED},
               .defaultValue = Value(Unstructured::Map()),
           },
           // Layout (flex) + Shadow + Filters (blend mode + layer effects).
           CATEGORY_LAYOUT_CONTAINER CATEGORY_SHADOW CATEGORY_FILTERS},
      .editorData = PatchEditorData{
          .libraryInfo = {
              .tags = {kEditorDataLibraryInfoTagHidden},
              .category = kEditorDataLibraryInfoCategoryOther,
          }}}};
}

std::vector<Patch> ReflectiveElementLayerPatch::prototypePatches() const {
  return {Patch{
      .builtin = Builtin::PRIVATE_REFLECTIVE_ELEMENT,
      .name = "Reflective Element",
      .inputs =
          {// Main: HF
           makeEnablePort(),
           makePositionPort(),
           makePositionTypePort(),
           makeZIndexPort(),
           makeAnchorPort(),
           makeSizePort(),
           // Main: Component
           makeMasksToBoundsPort(),
           makeSublayerStackingPort(),
           makeOpacityPort(),
           makeRadiusPort(),
           // How this element combines into the container's merged field:
           // union (merge in) or subtract (punch out). These are the only two
           // operations the underlying field supports.
           Port{
               .name = "Operation",
               .tag = LayerPorts::ReflectiveElementOperation,
               .typeInfo = {Type::INTEGER, SubtypeInteger::Enum},
               .defaultValue = Integer(0),
               .editorData =
                   PortEditorData{
                       .enumOptions =
                           {
                               "Union",
                               "Subtract",
                           },
                   },
           },
           // Standard Transform section (Scale / Rotation / Pivot). The
           // element's transform is applied both to its content and to its
           // shape in the container's merged signed-distance field.
           CATEGORY_TRANSFORM
               // Layout (flex) + Shadow + Filters (blend mode + layer effects).
               CATEGORY_LAYOUT_CONTAINER CATEGORY_SHADOW CATEGORY_FILTERS},
      .editorData = PatchEditorData{
          .libraryInfo = {
              .tags = {kEditorDataLibraryInfoTagHidden},
              .category = kEditorDataLibraryInfoCategoryOther,
          }}}};
}

std::vector<Patch> CloneLayerPatch::prototypePatches() const {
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
        Port{
            .name = "Layer",
            .tag = LayerPorts::CloneSourceLayer,
            .typeInfo =
                TypeInfo{Type::UNSTRUCTURED, SubtypeUnstructured::LayerID},
            .defaultValue = Unstructured(IDInvalid),
        },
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
        Port{
            .name = "Layer",
            .tag = LayerPorts::CloneSourceLayer,
            .typeInfo =
                TypeInfo{Type::UNSTRUCTURED, SubtypeUnstructured::LayerID},
            .defaultValue = Unstructured(IDInvalid),
        },
        // Main: LF
        makeOpacityPort(),
        makeRadiusPort(),
        makeSmoothCornersPort(),
        CATEGORY_LAYOUT_CHILD CATEGORY_STROKE CATEGORY_SHADOW CATEGORY_TRANSFORM
            CATEGORY_FILTERS};
  }

  return {Patch{
      .builtin = Builtin::CLONE_LAYER,
      .name = "Clone Layer",
      .prototype = "builtin.layer.clone",
      .inputs = std::move(inputs),
      .editorData = PatchEditorData{
          .libraryInfo = {
              .category = kEditorDataLibraryInfoCategoryOther,
          }}}};
}

const folly::F14FastSet<PatchObservedEvent>& CloneLayerPatch::observedEvents(
    void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {
      PatchObservedEvent::LayerLoopCount,
  };
  return observedEvents;
}

} // namespace diamond::engine
