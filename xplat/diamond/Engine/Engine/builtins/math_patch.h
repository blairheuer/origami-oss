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

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/graph.h>
#include <diamond/foundation/value.h>
#include "prototype.h"

namespace diamond::engine {
template <class operand_t, class Operation>
Loop evaluateMultiInputWithAccumulator(const IPatchEvaluationContext& ctx) {
  const FrameNumber frameNumber = ctx.frameNumber();

  Operation operation_;
  using result_t = typename Operation::template result_type<operand_t>;

  const size_t loopCount = ctx.loopCount();
  std::vector<result_t> accumulator;
  accumulator.resize(loopCount); // Will we fill all of these

  std::vector<FrameNumber> forcedDirtyOnFrameNumbers;
  forcedDirtyOnFrameNumbers.resize(loopCount, 0);

  // Start with the first and second input values
  {
    const Loop& firstLoop = ctx.readLoopInputAtIndex(0);
    const Loop& secondLoop = ctx.readLoopInputAtIndex(1);
    for (size_t loopIdx = 0; loopIdx < loopCount; ++loopIdx) {
      const Value& firstValue = valueAtLoopIndex(firstLoop, loopIdx);
      const Value& secondValue = valueAtLoopIndex(secondLoop, loopIdx);
      if (firstValue.forcedDirtyOnFrameNumber() == frameNumber ||
          secondValue.forcedDirtyOnFrameNumber() == frameNumber) {
        forcedDirtyOnFrameNumbers[loopIdx] = frameNumber;
      }
      const operand_t first = firstValue;
      const operand_t second = secondValue;
      accumulator[loopIdx] = killNaNs(operation_(first, second));
    }
  }

  // Then do operation_() on the subsequent ones
  const size_t inputCount = ctx.inputCount();
  for (size_t inputIdx = 2; inputIdx < inputCount; ++inputIdx) {
    // Get the loop for this port
    const Loop& nextLoop = ctx.readLoopInputAtIndex(inputIdx);
    // Apply the builtin function for each value
    for (size_t loopIdx = 0; loopIdx < loopCount; ++loopIdx) {
      const Value& nextValue = valueAtLoopIndex(nextLoop, loopIdx);
      if (nextValue.forcedDirtyOnFrameNumber() == frameNumber) {
        forcedDirtyOnFrameNumbers[loopIdx] = frameNumber;
      }
      const operand_t next = nextValue;
      accumulator[loopIdx] = killNaNs(operation_(accumulator[loopIdx], next));
    }
  }

  // Map the result into a Loop of Values.
  Loop resultLoop;
  resultLoop.reserve(loopCount);
  for (size_t outputIdx = 0; outputIdx < loopCount; ++outputIdx) {
    Value result = Value(accumulator.at(outputIdx));
    if (const FrameNumber forcedDirtyOnFrameNumber =
            forcedDirtyOnFrameNumbers[outputIdx]) {
      result.setForcedDirtyOnFrameNumber(forcedDirtyOnFrameNumber);
    }
    resultLoop.emplace_back(std::move(result));
  }
  return resultLoop;
};

template <class operand_t, class Operation>
Loop evaluateEquals(const IPatchEvaluationContext& ctx) {
  Operation operation_;

  const size_t loopCount = ctx.loopCount();
  std::vector<bool> accumulator;
  accumulator.resize(loopCount); // Will we fill all of these

  // Start with the first and second input values
  {
    const Loop& first = ctx.readLoopInputAtIndex(0);
    const Loop& second = ctx.readLoopInputAtIndex(1);
    for (size_t loopIdx = 0; loopIdx < loopCount; ++loopIdx) {
      const operand_t firstValue = operand_t(valueAtLoopIndex(first, loopIdx));
      const operand_t secondValue =
          operand_t(valueAtLoopIndex(second, loopIdx));
      accumulator[loopIdx] = operation_(firstValue, secondValue);
    }
  }

  // Then do operation_() on the subsequent ones
  const size_t inputCount = ctx.inputCount();
  for (size_t inputIdx = 2; inputIdx < inputCount; ++inputIdx) {
    const Loop& previous = ctx.readLoopInputAtIndex(inputIdx - 1);
    const Loop& current = ctx.readLoopInputAtIndex(inputIdx);
    for (size_t loopIdx = 0; loopIdx < loopCount; ++loopIdx) {
      // Skip if already false
      if (accumulator.at(loopIdx)) {
        const operand_t previousValue =
            operand_t(valueAtLoopIndex(previous, loopIdx));
        const operand_t currentValue =
            operand_t(valueAtLoopIndex(current, loopIdx));
        accumulator[loopIdx] = operation_(previousValue, currentValue);
      }
    }
  }

  // Map the result into a Loop of Values.
  Loop result;
  result.reserve(loopCount);
  for (size_t outputIdx = 0; outputIdx < loopCount; ++outputIdx) {
    result.emplace_back(Value(accumulator.at(outputIdx)));
  }
  return result;
};

// Use a template here because the math patches are all pretty much the same
template <class Operation>
class MathPatch : public PatchMultiPrototype<MathPatch<Operation>> {
 public:
  MathPatch(const Builtin builtin, const char* name)
      : builtin_(builtin),
        name_(name),
        category_(kEditorDataLibraryInfoCategoryMath) {}

