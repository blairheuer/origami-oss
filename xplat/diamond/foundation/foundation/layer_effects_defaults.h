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

namespace diamond::engine::LayerEffectsDefaults {
struct CoreImageFilterMetadata {
  std::string filterName;
  std::string inputKey;
  std::string portName;
  Float minimumValue;
  Float maximumValue;
  Float defaultValue;
};

static const CoreImageFilterMetadata& metadataForBlurEffect(void) {
  static std::once_flag t;
  static CoreImageFilterMetadata metadata;
  std::call_once(t, [&]() {
    metadata = {
        .filterName = "CIGaussianBlur",
        .inputKey = "inputRadius",
        .portName = "Radius",
        .minimumValue = 0.0,
        .maximumValue = 100.0,
        .defaultValue = 10.0,
    };
  });
  return metadata;
}

static const CoreImageFilterMetadata& metadataForBrightnessEffect(void) {
  static std::once_flag t;
  static CoreImageFilterMetadata metadata;
  std::call_once(t, [&]() {
    metadata = {
        .filterName = "CIColorControls",
        .inputKey = "inputBrightness",
        .portName = "Brightness",
        .minimumValue = -1.0,
        .maximumValue = 1.0,
        .defaultValue = 0.0,
    };
  });
  return metadata;
}

static const CoreImageFilterMetadata& metadataForContrastEffect(void) {
  static std::once_flag t;
  static CoreImageFilterMetadata metadata;
  std::call_once(t, [&]() {
    metadata = {
        .filterName = "CIColorControls",
        .inputKey = "inputContrast",
        .portName = "Contrast",
        .minimumValue = 0.25,
        .maximumValue = 4.0,
        .defaultValue = 1.0,
    };
  });
  return metadata;
}

static const CoreImageFilterMetadata& metadataForSaturationEffect(void) {
  static std::once_flag t;
  static CoreImageFilterMetadata metadata;
  std::call_once(t, [&]() {
    metadata = {
        .filterName = "CIColorControls",
        .inputKey = "inputSaturation",
        .portName = "Saturation",
        .minimumValue = 0.0,
        .maximumValue = 2.0,
        .defaultValue = 1.0,
    };
  });
  return metadata;
}

static const CoreImageFilterMetadata& metadataForHueRotateEffect(void) {
  static std::once_flag t;
  static CoreImageFilterMetadata metadata;
  std::call_once(t, [&]() {
    metadata = {
        .filterName = "CIHueAdjust",
        .inputKey = "inputAngle",
        .portName = "Angle",
        .minimumValue = 0.0, // NOTE: These values will be converted from
                             // degrees to radians when the patch is evaluated
        .maximumValue = 360.0,
        .defaultValue = 0.0,
    };
  });
  return metadata;
}

static const CoreImageFilterMetadata& metadataForSepiaEffect(void) {
  static std::once_flag t;
  static CoreImageFilterMetadata metadata;
  std::call_once(t, [&]() {
    metadata = {
        .filterName = "CISepiaTone",
        .inputKey = "inputIntensity",
        .portName = "Intensity",
        .minimumValue = 0.0,
        .maximumValue = 1.0,
        .defaultValue = 1.0,
    };
  });
  return metadata;
}
static const CoreImageFilterMetadata& metadataForEDRGainEffect(void) {
  static std::once_flag t;
  static CoreImageFilterMetadata metadata;
  std::call_once(t, [&]() {
    metadata = {
        .filterName = "DiamondEDRGain",
        .inputKey = "inputAmount",
        .portName = "Amount",
        .minimumValue = 0.0,
        .maximumValue = 10.0,
        .defaultValue = 1.0,
    };
  });
  return metadata;
}

static const CoreImageFilterMetadata& metadataForMeteorEffect(void) {
  static std::once_flag t;
  static CoreImageFilterMetadata metadata;
  std::call_once(t, [&]() {
    metadata = {
        .filterName = "DiamondMeteor",
        .inputKey = "inputAmount",
        .portName = "Amount",
        .minimumValue = 0.0,
        .maximumValue = 10.0,
        .defaultValue = 1.0,
    };
  });
  return metadata;
}

static const CoreImageFilterMetadata& metadataForSRLEffect(void) {
  static std::once_flag t;
  static CoreImageFilterMetadata metadata;
  std::call_once(t, [&]() {
    metadata = {
        .filterName = "DiamondSRL",
        .inputKey = "inputAmount",
        .portName = "Amount",
        .minimumValue = 0.0,
        .maximumValue = 1.0,
        .defaultValue = 0.5,
    };
  });
  return metadata;
}

static const CoreImageFilterMetadata& metadataForCompressLuminanceEffect(void) {
  static std::once_flag t;
  static CoreImageFilterMetadata metadata;
  std::call_once(t, [&]() {
    metadata = {
        .filterName = "DiamondCompressLuminance",
        .inputKey = "inputAmount",
        .portName = "Amount",
        .minimumValue = 0.0,
        .maximumValue = 1.0,
        .defaultValue = 1.0,
    };
  });
  return metadata;
}

} // namespace diamond::engine::LayerEffectsDefaults
