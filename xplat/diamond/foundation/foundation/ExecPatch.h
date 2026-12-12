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

#include <diamond/foundation/ExecPatchEvaluationPriority.h>
#include <diamond/foundation/ExecPort.h>
#include <diamond/foundation/array.h>
#include <diamond/foundation/builtins_generated.h>
#include <diamond/foundation/graph.h>
#include <diamond/foundation/patch_kind_generated.h>
#include <diamond/foundation/type_info.h>
#include <folly/FBVector.h>

namespace diamond::engine {
struct ExecPort;
struct ModelLayer;
struct TypeInfo;

/**
 * See comments in ExecComposition and ExecPatchContainer to read about
 * ExecPatch.
 *
 * tldr; This is the "compiled" version of a patch, optimized to execute. It is
 * shared among all evaluators and doesn't change each frame (only changing when
 * the Editor mutates the composition). If you are looking for the runtime
 * state, check out the Eval* classes, which contain the state that changes from
 * frame to frame.
 */
struct ExecPatch {
#if DEBUG
  Patch debugPatch;
#endif
  PatchID identifier = 0;
  Builtin builtin = Builtin::DO_NOTHING;
  PatchKind kind = PatchKind::UNKNOWN;
  bool variableInputCount = false;
  bool variableOutputCount = false;
  /// Whether the loop behaviors on ports are respected or ignored. Legacy
  /// components that should not support looping evaluation should not use the
  /// loop behaviors.
  bool usesInputLoopBehaviors = false;
  /// Whether the patch is loopable. True for all builtins, but only true for
  /// components with an input with the loop behavior of PortBehavior::InputAny.
  bool isLoopable = false;

 private:
  /// These are stored in shared_ptrs to avoid deep copies when the ExecPatch is
  /// copied. It has been this way for a long time and probably needs some
  /// investigation.
  std::shared_ptr<folly::fbvector<ExecPort>> inputs_ = {};
  std::shared_ptr<folly::fbvector<ExecPort>> outputs_ = {};
  std::shared_ptr<folly::fbvector<ExecPatch>> subpatches_ = {};

  TypeInfo typeInfo_ = {};

 public:
  std::shared_ptr<ModelLayer> layerHierarchy = nullptr;

  /// The order of the patch in its container. Zero is invalid, 1 is first and
  /// onwards.
  ExecPatchEvaluationPriority evaluationPriority = {};

  /// Returns the inputs for this patch.
  [[nodiscard]] folly::fbvector<ExecPort>& inputs(void);
  [[nodiscard]] const folly::fbvector<ExecPort>& inputs(void) const;

  /// Returns the outputs for this patch.
  [[nodiscard]] folly::fbvector<ExecPort>& outputs(void);
  [[nodiscard]] const folly::fbvector<ExecPort>& outputs(void) const;

  /// Returns the subpatches for this patch.
  [[nodiscard]] folly::fbvector<ExecPatch>& subpatches(void);
  [[nodiscard]] const folly::fbvector<ExecPatch>& subpatches(void) const;

  /// Returns the type info for this patch.
  [[nodiscard]] const TypeInfo& typeInfo(void) const;

  ExecPatch() = default;
  explicit ExecPatch(const Patch& rhs);
};
} // namespace diamond::engine