  MathPatch(
      const Builtin builtin,
      const char* name,
      const std::vector<std::string>& aliases)
      : builtin_(builtin),
        name_(name),
        aliases_(aliases),
        category_(kEditorDataLibraryInfoCategoryMath) {}

  MathPatch(
      const Builtin builtin,
      const char* name,
      const std::vector<std::string>& aliases,
      const std::vector<std::string>& hotkeys)
      : builtin_(builtin),
        name_(name),
        aliases_(aliases),
        hotkeys_(hotkeys),
        category_(kEditorDataLibraryInfoCategoryMath) {}

  MathPatch(
      const Builtin builtin,
      const char* name,
      const std::vector<std::string>& aliases,
      const std::vector<std::string>& hotkeys,
      const std::vector<std::string>& tags)
      : builtin_(builtin),
        name_(name),
        aliases_(aliases),
        hotkeys_(hotkeys),
        tags_(tags),
        category_(kEditorDataLibraryInfoCategoryMath) {}

  MathPatch(
      const Builtin builtin,
      const char* name,
      const std::vector<std::string>& aliases,
      const std::vector<std::string>& hotkeys,
      const std::vector<std::string>& tags,
      const std::string& category)
      : builtin_(builtin),
        name_(name),
        aliases_(aliases),
        hotkeys_(hotkeys),
        tags_(tags),
        category_(category) {}

  template <enum Type T, Subtype S = 0>
  using supports = typename Operation::template supports<T, S>;

  enum Ports : PortTag {
    RESULT = 1,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    ctx.writeLoop(
        RESULT,
        evaluateMultiInputWithAccumulator<typename CppType<T>::type, Operation>(
            ctx));
  };

  // At compile time, we decide if the Operation supports this this operand type
  // enable_if essentially nerfs the whole declaration if the condition isn't
  // met.
  template <enum Type T, Subtype S = 0>
  typename std::enable_if<supports<T, S>::value, std::optional<Patch>>::type
  prototypeByType() const {
    Operation operation_;
    using operand_cpp_type = typename CppType<T>::type;
    using result_t = typename Operation::template result_type<operand_cpp_type>;
    operand_cpp_type defaultOperand = operand_cpp_type();
    result_t defaultResult =
        killNaNs(operation_(defaultOperand, defaultOperand));
    return PatchPrototype::binary_prototype(
        builtin_,
        name_,
        Ports::RESULT,
        Value(defaultResult),
        T,
        S,
        DiamondType<result_t>(),
        operatorReplaceables(operation_.replaceableType),
        aliases_,
        hotkeys_,
        tags_,
        category_);
  }

  template <enum Type T, Subtype S = 0>
  typename std::enable_if<!supports<T, S>::value, std::optional<Patch>>::type
  prototypeByType() const {
    return std::nullopt;
  }

 private:
  const Builtin builtin_;
  const char* name_;
  const std::vector<std::string> aliases_;
  const std::vector<std::string> hotkeys_;
  const std::vector<std::string> tags_;
  const std::string category_;
};

template <class Operation>
class ComparePatch final : public PatchMultiPrototype<ComparePatch<Operation>> {
 public:
  ComparePatch(const Builtin builtin, const char* name)
      : builtin_(builtin), name_(name) {}

  ComparePatch(
      const Builtin builtin,
      const char* name,
      const std::vector<std::string>& aliases)
      : builtin_(builtin), name_(name), aliases_(aliases) {}

  ComparePatch(
      const Builtin builtin,
      const char* name,
      const std::vector<std::string>& aliases,
      const std::vector<std::string>& hotkeys)
      : builtin_(builtin), name_(name), aliases_(aliases), hotkeys_(hotkeys) {}

  ComparePatch(
      const Builtin builtin,
      const char* name,
      const std::vector<std::string>& aliases,
      const std::vector<std::string>& hotkeys,
      const std::vector<std::string>& tags)
      : builtin_(builtin),
        name_(name),
        aliases_(aliases),
        hotkeys_(hotkeys),
        tags_(tags) {}

  template <enum Type T, Subtype S = 0>
  using supports = typename Operation::template supports<T, S>;

  enum Ports : PortTag {
    RESULT = 1,
  };

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    ctx.writeLoop(
        RESULT, evaluateEquals<typename CppType<T>::type, Operation>(ctx));
  };

