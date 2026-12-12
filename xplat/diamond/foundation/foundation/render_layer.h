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

#include <optional>

#include <diamond/foundation/Loop.h>
#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/array.h>
#include <diamond/foundation/defs.h>
#include <diamond/foundation/path.h>
#include <diamond/foundation/render_layer_enums.h>
#include <diamond/foundation/render_layer_settings_generated.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/unstructured.h>
#include <folly/container/F14Map.h>
#include <yoga/Yoga.h>

namespace diamond::engine {
// Looking for the following structs, please refer to render_layer.fbs
// RenderLayerHierarchy
struct RenderLayerF;
struct RenderLayerSubHierarchy;

struct RenderLayer {
  // WARNING: You must update RenderLayerF (render_layer.fbs) and regenerate
  // flatbuffers when adding properties to this struct.

  RenderLayerType type = RenderLayerType::DEFAULT;

  PatchIndexPath layerPath = {};

  /// The layer path of the parent for this layer. Note that this is not just
  /// layerPath.parent() as that is the container for this layer. This is the
  /// parent in the layer hierarchy.
  PatchIndexPath parentLayerPath = {};

  PatchIndexPath maskLayerPath = {};

  // Info for Yoga layout. Copied into the layout related properties, not
  // present in the renderer.
  YGNodeRef yogaNode = nullptr;

  bool enable = true;

  /// Whether this layer was culled by occlusion optimization.
  /// This is set by the rendering pipeline, not user intent.
  /// A layer with enable=true but isOcclusionCulled=true was
  /// determined to be fully hidden behind opaque layers.
  bool isOcclusionCulled = false;

  bool hitTest = false;
  bool wantsHover = false;
  bool isPartOfLayoutSystem = false;

  FloatVec3 position = {0., 0., 0.};
  // Origin is the normalized position taking into account the parent size,
  // anchor, and pivot
  FloatVec2 origin = {0., 0.};
  FloatVec2 relativeTo = {0., 0.};
  FloatVec2 size = {100., 100.};
  FloatVec3 pivot = {.5, .5, 0.};
  FloatVec3 rotation = {0., 0., 0.};
  GradientColor backgroundColor = {{}, GradientColorType::NONE};
  Float opacity = 1.;
  FloatVec3 scale = FloatVec3Ones;
  FloatVec4 cornerRadius = {0., 0., 0., 0.};
  bool smoothCorners = false;
  std::optional<ShadowSettings> shadow = std::nullopt;
  BlendMode blendMode = BlendMode::Normal;

  /*
   This is updated during the layout algorithm, rather than from a port.
   It is an inset applied to the frame of the CALayer just before display.
   It is already incorporated into the position, origin, and size of this
   layer by the RenderStateBuilder.
   It is used so that text layers can be measured as if their height is
   only from cap height to baseline, but the actual layer will have padding
   so it doesn't clip the text.
   */
  FloatVec4 alignmentInsets = {};

  ID contents = IDInvalid;
  ContentMode contentMode = ContentMode::RESIZE_ASPECT_FILL;
  GradientColor foregroundColor = GradientColor({0, 0, 0, 1});

  // Particle system only
  std::optional<ParticleLayer> particles = std::nullopt;
  // Shape layer only
  std::optional<StrokeSettings> stroke = std::nullopt;
  // Layers with paths only
  std::optional<Path> path = std::nullopt;
  // Gradient layer only
  std::optional<GradientSettings> gradient = std::nullopt;
  // Video layer only
  std::optional<VideoSettings> video = std::nullopt;
  // Blur layer only
  std::optional<BlurSettings> blur = std::nullopt;
  // Text layer only
  std::optional<TextSettings> text = std::nullopt;
  // Map snapshot layer only
  std::optional<MapSnapshotSettings> mapSnapshot = std::nullopt;
  // Map View layer only
  std::optional<MapViewSettings> mapView = std::nullopt;
  // Only for reflective layer.
  Unstructured::Map reflectiveProps = Unstructured::emptyMap();
  // Only for reflective container layer: smooth-union blend radius of the
  // merge.
  Float reflectiveContainerSmoothness = 40.0;
  // Only for reflective container layer: shared glass material props, routed to
  // the merged base + highlight subtrees (mirrors reflectiveProps).
  Unstructured::Map reflectiveContainerProps = Unstructured::emptyMap();
  // Only for reflective container layer: gaussian softening radius of the
  // merged field, in points (iOS/macOS 26.1+). 0 disables it.
  Float reflectiveContainerGaussianRadius = 0.0;
  // Only for reflective element layer: how the element combines into the merged
  // field. 0 = union (default), 1 = subtract, 2 = intersect.
  Integer reflectiveElementOperation = 0;

  // 3D Scene Group properties
  Float perspective = 500.0; // Depth strength via m34 = -1/perspective
  FloatVec3 sceneOrigin = {0.0, 0.0, 0.0}; // Vanishing point position
  FloatVec3 sceneRotation = {0.0, 0.0, 0.0}; // Scene tilt

  // Computed by engine based on hierarchy - true if any ancestor is a 3D Scene
  // Group
  bool isInsideScene3DGroup = false;

  // Only for Shader layer.
  std::optional<ShaderSettings> shader = std::nullopt;

  // Only for 3D Scene layer.
  std::optional<View3DSettings> view3D = std::nullopt;

