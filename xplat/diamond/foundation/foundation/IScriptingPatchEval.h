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

#include <string>

#include <diamond/foundation/Loop.h>
#include <diamond/foundation/Resource.h>
#include <diamond/foundation/log_generated.h>
#include <diamond/foundation/type_info.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/value.h>

namespace diamond::engine {
/*
 TODO:
 IScriptingPatchEval is a temporary Interface needed to keep all the
 JS/Scripting functionality off the Engine and better encapsulated in its own
 library It is a temporary measure because we just need to pull
 IPatchEvaluationContext out of the Engine. Currently we cannot do that because
 its dependencies. But the only one hard to break is actually the old JS Code.
 Once we remove the old Apple JS code please remove this Interface.
*/

/**
 Interface that classes can conform to to provide the basic needs to communicate
 between Scripting Environment and Patch Evaluation. Because of that most of the
 methods are related to ports read/write or query.
 */
struct IScriptingPatchEval {
 public:
  virtual PatchIndexPath patchIndexPathAtLoopIndex(
      const LoopIndex loopIndex) const = 0;

  virtual bool isDirtyAtLoopIndex(const PortTag tag, const LoopIndex loopIndex)
      const = 0;

  virtual bool inputExistsWithTag(PortTag tag) const = 0;

  virtual bool outputExistsWithTag(PortTag tag) const = 0;

  virtual size_t outputCount(void) const = 0;

  virtual PortTag outputTagAtIndex(const size_t index) const = 0;

  virtual const TypeInfo& inputTypeInfo(PortTag tag) const = 0;

  virtual const TypeInfo& outputTypeInfo(PortTag tag) const = 0;

  virtual void writeLoop(const PortTag tag, Loop loop) = 0;

  virtual const Loop& readLoop(PortTag tag) const = 0;

  virtual const Loop& readOutputLoop(const PortTag tag) const = 0;

  virtual Loop copyOutputLoop(const PortTag tag, const LoopCount loopCount)
      const = 0;

  virtual void consoleLog(const std::string& message, const LogType type) = 0;

  virtual void consoleLogMessages(
      const std::vector<WireConsoleMessage>& logs) = 0;

  virtual const std::shared_ptr<const Resource>& getResource(
      const ID resourceID) const = 0;

  virtual bool ensureDataInMemoryForResourceFile(
      const std::shared_ptr<ResourceFile>& file) const = 0;

  virtual Value addResource(
      const std::shared_ptr<const Resource>& resource,
      const ID identifier = IDInvalid) = 0;

  virtual FrameNumber frameNumber(void) const = 0;

  virtual ~IScriptingPatchEval() = default;
};
} // namespace diamond::engine
