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
#include <vector>

#include <diamond/foundation/Loop.h>
#include <diamond/foundation/LoopDefs.h>
#include <diamond/foundation/types.h>

namespace diamond::engine {
class EvalLayerBuiltinInstance;
class EvalLayerComponentInstance;
class EvalLayerComponentVirtualSublayer;
class EvalLayerPatchInstance;
class EvalPatchInstance;
class EvalPort;

#pragma mark - Interfaces

/// Interface for EvalLayer that allows setting sublayers.
class IEvalLayerCanSetSublayers {
 public:
  /// Sets the sublayers for this layer.
  virtual void setSublayers(std::vector<EvalLayerPatchInstance*> sublayers) = 0;

  virtual ~IEvalLayerCanSetSublayers() {}
};

/// Interface for EvalLayer that allows setting masked layers.
class IEvalLayerCanSetMaskedLayers {
 public:
  /// Sets the masked layers for this layer.
  virtual void setMaskedLayers(
      std::vector<EvalLayerPatchInstance*> sublayers) = 0;

  virtual ~IEvalLayerCanSetMaskedLayers() {}
};

/// IEvalLayers can have parents that are not IEvalLayers themselves (e.g.
/// EvalLayerContainer) so there is a separate interface for classes that can be
/// parents.
class IEvalLayerParent {
 public:
  /// Tells a parent that a child has a change that would affect the
  /// IntermediateLayer hierarchy. This should be passed up the eval layer
  /// hierarchy to the root.
  virtual void childLayerHasChangeThatWouldAffectIntermediateLayerHierarchy(
      const FrameNumber currentFrame) = 0;

  /// Tells a parent that a child has a change to the z-index.
  virtual void childLayerHasChangeToZIndex(const FrameNumber currentFrame) = 0;

  virtual ~IEvalLayerParent() {}
};

#pragma mark - Port Caches

/// A struct to be used privately inside EvalLayerPatchInstance to store a cache
/// for port values. Caches values on change to avoid expensive lookups.
template <typename T>
struct _EvalLayerPatchInstancePortCache {
  /// The port for which this is currently cached.
  EvalPort* port = nullptr;

  /// The cached values, if any.
  std::optional<std::vector<T>> values = std::nullopt;

  /// The last frame number on which the values were updated.
  FrameNumber lastUpdatedFrameNumber = 1;

  /// The default value to return from getter if no cached value found.
  const T defaultValueIfNotCached{};

  /// The default value to set in setter when loop of values is empty.
  const T defaultValueIfEmptyLoop{};
};

#pragma mark - EvalLayerPatchInstance

/// EvalLayerPatchInstance is the base class for all EvalLayers which define the
/// runtime evaluation model for layers to easily track changes to layers and
/// generate render state to send to the renderer.
class EvalLayerPatchInstance : public IEvalLayerParent {
 public:
  EvalLayerPatchInstance(
      EvalPatchInstance* const instance,
      const FrameNumber currentFrame);
  virtual ~EvalLayerPatchInstance() = 0;

  /// Returns the identifier for the layer.
  [[nodiscard]] ID identifier(void) const;

  /// Returns EvalLayer sublayers. Empty unless overridden in subclasses.
  [[nodiscard]] virtual const std::vector<EvalLayerPatchInstance*>& sublayers(
      void) const;

  /// Returns EvalLayer masked layers. Empty unless overridden in subclasses.
  [[nodiscard]] virtual const std::vector<EvalLayerPatchInstance*>&
  maskedLayers(void) const;

  /// Returns the IEvalLayerParent parent.
  [[nodiscard]] IEvalLayerParent* parent(void) const;

  /// Sets the IEvalLayerParent parent.
  void setParent(IEvalLayerParent* parent);

  /// Call whenever the eval ports change and we may need to update pointers.
  void evalPortsChanged(const FrameNumber frameNumber);

  /// Call whenever the loop count has changed.
  void loopCountDidChangeOnFrame(const FrameNumber currentFrame);

