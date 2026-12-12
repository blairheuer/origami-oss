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

#include "structure_patches.h"

#include <sstream>

#include <diamond/foundation/subtypes.h>

namespace diamond::engine {
void ArrayCountPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue = ctx.readLoop(Ports::ARRAY);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (const auto& value : inputLoopValue) {
    const auto uu = value.asUnstructuredRefOrCopy();
    const Unstructured& un = uu.unstructured;
    switch (un.type()) {
      case Unstructured::Type::MAP:
        outputLoop.emplace_back((Integer)un.asMap().size());
        break;

      case Unstructured::Type::ARRAY:
        outputLoop.emplace_back((Integer)un.asArray().size());
        break;

      case Unstructured::Type::UNDEFINED:
      case Unstructured::Type::FLOAT:
      case Unstructured::Type::INTEGER:
      case Unstructured::Type::ID:
      case Unstructured::Type::STRING:
      default:
        outputLoop.emplace_back((Integer)0);
        break;
    }
  }

  ctx.writeLoop(Ports::RESULT, std::move(outputLoop));
}

Patch ArrayCountPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::ARRAY_COUNT,
      .name = "Array Count",
      .prototype = "builtin.structure.count",
      .inputs =
          {
              Port{
                  .name = "Array",
                  .tag = Ports::ARRAY,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(Unstructured::Array()),
              },
          },
      .outputs =
          {
              Port{
                  .tag = Ports::RESULT,
                  .typeInfo = {Type::INTEGER},
                  .defaultValue = 0,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases = {"Length"},
                      .category = kEditorDataLibraryInfoCategoryData,
                  },
          },
  };
};

void ArrayAppendPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopArray = ctx.readLoop(Ports::ARRAY);
  const Loop& inputLoopItem = ctx.readLoop(Ports::ITEM);
  const Loop& inputLoopAppend = ctx.readLoop(Ports::APPEND);

  Loop outputLoop = ctx.copyOutputLoop(Ports::RESULT, inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    // Only run if ARRAY input dirty or APPEND input pulsed.
    if (!ctx.isDirtyAtLoopIndex(Ports::ARRAY, loopIndex) &&
        !(ctx.isDirtyAtLoopIndex(Ports::APPEND, loopIndex) &&
          valueAtLoopIndex(inputLoopAppend, loopIndex))) {
      continue;
    }

    const Value& value = valueAtLoopIndex(inputLoopArray, loopIndex);
    const auto uu = value.asUnstructuredRefOrCopy();
    const Unstructured& un = uu.unstructured;

    const bool shouldAppend = valueAtLoopIndex(inputLoopAppend, loopIndex);
    if (shouldAppend) {
      // If appending, copy array and add item.
      const Value& itemToAppend = valueAtLoopIndex(inputLoopItem, loopIndex);

      Unstructured::Array array = un.asArray();
      array.emplace_back(itemToAppend);
      outputLoop[loopIndex] = Value(Unstructured(std::move(array)));
    } else {
      // If not appending, just write the array as is, note that
      // it may have been converted, so do not just pass value.
      outputLoop[loopIndex] = Value(un.asArray());
    }
  }

  ctx.writeLoop(Ports::RESULT, std::move(outputLoop));
}

Patch ArrayAppendPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::ARRAY_APPEND,
      .name = "Array Append",
      .prototype = "builtin.structure.array.append",
      .inputs =
          {
              Port{
                  .name = "Array",
                  .tag = Ports::ARRAY,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(Unstructured::Array()),
              },
              Port{
                  .name = "Item",
                  .tag = Ports::ITEM,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(Unstructured::empty()),
              },
              Port{
                  .name = "Append",
                  .tag = Ports::APPEND,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = Value(false),
              },
          },
      .outputs =
          {
              Port{
                  .tag = Ports::RESULT,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(Unstructured::Array())},
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryData,
                  },
          },
  };
}

void ArrayReversePatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue = ctx.readLoop(Ports::ARRAY);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (const auto& value : inputLoopValue) {
    const auto uu = value.asUnstructuredRefOrCopy();
    const Unstructured::Array& array = uu.unstructured.asArray();

    Unstructured::Array result = Unstructured::Array();
    result.reserve(array.size());
    for (auto it = array.crbegin(); it != array.crend(); ++it) {
      result.push_back(*it);
    }

    outputLoop.emplace_back(Unstructured(std::move(result)));
  }

  ctx.writeLoop(Ports::RESULT, std::move(outputLoop));
}

