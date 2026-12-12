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

#include "render_layer_settings.h"

#include <cmath>

#include <diamond/foundation/render_layer_settings_generated.h>

namespace diamond::engine {
bool StrokeSettingsIsVisible(const StrokeSettings& strokeSettings) {
  if (strokeSettings.strokeWidth <= 0.0001) {
    return false;
  }

  if (strokeSettings.strokeColor.getFirstColor().alpha() <= 0.01) {
    return false;
  }

  if (strokeSettings.lineCap == LineCap::Butt &&
      std::fabs(strokeSettings.strokeStart - strokeSettings.strokeEnd) <
          std::numeric_limits<Float>::epsilon()) {
    return false;
  }

  return true;
}

bool ShadowSettingsIsVisible(const ShadowSettings& shadowSettings) {
  return shadowSettings.opacity > 0;
}
} // namespace diamond::engine