  /// Call whenever a port on a layer changes value.
  void portValueChanged(
      const EvalPort* port,
      const Loop& loop,
      const bool isInput,
      const FrameNumber currentFrame);

#pragma mark - Cast

  /// Returns pointer to EvalLayerBuiltinInstance or nullptr if not that
  /// subclass.
  [[nodiscard]] virtual EvalLayerBuiltinInstance* asBuiltinInstance(void);

  /// Returns pointer to EvalLayerComponentInstance or nullptr if not that
  /// subclass.
  [[nodiscard]] virtual EvalLayerComponentInstance* asComponentInstance(void);

  /// Returns pointer to EvalLayerComponentVirtualSublayer or nullptr if not
  /// that subclass.
  [[nodiscard]] virtual EvalLayerComponentVirtualSublayer*
  asComponentVirtualSublayer(void);

#pragma mark - Helpers

  /// Whether this layer RECURSIVELY has changes that would affect the
  /// IntermediateLayer hierarchy this frame.
  bool recursivelyHasChangeThatWouldAffectIntermediateLayerHierarchy(
      const FrameNumber currentFrame);

  /// Whether this layer DIRECTLY has changes that would affect the
  /// IntermediateLayer hierarchy this frame.
  bool directlyHasChangeThatWouldAffectIntermediateLayerHierarchy(
      const FrameNumber currentFrame);

  /// Returns whether the loop index of this layer is enabled.
  bool isEnabled(const LoopIndex loopIndex) const;

  /// Returns whether to reverse the z-index of children.
  bool shouldReverseZIndex(const LoopIndex loopIndex) const;

  /// Whether z-index of children may have changed for the given frame.
  /// This can be due to the reverse z-index changing for this layer or
  /// individual child layer z-indexes changing.
  bool zIndexForChildrenHasChanged(const FrameNumber currentFrame) const;

  /// Call whenever the layer has a change to its z-index, so that we
  /// can mark it and tell the parent that it has a child with a z-index
  /// change.
  void layerHasChangeToZIndex(const FrameNumber currentFrame);

  /// The specified z-index for the loop index of this layer.
  Integer zIndex(const LoopIndex loopIndex) const;

  /// Returns the loop count of the layer.
  LoopCount loopCount(void) const;

#pragma mark - IEvalLayerParent

  void childLayerHasChangeThatWouldAffectIntermediateLayerHierarchy(
      const FrameNumber currentFrame) override;

  void childLayerHasChangeToZIndex(const FrameNumber currentFrame) override;

 private:
  /// The instance that backs this layer.
  EvalPatchInstance* instance_ = nullptr;

  /// The parent of this layer.
  IEvalLayerParent* parent_ = nullptr;

  /// Helper to call to mark layer and recursively upwards as having a change.
  void markLayerHasChangeThatWouldAffectIntermediateLayerHierarchy(
      const FrameNumber frameNumber);

  /// The last frame on which this or an ancestor layer has a change that would
  /// affect the IntermediateLayer hierarchy and thus requires it to be
  /// processed.
  FrameNumber
      recursiveHasChangeThatWouldAffectIntermediateLayerHierarchyLastFrameNumber_ =
          1;

  /// The last frame on which this has had a change that would affect the
  /// IntermediateLayer hierarchy and thus requires it to be processed. This is
  /// NOT recursive, this is about this layer specifically.
  FrameNumber
      directlyHasChangeThatWouldAffectIntermediateLayerHierarchyLastFrameNumber_ =
          1;

  /// The last frame on which a child of this had a change to the z-index.
  FrameNumber childHasChangeToZIndexLastFrameNumber_ = 1;

  /// Cache for the enabled port values.
  _EvalLayerPatchInstancePortCache<bool> enablePortCache_;

  /// Cache for the Sublayer Stacking port values. Note that this port is an
  /// enum, but it is 0 or 1 so we can cache as a boolean.
  _EvalLayerPatchInstancePortCache<bool> sublayerStackingPortCache_;

  /// Cache for the Z-Index port values.
  _EvalLayerPatchInstancePortCache<Integer> zIndexPortCache_;
};
} // namespace diamond::engine