  // Only for 3D Model layer. In model/scene units, not normalized.
  FloatVec3 model3DOrigin = {0.0, 0.0, 0.0};
  FloatVec3 model3DOriginRotation = {0.0, 0.0, 0.0};
  double model3DOriginScale = 1.0;
  // 2 is "+Y", the identity up axis, and must match the port's own default:
  // a layer type that omits the Setup Up Axis port never writes this, so any
  // other value here would silently rotate it.
  Integer model3DOriginOrientation = 2;
  std::optional<Model3DPlaybackSettings> model3DPlayback = std::nullopt;

  // Setup-guide visibility, shared by every 3D child layer that has a
  // placement of its own inside a 3D Scene.
  bool setup3D = false;

  std::optional<LayerEffects> contentLayerEffects = std::nullopt;

  bool masksToBounds = true;
  StandardShape standardShape = StandardShape::RECTANGLE;

  bool shouldSizeToParentWidth = false;
  bool shouldSizeToParentHeight = false;

  bool widthIsAuto = false;
  bool heightIsAuto = false;

  // This will reflect the frame number (from the engine, not renderer) in which
  // this layer was last updated. If it hasn't changed then no properties have
  // changed.
  FrameNumber lastDirtiedEngineFrame = 0;

  // Only for Clone layer.
  PatchIndexPath cloneSourceLayerPath = {};

  /// Whether this represents a valid layer.
  bool isValid(void) const;

  Float radius() const;
  bool hasCornerRadius() const;
  bool hasContinuousCorners() const;
  bool allCornerRadiusComponentsAreEqual() const;
  bool isPseudoIndependentCornerRadius() const;

  /// Checks if the stroke: exists, has a width > 0 and start-end are different.
  bool hasValidStroke() const;

  /// Checks if the shadow exist and is "drawable".
  bool hasValidShadow() const;

  // Returns true if the layer is of type color fill or gradient fill.
  bool isKindOfFillType() const;

  /// Returns true if the background color is fully opaque (alpha = 1.0 for all
  /// color stops).
  bool hasOpaqueBackgroundColor() const;

  /// Returns true if the gradient is fully opaque (alpha = 1.0 for all color
  /// stops).
  bool hasOpaqueGradient() const;

  /// Returns true if this layer is fully opaque and can occlude layers behind
  /// it. Supports color fills, gradients, and rectangle shapes with opaque
  /// backgrounds. Used for occlusion culling optimization.
  bool canOccludeLayersBehind() const;

  friend dflatbuffers::Offset<RenderLayerF> pack(
      dflatbuffers::FlatBufferBuilder& _fbb,
      const RenderLayer& object);
  friend RenderLayer unpack(const RenderLayerF* object);
  friend std::ostream& operator<<(std::ostream& s, RenderLayer const& v);
  friend struct RenderLayerConfigurator;

  bool operator==(const RenderLayer& other) const;
  bool operator!=(const RenderLayer& other) const;
};

struct RenderLayerHierarchy {
  PatchIndexPath layerPath = {};

  std::vector<RenderLayerHierarchy> sublayers = {};
  std::vector<RenderLayerHierarchy> maskedLayers = {};

  FrameNumber recursiveChildAddedOrDeletedFrame = 0;

  bool operator==(const RenderLayerHierarchy& other) const;
  bool operator!=(const RenderLayerHierarchy& other) const;

  std::optional<RenderLayerSubHierarchy> subHierarchyFrom(
      const PatchIndexPath& path) const;

  /// Inserts a RenderLayerSubHierarchy and returns true when successful.
  bool addSubHierarchy(const RenderLayerSubHierarchy& subhierarchy);

  /// Removes a layer with indexPath.
  /// returns a flattened list of all sublayers and masks that were children of
  /// that hierarchy or empty if something went wrong.
  std::vector<PatchIndexPath> removeLayer(const PatchIndexPath& path);

  /// This produces a "sparse" copy, which means that any layer with
  /// recursiveChildAddedOrDeletedFrame <= includeChangesAfterFrame will not
  /// have children included. This allows us to skip entire subtrees of the
  /// hierarchy, so we can send much smaller delta updates to the Renderer.
  RenderLayerHierarchy getSparseCopy(
      const FrameNumber includeChangesAfterFrame) const;

  /// This will take a "sparse" layer hierarchy, which means that layers where
  /// recursiveChildAddedOrDeletedFrame <= our layer's
  /// recursiveChildAddedOrDeletedFrame won't include children / masks. If the
  /// outDeletedHierarchies is non-null then any layer hierarchies which were
  /// deleted in the update will be added there.
  void updateUsingSparseHierarchy(
      const RenderLayerHierarchy& sparseHierarchy,
      folly::F14FastMap<PatchIndexPath, RenderLayerHierarchy>*
          outDeletedHierarchies);

  /// Returns a set of all the hierarchies that have been modified (added, or
  /// deleted) since a particular frame.
  std::set<PatchIndexPath> changedHierarchiesSinceFrame(
      const FrameNumber frame) const;
};

std::ostream& operator<<(std::ostream& Str, RenderLayer const& v);
std::ostream& operator<<(std::ostream& Str, RenderLayerHierarchy const& v);

/// Returns an invalid RenderLayer to return when unable to find a valid one.
const RenderLayer& invalidRenderLayer(void);
} // namespace diamond::engine