  // At compile time, we decide if the Operation supports this this operand type
  // enable_if essentially nerfs the whole declaration if the condition isn't
  // met.
  template <enum Type T, Subtype S = 0>
  typename std::enable_if<supports<T, S>::value, std::optional<Patch>>::type
  prototypeByType() const {
    Operation operation_;
    using operand_cpp_type = typename CppType<T>::type;
    using result_t = typename Operation::template result_type<operand_cpp_type>;
    operand_cpp_type defaultOperand = operand_cpp_type();
    result_t defaultResult =
        killNaNs(operation_(defaultOperand, defaultOperand));
    return PatchPrototype::binary_prototype(
        builtin_,
        name_,
        Ports::RESULT,
        Value(defaultResult),
        T,
        S,
        DiamondType<result_t>(),
        operatorReplaceables(operation_.replaceableType),
        aliases_,
        hotkeys_,
        tags_,
        kEditorDataLibraryInfoCategoryLogic);
  }

  template <enum Type T, Subtype S = 0>
  typename std::enable_if<!supports<T, S>::value, std::optional<Patch>>::type
  prototypeByType() const {
    return std::nullopt;
  }

 private:
  const Builtin builtin_;
  const char* name_;
  const std::vector<std::string> aliases_;
  const std::vector<std::string> hotkeys_;
  const std::vector<std::string> tags_;
};

// Use a template here because the math patches are all pretty much the same
template <class Operation>
class MathPatchUnary : public PatchMultiPrototype<MathPatchUnary<Operation>> {
 public:
  MathPatchUnary(const Builtin builtin, const char* name)
      : builtin_(builtin),
        name_(name),
        category_(kEditorDataLibraryInfoCategoryMath) {};
  MathPatchUnary(
      const Builtin builtin,
      const char* name,
      const std::vector<std::string>& aliases)
      : builtin_(builtin),
        name_(name),
        aliases_(aliases),
        category_(kEditorDataLibraryInfoCategoryMath) {}

  MathPatchUnary(
      const Builtin builtin,
      const char* name,
      const std::vector<std::string>& aliases,
      const std::vector<std::string>& hotkeys)
      : builtin_(builtin),
        name_(name),
        aliases_(aliases),
        hotkeys_(hotkeys),
        category_(kEditorDataLibraryInfoCategoryMath) {}

  MathPatchUnary(
      const Builtin builtin,
      const char* name,
      const std::vector<std::string>& aliases,
      const std::vector<std::string>& hotkeys,
      const std::vector<std::string>& tags)
      : builtin_(builtin),
        name_(name),
        aliases_(aliases),
        hotkeys_(hotkeys),
        tags_(tags),
        category_(kEditorDataLibraryInfoCategoryMath) {}

  MathPatchUnary(
      const Builtin builtin,
      const char* name,
      const std::vector<std::string>& aliases,
      const std::vector<std::string>& hotkeys,
      const std::vector<std::string>& tags,
      const std::string category)
      : builtin_(builtin),
        name_(name),
        aliases_(aliases),
        hotkeys_(hotkeys),
        tags_(tags),
        category_(category) {}

  template <enum Type T, Subtype S = 0>
  using supports = typename Operation::template supports<T, S>;

  enum Ports : PortTag {
    RESULT = 1,
  };

  template <enum Type T, Subtype S = 0>
  typename std::enable_if<supports<T, S>::value, std::optional<Patch>>::type
  prototypeByType() const {
    Operation operation_;
    using operand_cpp_type = typename CppType<T>::type;
    using result_t = typename Operation::template result_type<operand_cpp_type>;
    operand_cpp_type defaultOperand = operand_cpp_type();
    result_t defaultResult = operation_(defaultOperand);
    return PatchPrototype::unary_prototype(
        builtin_,
        name_,
        Ports::RESULT,
        Value(defaultResult),
        T,
        S,
        DiamondType<result_t>(),
        aliases_,
        hotkeys_,
        tags_,
        category_);
  }

  template <enum Type T, Subtype S = 0>
  typename std::enable_if<!supports<T, S>::value, std::optional<Patch>>::type
  prototypeByType() const {
    return std::nullopt;
  }

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const {
    using operand_cpp_t = typename CppType<T>::type;
    Operation operation_;

    // Grab the input and get the loop count.
    const Loop& input = ctx.readLoopInputAtIndex(0);
    const size_t loopCount = input.size();

    // Size the result loop to the loop count.
    Loop result;
    result.resize(loopCount); // We will fill all of these

    // Perform the operation on each item in the loop.
    for (size_t loopIdx = 0; loopIdx < loopCount; ++loopIdx) {
      const operand_cpp_t operand = valueAtLoopIndex(input, loopIdx);
      result[loopIdx] = Value(operation_(operand));
    }
    ctx.writeLoop(RESULT, result);
  };

 private:
  const Builtin builtin_;
  const char* name_;
  const std::vector<std::string> aliases_;
  const std::vector<std::string> hotkeys_;
  const std::vector<std::string> tags_;
  const std::string category_;
};
} // namespace diamond::engine