Patch ArrayReversePatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::ARRAY_REVERSE,
      .name = "Array Reverse",
      .prototype = "builtin.structure.array.reverse",
      .inputs =
          {
              Port{
                  .name = "Array",
                  .tag = Ports::ARRAY,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(Unstructured::Array()),
              },
          },
      .outputs =
          {
              Port{
                  .tag = Ports::RESULT,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(Unstructured::Array())},
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryData,
                  },
          },
  };
}

void GetKeysPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue = ctx.readLoop(Ports::MAP);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (const auto& value : inputLoopValue) {
    const auto uu = value.asUnstructuredRefOrCopy();
    const Unstructured::Map& map = uu.unstructured.asMap();

    Unstructured::Array keys = Unstructured::Array();
    keys.reserve(map.size());
    for (const auto& it : map) {
      keys.emplace_back(it.first);
    }

    outputLoop.emplace_back(Unstructured(std::move(keys)));
  }

  ctx.writeLoop(Ports::RESULT, std::move(outputLoop));
}

Patch GetKeysPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::GET_KEYS,
      .name = "Get Keys",
      .prototype = "builtin.structure.array.keys",
      .inputs =
          {
              Port{
                  .name = "Object",
                  .tag = Ports::MAP,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(Unstructured::emptyMap()),
              },
          },
      .outputs =
          {
              Port{
                  .tag = Ports::RESULT,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(Unstructured::emptyArray())},
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryData,
                  },
          },
  };
}

void ArraySortPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue = ctx.readLoop(Ports::ARRAY);
  const Loop& inputLoopAscending = ctx.readLoop(Ports::ASCENDING);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const auto& value = valueAtLoopIndex(inputLoopValue, loopIndex);
    const bool ascending = valueAtLoopIndex(inputLoopAscending, loopIndex);

    const auto uu = value.asUnstructuredRefOrCopy();
    Unstructured::Array array = uu.unstructured.asArray(); // Copy
    if (ascending) {
      std::sort(array.begin(), array.end()); // normal sort
    } else {
      std::sort(array.rbegin(), array.rend()); // reverse sort
    }
    outputLoop.emplace_back(Unstructured(std::move(array)));
  }

  ctx.writeLoop(Ports::RESULT, std::move(outputLoop));
}

Patch ArraySortPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::ARRAY_SORT,
      .name = "Array Sort",
      .prototype = "builtin.structure.array.sort",
      .inputs =
          {
              Port{
                  .name = "Array",
                  .tag = Ports::ARRAY,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(Unstructured::Array()),
              },
              Port{
                  .name = "Ascending",
                  .tag = Ports::ASCENDING,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = true,
              },
          },
      .outputs =
          {
              Port{
                  .tag = Ports::RESULT,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(Unstructured::emptyArray())},
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryData,
                  },
          },
  };
}

void ArrayJoin::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const size_t inputCount = ctx.inputCount();

  // Build an Array for each loop by going through each input port and
  // appending the value at that loop index to the corresponding Array.
  std::vector<Unstructured::Array> arrays;
  arrays.resize(inputLoopCount);

  for (size_t idx = 0; idx < inputCount; ++idx) {
    const Loop& inputLoop = ctx.readLoopInputAtIndex(idx);
    for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
      const Value& value = valueAtLoopIndex(inputLoop, loopIndex);
      const auto uu = value.asUnstructuredRefOrCopy();
      const Unstructured::Array& array = uu.unstructured.asArray();
      auto& result = arrays.at(loopIndex);
      result.insert(result.end(), array.cbegin(), array.cend());
    }
  }

  // Transform all the Arrays into the final Value in the output loop.
  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  std::transform(
      arrays.begin(),
      arrays.end(),
      std::back_inserter(outputLoop),
      [](Unstructured::Array& array) -> Value { return Unstructured(array); });

  ctx.writeLoop(Ports::RESULT, std::move(outputLoop));
}

Patch ArrayJoin::prototypePatch() const {
  Port arrayInput = Port{
      .typeInfo = {Type::UNSTRUCTURED},
      .defaultValue = Value(Unstructured::Array()),
  };

  return Patch{
      .builtin = Builtin::ARRAY_JOIN,
      .name = "Array Join",
      .inputs =
          {
              arrayInput,
              arrayInput,
          },
      .outputs =
          {
              Port{
                  .tag = Ports::RESULT,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(Unstructured::Array())},
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryData,
                  },
              .variableInputCount = {2, kVariablePortCountMaxDefault},
          },
  };
}

