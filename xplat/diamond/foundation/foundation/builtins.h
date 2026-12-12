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

#include <diamond/foundation/builtins_generated.h>

namespace diamond::engine {
// Looking to add more builtins? Please do it on builtins.fbs

inline bool isLayerBuiltin(Builtin builtin) {
  return (builtin >= Builtin::LAYER && builtin < Builtin::LAYER_END) ||
      (builtin >= Builtin::VIEW_3D_LAYER && builtin < Builtin::LAYER_3D_END);
}

inline bool isJavascriptBuiltin(Builtin builtin) {
  return (
      builtin == Builtin::JAVASCRIPT ||
      builtin == Builtin::JAVASCRIPT_EXPRESSION);
}
} // namespace diamond::engine
