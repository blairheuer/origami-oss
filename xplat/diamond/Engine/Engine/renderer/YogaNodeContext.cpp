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

#include "YogaNodeContext.h"

using namespace diamond::engine;

YogaNodeContext::YogaNodeContext(PatchIndexPath key, YGConfigRef config)
    : key_(std::move(key)), config_(config) {}

const PatchIndexPath& YogaNodeContext::getKey() const {
  return key_;
}

YogaNodeContext::~YogaNodeContext() {
  YGConfigFree(config_);
}

const FloatVec4& YogaNodeContext::alignmentInsets(void) const {
  return alignmentInsets_;
}

void YogaNodeContext::setAlignmentInsets(FloatVec4 alignmentInsets) {
  alignmentInsets_ = alignmentInsets;
}

void YogaNodeContext::setYogaMeasureLambda(
    YGNodeRef yogaNode,
    MeasureFunction measureFunction) {
  // Yoga asserts that you do not have any children when setting a measure
  // function, but our children are updated AFTER configuration, so the layer
  // could have children from a previous pass if this is the root of a layer
  // component that changed. Warn and just remove, which should be okay.
  if (YGNodeGetChildCount(yogaNode)) {
    YGNodeRemoveAllChildren(yogaNode);
  }

  // Yoga's measure function must be a static pointer, so that means we can't
  // capture any context. To work around this we set the actual render function
  // on the YogaNodeContext and then use this function to get the context and
  // call that.
  YogaNodeContext* context =
      static_cast<YogaNodeContext*>(YGNodeGetContext(yogaNode));
  if (context) {
    context->measureFunction = measureFunction;

    YGNodeSetMeasureFunc(
        yogaNode,
        [](YGNodeConstRef node,
           float width,
           YGMeasureMode widthMode,
           float height,
           YGMeasureMode heightMode) -> YGSize {
          YogaNodeContext* nodeContext =
              static_cast<YogaNodeContext*>(YGNodeGetContext(node));

          if (nodeContext && nodeContext->measureFunction) {
            return nodeContext->measureFunction(
                node, nodeContext, width, widthMode, height, heightMode);
          } else {
            return {0, 0};
          }
        });

    YGNodeMarkDirty(yogaNode);
  }
}
