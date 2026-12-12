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

#import <tuple>

#import <Foundation/Foundation.h>

#import <RendererBase/DRDefines.h>
#import <diamond/foundation/PatchIndexPath.h>
#import <diamond/foundation/render_layer.h>
#import <diamond/utils/hash.h>

using diamond::engine::UInteger;

struct DRCALayerReuseKey {
  diamond::engine::PatchIndexPath layerPath = {};
  BOOL isMaskParent = false;
  BOOL isOuterShadowContainer = false;

  NSString *description();

  auto tie() const
  {
    return std::tie(layerPath, isMaskParent, isOuterShadowContainer);
  }
};

inline bool operator==(const DRCALayerReuseKey &lhs, const DRCALayerReuseKey &rhs)
{
  return (lhs.tie() == rhs.tie());
}

inline bool operator<(const DRCALayerReuseKey &lhs, const DRCALayerReuseKey &rhs)
{
  return (lhs.tie() < rhs.tie());
}

namespace std {
template <> struct hash<DRCALayerReuseKey> {
  size_t operator()(const DRCALayerReuseKey &reuseKey) const
  {
    size_t seed = 0;
    diamond::hash_combine(seed, reuseKey.layerPath);
    diamond::hash_combine(seed, reuseKey.isMaskParent);
    diamond::hash_combine(seed, reuseKey.isOuterShadowContainer);
    return seed;
  }
};
}
