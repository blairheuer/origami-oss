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

#include "EvalPort.h"

#include <PreferencesEngine/Preferences.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/utils/dflags.h>

#include "EvalPatchInstance.h"
#include "EvaluationObserver.h"

namespace diamond::engine {
EvalPort::EvalPort(
    const ExecPort* execPort,
    EvalPatchInstance* patch,
    FrameNumber currentFrameNumber)
    : execPort_(execPort),
      tag_(execPort->tag()),
      patch_(patch),
      lastDirtiedFrame_(currentFrameNumber) {}

EvalPort::EvalPort(
    const ExecPort* execPort,
    EvalPatchInstance* patch,
    const EvalPort* oldEvalPort)
    : execPort_(execPort),
      tag_(execPort->tag()),
      patch_(patch),
      lastDirtiedFrame_(oldEvalPort->lastDirtiedFrame_),
      loop_(oldEvalPort->loop_) {}

#pragma mark - Properties

const ExecPort* EvalPort::execPort(void) const {
  return execPort_;
}

PortTag EvalPort::tag(void) const {
  return tag_;
}

EvalPatchInstance* EvalPort::patch(void) const {
  return patch_;
}

void EvalPort::setWritesTo(folly::fbvector<EvalPort*> writesTo) {
  writesTo_ = std::move(writesTo);
}

const folly::fbvector<EvalPort*>& EvalPort::writesTo(void) const {
  return writesTo_;
}

void EvalPort::setRawReadsFrom(EvalPort* readsFrom) {
  rawReadsFrom_ = readsFrom;

  // If we are marked as dirty and then we are set to read from another port, we
  // need to make sure that we are dirty at least as recently as it was dirty.
  if (readsFrom && readsFrom->lastDirtiedFrame_ > lastDirtiedFrame_) {
    lastDirtiedFrame_ = readsFrom->lastDirtiedFrame_;
  }
}

const EvalPort* EvalPort::rawReadsFrom(void) const {
  return rawReadsFrom_;
}

const EvalPort* EvalPort::sourcePort(void) const {
  return rawReadsFrom_ ?: this;
}

bool EvalPort::isDirty(const FrameNumber currentFrameNumber) const {
  return lastDirtiedFrame_ >= currentFrameNumber;
}

void EvalPort::markAsDirty(const FrameNumber currentFrameNumber) {
  lastDirtiedFrame_ = currentFrameNumber;
}

void EvalPort::valueChanged(
    const Loop& loop,
    const FrameNumber currentFrameNumber) {
  markAsDirty(currentFrameNumber);

  // For backwards edges, the input is written to directly to an input port
  // (after a frame delay). Inform the patch that owns this port about the
  // change.
  if (execPort_->isInput()) {
    patch_->inputConnectionValueChanged(this, loop, currentFrameNumber);
  }

  // Tell all ports that this writes to that the value changed as well.
  for (const auto& writesTo : writesTo()) {
    writesTo->valueChanged(loop, currentFrameNumber);
  }
}

const Loop& EvalPort::readLoop(void) const {
  if (rawReadsFrom_) {
    // Read loop from the port that we read from.
    return rawReadsFrom_->readLoop();
  } else if (loop_.has_value()) {
    // Read loop set directly on this.
    return *loop_;
  } else {
    // Fallback to default loop.
    return execPort_->defaultValue();
  }
}

const Value& EvalPort::readValue(const LoopIndex loopIndex) const {
  // Read the loop
  const Loop& loop = readLoop();
  // Return the value for the current loop index with type casting.
  return valueAtLoopIndexCasting(
      loop,
      loopIndex,
      execPort_->typeInfo(),
      execPort_->rawReadsFrom() ? &(execPort_->rawReadsFrom()->typeInfo())
                                : nullptr);
}

static inline bool valueIsOkayForPortTypeInfo(
    const Value& value,
    const Type portType) {
  // Value type and splitter type are the same, so write as is.
  // Except for COLOR, which always needs clamping via valueCastToPortTypeInfo.
  const Type valueType = value.type();
  return (valueType == portType && portType != Type::COLOR)
      // Value type is a resource, so write it as is.
      || typeIsResource(valueType)
      // NOTE: Unclear why historically, but Paths are passed through as is.
      || valueType == Type::PATH
      // NOTE: Avoid casting PatchIndexPath because our splitter type may be a
      // static Layer which is an Unstructured subtype that has been rewritten
      // as a PatchIndexPath and casting that back to Unstructured will remove
      // any meaning from the value.
      || valueType == Type::PATCH_INDEX_PATH;
}

static inline bool valueContainsUnstructuredResource(const Value& value) {
  return value.type() == Type::UNSTRUCTURED &&
      value.asUnstructuredRefOrCopy().unstructured.type() ==
      Unstructured::Type::RESOURCE_REFERENCE;
}

static inline Value valueCastToPortTypeInfo(
    const Value& value,
    const Type portType,
    const bool portTypeIsResource) {
  if (portTypeIsResource && !valueContainsUnstructuredResource(value)) {
    // Splitter type is a resource, but value type is not convertible, so
    // write default value for resource type.
    return Value::defaultValue(portType);
  } else if (portType == Type::COLOR) {
    return Value(engine::clamp(static_cast<GradientColor>(value), 0., 1.));
  } else {
    // If we get here, then we need to cast the value to the splitter type.
    return value.asType(portType);
  }
}

/// This will modify the loop inplace.
static inline void castLoopToPortTypeInfo(
    Loop& loop,
    const TypeInfo& portTypeInfo) {
  const Type portType = portTypeInfo.type;
  const bool portTypeIsResource = typeIsResource(portType);

  // Check the rest of the loop and cast if not able to keep as is.
  const LoopCount loopCount = loop.size();
  for (LoopIndex loopIndex = 0; loopIndex < loopCount; ++loopIndex) {
    const Value& value = loop.at(loopIndex);
    if (!valueIsOkayForPortTypeInfo(value, portType)) {
      Value castValue =
          valueCastToPortTypeInfo(value, portType, portTypeIsResource);
      castValue.setForcedDirtyOnFrameNumber(value.forcedDirtyOnFrameNumber());
      loop[loopIndex] = std::move(castValue);
    }
  }
}

void EvalPort::writeLoop(
    Loop loop,
    const FrameNumber frameNumber,
    EvaluationObserver* const evaluationObserver,
    const bool skipEqualityCheck) {
  // Force dirty if we are skipping the equality check.
  bool forceDirty = skipEqualityCheck;

  // Make sure that the loop does not exceed the max loop count.
  if (loop.size() > LoopMaxCount) {
    loop.resize(LoopMaxCount);
  }

  // If we want to force all output loops to the type, then do it now.
  if (diamond::engine::preferences::forceTypesOnAllOutputPorts() &&
      !execPort_->isInput()) {
    castLoopToPortTypeInfo(loop, execPort_->typeInfo());
  }

  // Check if any of the values in this loop require us to force dirty for
  // this loop.
  if (!forceDirty) {
    for (const auto& value : loop) {
      if (value.forcedDirtyOnFrameNumber() == frameNumber) {
        forceDirty = true;
        break;
      }
    }
  }

  if (!loop_.has_value() || forceDirty || *loop_ != loop) {
    // First time setting loop or loop has changed, so update.

    // Make sure that the source port is set on the port, if not already.
    if (diamond::flags::trackValueSourcePorts()) {
      const PortID portID = execPort()->identifier();
      for (auto& value : loop) {
        value.setSourcePortIDIfNotSet(portID);
      }
    }

    // Store the new loop value.
    loop_ = std::move(loop);

    // Tell the port and all ports it writes to that the value changed.
    valueChanged(*loop_, frameNumber);
  } else {
    // Loop value to write is unchanged from current loop value.

    if (diamond::flags::trackValueSourcePorts()) {
      // Value may be unchanged, but the source ports may have changed, so set
      // the sources on the old loop to be the sources on the new loop. Likely a
      // no-op most of the time, but unable to tell.
      auto newLoopIt = loop.cbegin();
      for (auto oldLoopIt = loop_->begin();
           oldLoopIt != loop_->end() && newLoopIt != loop.cend();
           oldLoopIt++, newLoopIt++) {
        oldLoopIt->setSourcePortID(newLoopIt->sourcePortID());
      }
    }
  }

  // Handle evaluation observation.
  if (evaluationObserver) {
    evaluationObserver->recordLoopChangeForPortAndDownstreamPorts(this);
  }
}

void EvalPort::resetToDefault(
    const FrameNumber frameNumber,
    EvaluationObserver* const evaluationObserver) {
  if (rawReadsFrom_) {
    // Should not reset to default if this has a connection.
    return;
  } else if (!loop_.has_value()) {
    // Nothing to reset.
    return;
  }

  // Clear the value and note the change.
  loop_ = std::nullopt;
  valueChanged(execPort_->defaultValue(), frameNumber);

  // Handle evaluation observation.
  if (evaluationObserver) {
    evaluationObserver->recordLoopChangeForPortAndDownstreamPorts(this);
  }
}

bool EvalPort::usingDefaultValue(void) const {
  return rawReadsFrom_ == nullptr && !loop_.has_value();
}
} // namespace diamond::engine
