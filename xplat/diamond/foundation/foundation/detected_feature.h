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

#include <diamond/foundation/dmath.h>
#include <diamond/foundation/face.h>
#include <diamond/foundation/hand_joint_generated.h>
#include <diamond/foundation/object_feature_generated.h>
#include <diamond/foundation/qrcode_feature_generated.h>
#include <diamond/foundation/saliency_feature_generated.h>
#include <diamond/foundation/types.h>
#include <diamond/utils/hash.h>
#include <folly/container/F14Map.h>

namespace diamond::engine {
struct DetectedFeature {
  std::vector<Face> faces;
  std::vector<QRCodeFeature> qrCodes;
  SaliencyFeature saliencyFeature;
  ObjectFeature objectFeature;
  std::vector<DetectedHand> hands;
};

struct PatchIndexPath;

using DetectedFeatureMap = folly::F14FastMap<PatchIndexPath, DetectedFeature>;
} // namespace diamond::engine
