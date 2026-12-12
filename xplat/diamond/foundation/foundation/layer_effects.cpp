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

#include "layer_effects.h"

#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/value.h>
#include <diamond/utils/hash.h>
#include <diamond/utils/math.h>
#include <folly/MapUtil.h>

namespace diamond::engine {
#pragma mark - Layer Effect

bool LayerEffect::operator==(const LayerEffect& other) const {
  return filterName == other.filterName &&
      filterInputKey == other.filterInputKey &&
      diamond::math::FloatsEqual(currentValue, other.currentValue) &&
      additionalParameters == other.additionalParameters;
}

bool LayerEffect::operator!=(const LayerEffect& other) const {
  return !(*this == other);
}

Unstructured LayerEffect::asUnstructured() const {
  Unstructured::Map u = Unstructured::Map{
      {"filterName", filterName.c_str()},
      {"filterInputKey", filterInputKey.c_str()},
      {"currentValue", currentValue},
  };

  if (!additionalParameters.empty()) {
    u["additionalParameters"] = Unstructured(additionalParameters);
  }

  return u;
}

bool LayerEffect::isValid() const {
  return !filterName.empty();
}

#pragma mark - Layer Effect Stack

void LayerEffects::pushLayerEffect(LayerEffect effect) {
  if (!effect.isValid()) {
    return;
  }
  effects.emplace_back(std::move(effect));
}

void LayerEffects::mergeLayerEffects(const LayerEffects& layerEffects) {
  // Push all the new effects into this.
  for (const auto& effect : layerEffects.effects) {
    pushLayerEffect(effect);
  }
}

bool LayerEffects::operator==(const LayerEffects& other) const {
  return effects == other.effects;
}

bool LayerEffects::operator!=(const LayerEffects& other) const {
  return !(*this == other);
}

const std::shared_ptr<const LayerEffects>& LayerEffects::empty() {
  static const LayerEffects emptyEffects{};
  static std::shared_ptr<const LayerEffects> emptyEffectsSharedPtr;
  if (!emptyEffectsSharedPtr) {
    emptyEffectsSharedPtr = std::make_shared<const LayerEffects>(emptyEffects);
  }
  return emptyEffectsSharedPtr;
}

bool LayerEffects::isEmpty() const {
  return effects.empty();
}

Unstructured LayerEffects::asUnstructured() const {
  if (isEmpty()) {
    return Unstructured::empty();
  }
  Unstructured::Array effectsArray;
  for (const auto& effect : effects) {
    effectsArray.emplace_back(effect.asUnstructured());
  }
  return effectsArray;
}

#pragma mark - Layer Effect Stack From Unstructured

static void updateLayerEffectParameterForKeyValue(
    const std::string& key,
    const Unstructured& value,
    LayerEffect& effect) {
  if (key == "filterName") {
    effect.filterName = value.asString();
  } else if (key == "filterInputKey") {
    effect.filterInputKey = value.asString();
  } else if (key == "currentValue") {
    effect.currentValue = value.asFloat();
  } else if (key == "additionalParameters") {
    effect.additionalParameters = value.asMap();
  } else {
    DEReportMustFix("Encountered unexpected key for layer effects");
  }
}

LayerEffects layerEffectsFromUnstructured(const Unstructured& u) {
  LayerEffects layerEffects = {};
  if (u.type() != engine::Unstructured::Type::ARRAY) {
    return layerEffects;
  }

  const Unstructured::Array& effectsArray = u.asArray();

  for (const auto& eff : effectsArray) {
    const Unstructured::Map& effectRun = eff.asMap();

    LayerEffect effect = {};

    for (const auto& item : effectRun) {
      updateLayerEffectParameterForKeyValue(item.first, item.second, effect);
    }

    layerEffects.pushLayerEffect(std::move(effect));
  }
  return layerEffects;
}
} // namespace diamond::engine

size_t std::hash<diamond::engine::LayerEffect>::operator()(
    const diamond::engine::LayerEffect& layerEffect) const {
  size_t seed = 0;
  diamond::hash_combine(seed, layerEffect.filterName);
  diamond::hash_combine(seed, layerEffect.filterInputKey);
  diamond::hash_combine(seed, layerEffect.currentValue);
  for (const auto& [key, value] : layerEffect.additionalParameters) {
    diamond::hash_combine(seed, key);
    diamond::hash_combine(seed, value);
  }
  return seed;
}

size_t std::hash<diamond::engine::LayerEffects>::operator()(
    const diamond::engine::LayerEffects& layerEffects) const {
  size_t seed = 0;
  for (const auto& layerEffect : layerEffects.effects) {
    diamond::hash_combine(seed, layerEffect);
  }
  return seed;
}
