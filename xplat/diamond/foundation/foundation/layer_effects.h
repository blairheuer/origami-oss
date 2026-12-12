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

#include <vector>

#include <diamond/foundation/unstructured.h>

namespace diamond::engine {
#pragma mark - Layer Effect

struct LayerEffect {
  /**
   * The filterName is the name used within the Core Image Filter initializer
   * e.g. "CIGaussianBlur" or "CISepiaTone"
   */
  std::string filterName = {};

  /**
   * The filterInputKey is the property of the filter that will be changed using
   * the "currentValue" property In the cause of the CIGaussianBlur filter, the
   * inputKey will be "inputRadius" This directly affects how much blur is
   * applied to the filter. Most filters have a single inputKey, but some can
   * have multiple. In cases such as with "CIColorControls" which has three
   * inputKeys: "inputSaturation", "inputBrightness" and "inputContrast", we
   * would like to target a specific property
   */
  std::string filterInputKey = {};

  /**
   * The value that will be modified from the patch graph to change the
   * intensity of the filter NOTE: Each filter has a different minimum and
   * maximum value.
   */
  Float currentValue = 0.0;

  /**
   * Optional bag of additional parameters for the filter. Any effect can
   * populate this with typed values, e.g. {"inputHardEdges",
   * Unstructured(true)}.
   */
  Unstructured::Map additionalParameters = Unstructured::emptyMap();

  bool operator==(const LayerEffect& other) const;
  bool operator!=(const LayerEffect& other) const;

  Unstructured asUnstructured() const;
  bool isValid() const;
};

#pragma mark - Layer Effect Stack

struct LayerEffects {
  std::vector<LayerEffect> effects;

  /**
   Adds a new layer effect to the "stack"

   @param layerEffect  the new LayerEffect to add
   */
  void pushLayerEffect(LayerEffect effect);

  /**
   Merges all effects from a layer effect list into a single stack of effects

   @param layerEffects the layer effects to merge
   */
  void mergeLayerEffects(const LayerEffects& layerEffects);

  bool operator==(const LayerEffects& other) const;
  bool operator!=(const LayerEffects& other) const;

  Unstructured asUnstructured() const;

  static const std::shared_ptr<const LayerEffects>& empty();

  bool isEmpty() const;
};

LayerEffects layerEffectsFromUnstructured(const Unstructured& u);
} // namespace diamond::engine

namespace std {
template <>
struct hash<diamond::engine::LayerEffect> {
  size_t operator()(const diamond::engine::LayerEffect& layerEffect) const;
};

template <>
struct hash<diamond::engine::LayerEffects> {
  size_t operator()(const diamond::engine::LayerEffects& layerEffects) const;
};
} // namespace std
