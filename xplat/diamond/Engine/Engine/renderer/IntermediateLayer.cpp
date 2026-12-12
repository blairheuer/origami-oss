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

#include "IntermediateLayer.h"

#include <iostream>

#include <diamond/foundation/ExecPatch.h>
#include "../evaluation/EvalBuiltinInstance.h"

namespace diamond::engine::renderer {
IntermediateLayer::IntermediateLayer(
    EvalBuiltinInstance* instance,
    PatchIndexPath originalLayerPath,
    std::optional<PatchIndexPath> renamedLayerPath,
    const FrameNumber frameNumber)
    : originalLayerPath_(std::move(originalLayerPath)),
      renamedLayerPath_(std::move(renamedLayerPath)),
      instance_(instance),
      recursiveChildAddedOrDeleted_(frameNumber) {}

bool IntermediateLayer::isRoot(void) const {
  return instance_ == nullptr;
}

Builtin IntermediateLayer::builtin(void) const {
  return instance_ ? instance_->builtin() : Builtin::LAYER;
}

FrameNumber IntermediateLayer::recursiveChildAddedOrDeleted(void) const {
  return recursiveChildAddedOrDeleted_;
}

void IntermediateLayer::setRecursiveChildAddedOrDeleted(
    const FrameNumber frame) {
  recursiveChildAddedOrDeleted_ = frame;
}

bool IntermediateLayer::shouldReverseSublayerZIndex(void) const {
  return reverseSublayerZIndex_;
}

void IntermediateLayer::setReverseSublayerZIndex(const bool reverse) {
  reverseSublayerZIndex_ = reverse;
}

Integer IntermediateLayer::zIndex(void) const {
  return zIndex_;
}

void IntermediateLayer::setZIndex(const Integer zIndex) {
  zIndex_ = zIndex;
}

bool IntermediateLayer::operator==(const IntermediateLayer& other) const {
  return (
      instance_ == other.instance_ &&
      originalLayerPath_ == other.originalLayerPath_ &&
      renamedLayerPath_ == other.renamedLayerPath_
      // These two checks make it recursive
      && sublayers == other.sublayers && maskedLayers == other.maskedLayers);
}

EvalBuiltinInstance* IntermediateLayer::instance(void) const {
  return instance_;
}

const PatchIndexPath& IntermediateLayer::layerPath(void) const {
  if (renamedLayerPath_.has_value()) {
    return *renamedLayerPath_;
  } else {
    return originalLayerPath_;
  }
}

const PatchIndexPath& IntermediateLayer::originalLayerPath(void) const {
  return originalLayerPath_;
}

#if DEBUG
void IntermediateLayer::print(const size_t indent, const bool mask) const {
  for (const auto& maskedLayer : maskedLayers) {
    maskedLayer.print(indent + 1, true);
  }
  for (size_t ii = 0; ii < indent; ++ii) {
    std::cout << "  ";
  }
  std::cout << (mask ? "v" : "-") << " " << layerPath();
  if (renamedLayerPath_.has_value()) {
    std::cout << " (" << originalLayerPath_ << ")";
  }
  std::cout << std::endl;
  for (const auto& sublayer : sublayers) {
    sublayer.print(indent + 1);
  }
}

#endif
} // namespace diamond::engine::renderer