void ObjectJoin::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const size_t inputCount = ctx.inputCount();

  // Build an Map for each loop by going through each input port and
  // appending the value at that loop index to the corresponding Map.
  std::vector<Unstructured::Map> maps;
  maps.resize(inputLoopCount);

  for (size_t idx = 0; idx < inputCount; ++idx) {
    const Loop& inputLoop = ctx.readLoopInputAtIndex(idx);
    for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
      const Value& value = valueAtLoopIndex(inputLoop, loopIndex);
      const auto uu = value.asUnstructuredRefOrCopy();
      const Unstructured::Map& map = uu.unstructured.asMap();
      auto& result = maps.at(loopIndex);
      for (const auto& [mapKey, mapValue] : map) {
        result[mapKey] = mapValue;
      }
    }
  }

  // Transform all the Arrays into the final Value in the output loop.
  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  std::transform(
      maps.begin(),
      maps.end(),
      std::back_inserter(outputLoop),
      [](Unstructured::Map& map) -> Value { return Unstructured(map); });

  ctx.writeLoop(Ports::RESULT, std::move(outputLoop));
}

Patch ObjectJoin::prototypePatch() const {
  Value emptyMapValue = Value(Unstructured::emptyMap());

  Port mapInput = Port{
      .typeInfo = {Type::UNSTRUCTURED},
      .defaultValue = emptyMapValue,
  };

  return Patch{
      .builtin = Builtin::OBJECT_JOIN,
      .name = "Object Join",
      .inputs =
          {
              mapInput,
              mapInput,
          },
      .outputs =
          {
              Port{
                  .tag = Ports::RESULT,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = emptyMapValue,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryData,
                  },
              .variableInputCount = {2, kVariablePortCountMaxDefault},
          },
  };
}

void SubarrayPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue = ctx.readLoop(Ports::ARRAY);
  const Loop& inputLoopLocation = ctx.readLoop(Ports::LOCATION);
  const Loop& inputLoopLength = ctx.readLoop(Ports::LENGTH);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const auto& value = valueAtLoopIndex(inputLoopValue, loopIndex);
    const auto uu = value.asUnstructuredRefOrCopy();
    const Unstructured::Array& ua = uu.unstructured.asArray();

    const Integer arraySize = ua.size();

    Integer location = valueAtLoopIndex(inputLoopLocation, loopIndex);
    location = std::max(std::min(location, arraySize - 1), Integer(0));

    Integer length = valueAtLoopIndex(inputLoopLength, loopIndex);
    length = std::max(std::min(length, arraySize - location), Integer(0));

    Unstructured::Array subarray = Unstructured::Array(
        ua.cbegin() + location, ua.cbegin() + location + length);
    outputLoop.emplace_back(Unstructured(std::move(subarray)));
  }

  ctx.writeLoop(Ports::RESULT, std::move(outputLoop));
}

Patch SubarrayPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::SUBARRAY,
      .name = "Subarray",
      .prototype = "builtin.structure.subarray",
      .inputs =
          {
              Port{
                  .name = "Array",
                  .tag = Ports::ARRAY,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(Unstructured::Array()),
              },
              Port{
                  .name = "Location",
                  .tag = Ports::LOCATION,
                  .typeInfo =
                      {
                          Type::INTEGER,
                          SubtypeGeneric,
                          TypeInfo::MinimumValue(Integer(0)),
                      },
                  .defaultValue = 0,
              },
              Port{
                  .name = "Length",
                  .tag = Ports::LENGTH,
                  .typeInfo =
                      {
                          Type::INTEGER,
                          SubtypeGeneric,
                          TypeInfo::MinimumValue(Integer(0)),
                      },
                  .defaultValue = 1,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Subarray",
                  .tag = Ports::RESULT,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Value(Unstructured::Array())},
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryData,
                  },
          },
  };
}

void PortNameDictionaryPatch::evaluate(IPatchEvaluationContext& ctx) const {
  // The Settings JSON patch is deprecated and old instances should have been
  // upgraded to components.
  Unstructured::Map m;
  ctx.writeLoop(Ports::Dictionary, Loop{Unstructured(std::move(m))});
};

Patch PortNameDictionaryPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::PORT_NAME_DICT,
      .name = "Legacy Settings JSON",
      .prototype = "deprecated.builtin.structure.dictionary.withPortNames",
      .inputs =
          {Port{
               .name = "Foo",
               .typeInfo = {Type::INTEGER},
               .defaultValue = Value(1),
           },
           Port{
               .name = "Bar",
               .typeInfo = {Type::COLOR},
               .defaultValue = Value(1),
           }},
      .outputs = {Port{
          .tag = Dictionary,
          .typeInfo = {Type::UNSTRUCTURED},
          .defaultValue = Unstructured(
              Unstructured::Map{
                  {"Foo", Integer(1)},
              }),
      }},
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .tags = {kEditorDataLibraryInfoTagDeprecated},
                      .category = kEditorDataLibraryInfoCategoryData,
                  },
          },
  };
};
} // namespace diamond::engine
