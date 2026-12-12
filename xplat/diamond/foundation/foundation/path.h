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

#include <vector>

#include <diamond/foundation/defs.h>
#include <diamond/foundation/dmath.h>
#include <diamond/foundation/path_instruction_generated.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/unstructured.h>

namespace diamond::engine {
#pragma mark - Constants

struct PathUnstructuredKeys {
  static const std::string& shapePath(void) {
    static const std::string str = "path";
    return str;
  }

  static const std::string& moveTo(void) {
    static const std::string str = "moveTo";
    return str;
  }

  static const std::string& lineTo(void) {
    static const std::string str = "lineTo";
    return str;
  }

  static const std::string& curveTo(void) {
    static const std::string str = "curveTo";
    return str;
  }

  static const std::string& quadCurveTo(void) {
    static const std::string str = "quadCurveTo";
    return str;
  }

  static const std::string& arc(void) {
    static const std::string str = "arc";
    return str;
  }

  static const std::string& close(void) {
    static const std::string str = "closePath";
    return str;
  }

  static const std::string& legacyClose(void) {
    static const std::string str = "close";
    return str;
  }

  static const std::string& type(void) {
    static const std::string str = "type";
    return str;
  }

  static const std::string& point(void) {
    static const std::string str = "point";
    return str;
  }

  static const std::string& curveFrom(void) {
    static const std::string str = "curveFrom";
    return str;
  }
};

#pragma mark - PathInstruction

// Looking for PathInstruction enum? Please refer to path_instruction.fbs

std::string pathInstructionToString(const PathInstruction& instruction);
PathInstruction stringToPathInstruction(const std::string& instruction);

#pragma mark - PathElement

struct PathElement {
  PathInstruction instruction = PathInstruction::MoveTo;
  std::vector<FloatVec2> points = {};

  Unstructured asUnstructured() const;

  bool operator==(const PathElement& other) const;
  bool operator!=(const PathElement& other) const;
};

#pragma mark - Path

struct Path {
  std::vector<PathElement> elements = {};
  ID identifier = IDInvalid;

  Path() = default;

  bool operator==(const Path& other) const;
  bool operator!=(const Path& other) const;

  Unstructured asUnstructured() const;
  Path convertFrame(FloatVec4 frame) const;

  static const std::shared_ptr<const Path>& empty();

  bool isEmpty() const;

  Rectangle boundingBox() const;

 private:
  Rectangle computeBounds() const;
  mutable Rectangle bounds_;
};
} // namespace diamond::engine

namespace std {
template <>
struct hash<diamond::engine::Path> {
  size_t operator()(const diamond::engine::Path& path) const;
};
} // namespace std
