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
#include <vector>

namespace diamond::js {
///
/// This class needs to be initialized with a JS expression
/// if it's valid to use as a MathExpression in Origami this class returns the
/// proper script for it.
///
class MathExpressionParser {
 public:
  explicit MathExpressionParser(const std::string& expression);

  /// This method is only used by tests.string
  /// it exposes the core functionality of the JS Math Expression script without
  /// the boilerplate code.
  const std::string& parsedExpression() const;

  // Returns the full script that creates a JS Math Expression patch when the
  // expression is valid, otherwise empty.
  std::string script() const;

  // Returns if the expression was able to be parsed and used as a
  // MathExpression patch.
  bool isValid() const;

  // When the expression is not valid, you can consult a brief description of
  // the error here.
  const std::string& errorDescription() const;

  const std::vector<std::string>& inputNames() const;

  const std::vector<std::string>& outputNames() const;

 private:
  const std::string expression_;
  bool valid_;
  std::string parsedExpression_;
  std::string script_;
  std::string error_;
  std::vector<std::string> inputNames_;
  std::vector<std::string> outputNames_;
};
} // namespace diamond::js
