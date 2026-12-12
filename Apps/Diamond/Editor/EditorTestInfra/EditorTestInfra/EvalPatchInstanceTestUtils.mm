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

#import "EvalPatchInstanceTestUtils.h"

#import <Engine/core/builtins.h>

namespace diamond::engine {
std::unique_ptr<EvalBuiltinInstance> createTestEvalBuiltinInstance(const ExecBuiltinInstance *const builtin,
                                                                   const FrameNumber currentFrame)
{
  const auto builtinRegistry = diamond::engine::getSharedBuiltinRegistry();

  return std::make_unique<EvalBuiltinInstance>(builtin->mainExecPatch(),
                                               builtinRegistry->builtin(builtin->builtin()),
                                               nullptr, // no container instance
                                               nullptr, // no container
                                               nullptr, // no static value provider
                                               currentFrame,
                                               nullptr // no run loop
  );
}
}
