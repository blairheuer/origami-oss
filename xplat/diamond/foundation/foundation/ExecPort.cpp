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

#include "ExecPort.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/PatchKindUtils.h>
#include <diamond/utils/dflags.h>

namespace diamond::engine {
inline static PortLoopBehavior validatedPortLoopBehavior(
    const bool isInput,
    const PatchKind patchKind,
    const PortLoopBehavior portLoopBehavior) {
  if (isInput) {
    if (patchKindIsComponent(patchKind)) {
      // Components should loop if explicitly set to InputLoop, otherwise use
      // default of InputPassthrough.
      if (portLoopBehavior == PortLoopBehavior::InputLoop) {
        return PortLoopBehavior::InputLoop;
      } else {
        return PortLoopBehavior::InputPassthrough;
      }
    } else {
      // Builtins should passthrough if explicitly set to InputPassthrough,
      // otherwise use default of InputLoop.
      if (portLoopBehavior == PortLoopBehavior::InputPassthrough) {
        return PortLoopBehavior::InputPassthrough;
      } else {
        return PortLoopBehavior::InputLoop;
      }
    }
  } else {
    // All outputs currently do the append behavior regardless of setting.
    return PortLoopBehavior::OutputAppend;
  }
}

inline static TypeInfo typeInfoForPortID(
    const TypeInfo& originalTypeInfo,
    const PortID portID) {
  // Return as is if not tracking source ports.
  if (!diamond::flags::trackValueSourcePorts()) {
    return originalTypeInfo;
  }

  // Set SourcePortID on optional type info values if present.
  TypeInfo typeInfo = originalTypeInfo;
  if (typeInfo.minimumValue.has_value()) {
    typeInfo.minimumValue->setSourcePortIDIfNotSet(portID);
  }
  if (typeInfo.maximumValue.has_value()) {
    typeInfo.maximumValue->setSourcePortIDIfNotSet(portID);
  }
  if (typeInfo.autoSentinelValue) {
    typeInfo.autoSentinelValue->setSourcePortIDIfNotSet(portID);
  }
  return typeInfo;
}

ExecPort::ExecPort(
    const Port& p,
    const bool isInput,
    const PatchKind patchKind,
    const PatchID patchID,
    const bool patchUsesInputLoopBehaviors)
    :
#if DEBUG
      debugPort(p),
#endif
      identifier_(p.identifier),
      tag_(p.tag),
      isVariant_(p.isVariant()),
      isInput_(isInput),
      typeInfo_(typeInfoForPortID(p.typeInfo, p.identifier)),
      defaultValue_(convertValueToLoop(p.defaultValue, p.identifier)),
      patchID_(patchID),
      virtualPortID_(p.virtualPortID),
      loopBehavior_(
          validatedPortLoopBehavior(isInput_, patchKind, p.loopBehavior)),
      patchUsesInputLoopBehaviors_(patchUsesInputLoopBehaviors) {
}

bool ExecPort::operator==(const ExecPort& other) const {
  return identifier_ == other.identifier_ && tag_ == other.tag_ &&
      isVariant_ == other.isVariant_ && isInput_ == other.isInput_ &&
      isDelayed_ == other.isDelayed_ && typeInfo_ == other.typeInfo_ &&
      defaultValue_ == other.defaultValue_ &&
      loopBehavior_ == other.loopBehavior_;
}

PortID ExecPort::identifier(void) const {
  return identifier_;
}

PortTag ExecPort::tag(void) const {
  return tag_;
}

bool ExecPort::isVariant(void) const {
  return isVariant_;
}

bool ExecPort::isInput(void) const {
  return isInput_;
}

const TypeInfo& ExecPort::typeInfo(void) const {
  return typeInfo_;
}

const Loop& ExecPort::defaultValue(void) const {
  return defaultValue_;
}

PatchID ExecPort::patchID(void) const {
  return patchID_;
}

PortID ExecPort::virtualPortID(void) const {
  return virtualPortID_;
}

void ExecPort::markAsDelayed(void) {
  isDelayed_ = true;
}

bool ExecPort::hasStaticValue(void) const {
  return isInput_ && rawReadsFrom_ == nullptr && !isDelayed_ &&
      !isHandledByVirtualSublayer();
}

bool ExecPort::isLayerValuePort(void) const {
  return typeInfo_.type == Type::UNSTRUCTURED &&
      typeInfo_.subtype == to_underlying(SubtypeUnstructured::LayerID);
}

PortLoopBehavior ExecPort::loopBehavior(void) const {
  return loopBehavior_;
}

bool ExecPort::usesInputLoopBehavior(void) const {
  // Only inputs can loop patches.
  return isInput_
      // If the patch that this port belongs to does not use input loop
      // behaviors, then it should loop the patch regardless of the specified
      // loop behavior here. Otherwise, it should only loop the patch if the
      // loop behavior is to loop it.
      && (!patchUsesInputLoopBehaviors_ ||
          loopBehavior_ == PortLoopBehavior::InputLoop);
}

bool ExecPort::doesLoopPatch(void) const {
  // Only ports that use the input loop behavior can loop the pathc.
  return usesInputLoopBehavior()
      // If the port is handled by a virtual sublayer, then we do not want to
      // consider it for looping because the loop set on this by the virtual
      // sublayer will be looped based on the loop count of this patch, so if
      // this were to affect the loop count of the patch, we would have a cycle
      // that prevents the loop count of the patch from ever decreasing.
      && !isHandledByVirtualSublayer();
}

void ExecPort::setRawReadsFrom(ExecPort* readsFrom) {
  rawReadsFrom_ = readsFrom;
  readsFromID_ = readsFrom ? readsFrom->identifier() : IDInvalid;
}

ExecPort* ExecPort::rawReadsFrom(void) const {
  return rawReadsFrom_;
}

PortID ExecPort::readsFromID(void) const {
  return readsFromID_;
}

const ExecPort* ExecPort::sourcePort(void) const {
  return rawReadsFrom_ ?: this;
}

const folly::fbvector<ExecPort*>& ExecPort::writesTo(void) const {
  return writesTo_;
}

void ExecPort::addWritesToPort(ExecPort* p) {
  writesTo_.push_back(p);
}

void ExecPort::setWritesToPorts(const folly::fbvector<ExecPort*>& writesTo) {
  writesTo_ = writesTo;
}

bool ExecPort::isHandledByVirtualSublayer(void) const {
  return virtualPortID_ != IDInvalid;
}
} // namespace diamond::engine
