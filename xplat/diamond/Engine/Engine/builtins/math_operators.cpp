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

#include "math_operators.h"

#include <diamond/foundation/builtin_to_prototype.h>

namespace diamond::engine {
const Array<std::string>& operatorReplaceables(
    const OperatorReplaceableType replaceableType) {
  switch (replaceableType) {
    case OperatorReplaceableType::None: {
      static Array<std::string> noReplaceables = {};
      return noReplaceables;
    }

    case OperatorReplaceableType::Math: {
      static Array<std::string> mathReplaceables = {
          builtinToPrototype(Builtin::ADDITION),
          builtinToPrototype(Builtin::SUBTRACTION),
          builtinToPrototype(Builtin::MULTIPLICATION),
          builtinToPrototype(Builtin::DIVISION),
          builtinToPrototype(Builtin::MODULO),
          builtinToPrototype(Builtin::POWER),
          builtinToPrototype(Builtin::MAXIMUM),
          builtinToPrototype(Builtin::MINIMUM),
      };
      return mathReplaceables;
    }

    case OperatorReplaceableType::Compare: {
      static Array<std::string> compareReplaceables = {
          builtinToPrototype(Builtin::COMPARE_EQ),
          builtinToPrototype(Builtin::COMPARE_GT),
          builtinToPrototype(Builtin::COMPARE_GTEQ),
          builtinToPrototype(Builtin::COMPARE_LT),
          builtinToPrototype(Builtin::COMPARE_LTEQ),
      };
      return compareReplaceables;
    }

    case OperatorReplaceableType::Logic: {
      static Array<std::string> logicReplaceables = {
          builtinToPrototype(Builtin::AND),
          builtinToPrototype(Builtin::OR),
      };
      return logicReplaceables;
    }
  }
}
} // namespace diamond::engine
