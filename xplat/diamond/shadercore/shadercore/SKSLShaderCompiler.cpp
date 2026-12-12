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

#include "SKSLShaderCompiler.h"

#include <atomic>
#include <regex>
#include <sstream>
#include <utility>

// Headers that live in the same place in both Ganesh and Graphite:
#include <src/sksl/SkSLCompiler.h>
#include <src/sksl/SkSLStringStream.h>
#include <src/sksl/codegen/SkSLPipelineStageCodeGenerator.h>
#include <src/sksl/ir/SkSLProgram.h>
#include <src/sksl/ir/SkSLType.h>
#include <src/sksl/ir/SkSLVarDeclarations.h>
#include <src/sksl/ir/SkSLVariable.h>

// Headers that moved between Ganesh (include/) and Graphite (src/):
#ifdef SK_GRAPHITE_ENABLED
#include <src/sksl/SkSLErrorReporter.h>
#include <src/sksl/SkSLPosition.h>
#include <src/sksl/codegen/SkSLMetalCodeGenerator.h>
#include <src/sksl/ir/SkSLProgramElement.h>
#else
#include <include/private/SkSLProgramElement.h>
#include <include/sksl/SkSLErrorReporter.h>
#include <include/sksl/SkSLPosition.h>
#include <src/sksl/codegen/SkSLMetalCodeGenerator.h>
#endif

namespace diamond::shadercore {

// ---------------------------------------------------------------------------
// Public helper implementations
// ---------------------------------------------------------------------------

std::string skslTypeName(UniformType type) {
  switch (type) {
    case UniformType::Float:
      return "float";
    case UniformType::Float2:
      return "float2";
    case UniformType::Float3:
      return "float3";
    case UniformType::Float4:
      return "float4";
    case UniformType::Half:
      return "half";
    case UniformType::Half2:
      return "half2";
    case UniformType::Half3:
      return "half3";
    case UniformType::Half4:
      return "half4";
    case UniformType::Int:
      return "int";
    case UniformType::Int2:
      return "int2";
    case UniformType::Int3:
      return "int3";
    case UniformType::Int4:
      return "int4";
    case UniformType::Float2x2:
      return "float2x2";
    case UniformType::Float3x3:
      return "float3x3";
    case UniformType::Float4x4:
      return "float4x4";
    case UniformType::Half2x2:
      return "half2x2";
    case UniformType::Half3x3:
      return "half3x3";
    case UniformType::Half4x4:
      return "half4x4";
    case UniformType::Color:
      return "float4";
    case UniformType::Shader:
      return "shader";
    case UniformType::ColorFilter:
      return "colorFilter";
    case UniformType::Blender:
      return "blender";
    case UniformType::Unknown:
      return "unknown";
  }
}

std::string metalTypeName(UniformType type) {
  switch (type) {
    case UniformType::Float:
      return "float";
    case UniformType::Float2:
      return "float2";
    case UniformType::Float3:
      return "float3";
    case UniformType::Float4:
      return "float4";
    case UniformType::Half:
      return "float";
    case UniformType::Half2:
      return "float2";
    case UniformType::Half3:
      return "float3";
    case UniformType::Half4:
      return "float4";
    case UniformType::Int:
      return "int";
    case UniformType::Int2:
      return "int2";
    case UniformType::Int3:
      return "int3";
    case UniformType::Int4:
      return "int4";
    case UniformType::Float2x2:
      return "float2x2";
    case UniformType::Float3x3:
      return "float3x3";
    case UniformType::Float4x4:
      return "float4x4";
    case UniformType::Half2x2:
      return "float2x2";
    case UniformType::Half3x3:
      return "float3x3";
    case UniformType::Half4x4:
      return "float4x4";
    case UniformType::Color:
      return "float4";
    case UniformType::Shader:
    case UniformType::ColorFilter:
    case UniformType::Blender:
      return "";
    case UniformType::Unknown:
      return "/* unsupported */";
  }
}

int uniformColumns(UniformType type) {
  switch (type) {
    case UniformType::Float:
    case UniformType::Half:
    case UniformType::Int:
      return 1;
    case UniformType::Float2:
    case UniformType::Half2:
    case UniformType::Int2:
    case UniformType::Float2x2:
    case UniformType::Half2x2:
      return 2;
    case UniformType::Float3:
    case UniformType::Half3:
    case UniformType::Int3:
    case UniformType::Float3x3:
    case UniformType::Half3x3:
      return 3;
    case UniformType::Float4:
    case UniformType::Half4:
    case UniformType::Int4:
    case UniformType::Float4x4:
    case UniformType::Half4x4:
    case UniformType::Color:
      return 4;
    case UniformType::Shader:
    case UniformType::ColorFilter:
    case UniformType::Blender:
    case UniformType::Unknown:
      return 0;
  }
}

int uniformRows(UniformType type) {
  switch (type) {
    case UniformType::Float2x2:
    case UniformType::Half2x2:
      return 2;
    case UniformType::Float3x3:
    case UniformType::Half3x3:
      return 3;
    case UniformType::Float4x4:
    case UniformType::Half4x4:
      return 4;
    case UniformType::Shader:
    case UniformType::ColorFilter:
    case UniformType::Blender:
      return 0;
    default:
      return 1;
  }
}

size_t sizeOfUniformType(UniformType type) {
  switch (type) {
    case UniformType::Float:
    case UniformType::Half:
    case UniformType::Int:
      return 4;
    case UniformType::Float2:
    case UniformType::Half2:
    case UniformType::Int2:
      return 8;
    case UniformType::Float3:
    case UniformType::Half3:
    case UniformType::Int3:
      return 16; // Metal float3/int3 occupies 16 bytes in structs (padded)
    case UniformType::Float4:
    case UniformType::Half4:
    case UniformType::Int4:
    case UniformType::Color:
      return 16;
    case UniformType::Float2x2:
    case UniformType::Half2x2:
      return 16;
    case UniformType::Float3x3:
    case UniformType::Half3x3:
      return 48; // 3 columns of float3, each padded to 16 bytes
    case UniformType::Float4x4:
    case UniformType::Half4x4:
      return 64;
    case UniformType::Shader:
    case UniformType::ColorFilter:
    case UniformType::Blender:
    case UniformType::Unknown:
      return 0;
  }
}

// ---------------------------------------------------------------------------
// //@origami annotation parser
// ---------------------------------------------------------------------------

namespace {

// Trims leading and trailing whitespace from a string_view.
std::string_view trim(std::string_view s) {
  while (!s.empty() && std::isspace(static_cast<unsigned char>(s.front()))) {
    s.remove_prefix(1);
  }
  while (!s.empty() && std::isspace(static_cast<unsigned char>(s.back()))) {
    s.remove_suffix(1);
  }
  return s;
}

// Parses a value string into a vector of doubles.
// Handles scalars ("0.04"), negative numbers ("-1.5"), and bracket-delimited
// vectors ("[1.0, 0.5, 0.0]").
std::vector<double> parseValueList(std::string_view raw) {
  raw = trim(raw);
  std::vector<double> result;
  if (raw.empty()) {
    return result;
  }
  // Strip optional brackets.
  if (raw.front() == '[' && raw.back() == ']') {
    raw.remove_prefix(1);
    raw.remove_suffix(1);
  }
  // Split on commas and parse each element.
  while (!raw.empty()) {
    auto comma = raw.find(',');
    std::string_view token =
        trim(comma == std::string_view::npos ? raw : raw.substr(0, comma));
    if (!token.empty()) {
      std::string tokenStr(token);
      char* end = nullptr;
      double val = std::strtod(tokenStr.c_str(), &end);
      if (end && end != tokenStr.c_str()) {
        result.push_back(val);
      }
    }
    if (comma == std::string_view::npos) {
      break;
    }
    raw.remove_prefix(comma + 1);
  }
  return result;
}

// Parses the key-value body of a //@origami annotation line.
// Format: "key1: value1, key2: value2, ..."
// Special handling: `default` values may contain commas inside brackets
// (e.g. "[1.0, 0.5, 0.0]"), so we don't naively split on commas.
UniformAnnotation parseAnnotationBody(std::string_view body) {
  UniformAnnotation annotation;

  // We parse by scanning for known keys. For each key found, we extract its
  // value up to the next known key or end-of-string.
  struct KeyPos {
    std::string_view key;
    size_t pos;
  };
  std::vector<KeyPos> keyPositions;

  static constexpr std::string_view kKeys[] = {
      "default:", "min:", "max:", "type:"};
  for (auto k : kKeys) {
    size_t pos = 0;
    while (pos < body.size()) {
      size_t found = body.find(k, pos);
      if (found == std::string_view::npos) {
        break;
      }
      // Word-boundary: key must be at start or preceded by whitespace/comma.
      if (found == 0 || body[found - 1] == ',' ||
          std::isspace(static_cast<unsigned char>(body[found - 1]))) {
        keyPositions.push_back({k, found});
      }
      pos = found + k.size();
    }
  }

  // Sort by position so we can extract value spans.
  std::sort(
      keyPositions.begin(),
      keyPositions.end(),
      [](const KeyPos& a, const KeyPos& b) { return a.pos < b.pos; });

  for (size_t i = 0; i < keyPositions.size(); ++i) {
    size_t valueStart = keyPositions[i].pos + keyPositions[i].key.size();
    size_t valueEnd =
        (i + 1 < keyPositions.size()) ? keyPositions[i + 1].pos : body.size();

    std::string_view rawValue =
        trim(body.substr(valueStart, valueEnd - valueStart));
    // Strip trailing comma if present.
    if (!rawValue.empty() && rawValue.back() == ',') {
      rawValue.remove_suffix(1);
      rawValue = trim(rawValue);
    }

    if (keyPositions[i].key == "default:") {
      annotation.defaultValue = parseValueList(rawValue);
    } else if (keyPositions[i].key == "min:") {
      auto vals = parseValueList(rawValue);
      if (!vals.empty()) {
        annotation.minValue = vals.front();
      }
    } else if (keyPositions[i].key == "max:") {
      auto vals = parseValueList(rawValue);
      if (!vals.empty()) {
        annotation.maxValue = vals.front();
      }
    } else if (keyPositions[i].key == "type:") {
      annotation.uiType = std::string(trim(rawValue));
    }
  }

  return annotation;
}

// Extracts the uniform name from a declaration line like:
//   "uniform float fractionalWidthOfPixel;"
//   "layout(color) uniform vec4 tintColor;"
//   "uniform float values[4];"
// Returns empty string if the line doesn't look like a uniform declaration.
std::string extractUniformName(std::string_view line) {
  static const std::regex uniformPattern(
      R"(\buniform\s+\w+\s+(\w+)\s*(\[.*\])?\s*;)");
  std::string lineStr(line);
  std::smatch match;
  if (std::regex_search(lineStr, match, uniformPattern)) {
    return match[1].str();
  }
  return "";
}

} // anonymous namespace

std::unordered_map<std::string, UniformAnnotation> parseUniformAnnotations(
    const std::string& skslSource) {
  std::unordered_map<std::string, UniformAnnotation> result;

  static constexpr std::string_view kPrefix = "//@origami";

  std::istringstream stream(skslSource);
  std::string line;
  UniformAnnotation pendingAnnotation;
  bool havePending = false;

  while (std::getline(stream, line)) {
    std::string_view sv(line);
    std::string_view trimmed = trim(sv);

    // Check if this line is an annotation.
    if (trimmed.substr(0, kPrefix.size()) == kPrefix) {
      std::string_view body = trim(trimmed.substr(kPrefix.size()));
      pendingAnnotation = parseAnnotationBody(body);
      havePending = true;
      continue;
    }

    // If we have a pending annotation, try to match it to a uniform.
    if (havePending) {
      // Skip blank lines and other comments between annotation and uniform.
      if (trimmed.empty() || trimmed.substr(0, 2) == "//") {
        continue;
      }
      std::string name = extractUniformName(trimmed);
      if (!name.empty()) {
        result[name] = std::move(pendingAnnotation);
      }
      havePending = false;
    }
  }

  return result;
}

// ---------------------------------------------------------------------------
// Internal helpers (anonymous namespace)
// ---------------------------------------------------------------------------

namespace {

std::atomic<bool> gForceMetalGenerationFailureForTesting = false;

struct MetalGenerationResult {
  std::optional<MetalShaderOutput> output;
  std::optional<std::string> failureMessage;
};

struct MetalCompatibilityRequirements {
  bool needsMod = false;
  bool needsMix = false;
  bool needsAtan = false;
  bool needsRadians = false;
  bool needsDegrees = false;
  bool needsDistance = false;
  bool needsDot = false;
  bool needsFaceforward = false;
  bool needsLength = false;
  bool needsNormalize = false;
  bool needsReflect = false;
  bool needsRefract = false;
  bool needsLessThan = false;
  bool needsLessThanEqual = false;
  bool needsGreaterThan = false;
  bool needsGreaterThanEqual = false;
  bool needsEqual = false;
  bool needsNotEqual = false;
};

// ---------------------------------------------------------------------------
// Metal Shader Post-Processing
// ---------------------------------------------------------------------------

std::string metalType(const char* scalarType, int columns) {
  if (columns == 1) {
    return scalarType;
  }
  return std::string(scalarType) + std::to_string(columns);
}

bool containsNonWhitespace(std::string_view text) {
  for (char c : text) {
    if (c != ' ' && c != '\t' && c != '\n' && c != '\r') {
      return true;
    }
  }
  return false;
}

bool replaceMetalFunctionCall(
    std::string& metalSource,
    const std::string& sourceName,
    const std::string& targetName) {
  std::regex pattern("\\b" + sourceName + R"(\()");
  if (!std::regex_search(metalSource, pattern)) {
    return false;
  }
  metalSource = std::regex_replace(metalSource, pattern, targetName + "(");
  return true;
}

bool needsMetalCompatibilityPrelude(
    const MetalCompatibilityRequirements& requirements) {
  return requirements.needsMod || requirements.needsMix ||
      requirements.needsAtan || requirements.needsRadians ||
      requirements.needsDegrees || requirements.needsDistance ||
      requirements.needsDot || requirements.needsFaceforward ||
      requirements.needsLength || requirements.needsNormalize ||
      requirements.needsReflect || requirements.needsRefract ||
      requirements.needsLessThan || requirements.needsLessThanEqual ||
      requirements.needsGreaterThan || requirements.needsGreaterThanEqual ||
      requirements.needsEqual || requirements.needsNotEqual;
}

void replaceAll(
    std::string& source,
    const std::string& target,
    const std::string& replacement) {
  size_t pos = 0;
  while ((pos = source.find(target, pos)) != std::string::npos) {
    source.replace(pos, target.size(), replacement);
    pos += replacement.size();
  }
}

// ---------------------------------------------------------------------------
// Program-scope global handling
// ---------------------------------------------------------------------------
//
// PipelineStage emits SkSL file-scope globals verbatim as Metal program-scope
// variables. Metal rejects these: every program-scope variable must live in
// the constant address space, and mutable program-scope variables are illegal
// entirely. We split the globals into two buckets:
//   - compile-time constants (`const float x = 0.5`)  -> promote to the Metal
//     `constant` address space (`constant float x = 0.5`).
//   - mutable globals (`float2 points[2];`)           -> collect into a
//     `Globals` struct that is instantiated locally in the entrypoint and
//     threaded through every helper function by reference, mirroring how Skia's
//     own Metal backend lowers writable globals.

// Returns true if a program-scope global declaration is a compile-time
// constant (its first token is `const`), e.g. "const int _POINT_COUNT = 2".
bool isConstGlobalDeclaration(const std::string& declaration) {
  std::istringstream stream(declaration);
  std::string firstToken;
  stream >> firstToken;
  return firstToken == "const";
}

// Rewrites a `const ...` program-scope global into Metal's constant address
// space: "const int x = 2" -> "constant int x = 2".
std::string constToConstantAddressSpace(const std::string& declaration) {
  static const std::regex constPrefix(R"(^\s*const\b)");
  return std::regex_replace(
      declaration,
      constPrefix,
      "constant",
      std::regex_constants::format_first_only);
}

// Extracts the variable name from a program-scope global declaration, ignoring
// the type, any array dimensions, and any initializer.
// "float2 _points[2]" -> "_points"; "float _speed = -0.35" -> "_speed".
std::string globalVariableName(const std::string& declaration) {
  std::string head = declaration;
  if (auto eq = head.find('='); eq != std::string::npos) {
    head = head.substr(0, eq);
  }
  if (auto bracket = head.find('['); bracket != std::string::npos) {
    head = head.substr(0, bracket);
  }
  std::istringstream stream(head);
  std::string token;
  std::string last;
  while (stream >> token) {
    last = token;
  }
  return last;
}

void appendMetalModHelpers(std::ostringstream& prelude) {
  for (const char* scalarType : {"float", "half"}) {
    for (int columns : {1, 2, 3, 4}) {
      std::string type = metalType(scalarType, columns);
      prelude << "static inline " << type << " diamond_skslcompat_mod(" << type
              << " x, " << type << " y) {\n";
      prelude << "  return x - y * floor(x / y);\n";
      prelude << "}\n";

      if (columns > 1) {
        prelude << "static inline " << type << " diamond_skslcompat_mod("
                << type << " x, " << scalarType << " y) {\n";
        prelude << "  return x - y * floor(x / y);\n";
        prelude << "}\n";
      }
    }
  }
}

void appendMetalMixHelpers(std::ostringstream& prelude) {
  for (int columns : {1, 2, 3, 4}) {
    std::string type = metalType("float", columns);
    prelude << "static inline " << type << " diamond_skslcompat_mix(" << type
            << " x, " << type << " y, float a) {\n";
    prelude << "  return x * (" << type << "(float(1)) - " << type
            << "(a)) + y * " << type << "(a);\n";
    prelude << "}\n";

    if (columns > 1) {
      prelude << "static inline " << type << " diamond_skslcompat_mix(" << type
              << " x, " << type << " y, " << type << " a) {\n";
      prelude << "  return x * (" << type << "(float(1)) - a) + y * a;\n";
      prelude << "}\n";
    }
  }
}

void appendMetalAtanHelpers(std::ostringstream& prelude) {
  for (const char* scalarType : {"float", "half"}) {
    for (int columns : {1, 2, 3, 4}) {
      std::string type = metalType(scalarType, columns);
      prelude << "static inline " << type << " diamond_skslcompat_atan(" << type
              << " value) {\n";
      prelude << "  return atan(value);\n";
      prelude << "}\n";
      prelude << "static inline " << type << " diamond_skslcompat_atan(" << type
              << " y, " << type << " x) {\n";
      prelude << "  return atan2(y, x);\n";
      prelude << "}\n";
    }
  }
}

// Metal's standard library does not provide radians()/degrees() (unlike GLSL),
// so PipelineStage emits them verbatim and Metal rejects them as undeclared.
// Lower them to explicit scalar multiplications.
void appendMetalRadiansHelpers(std::ostringstream& prelude) {
  for (const char* scalarType : {"float", "half"}) {
    for (int columns : {1, 2, 3, 4}) {
      std::string type = metalType(scalarType, columns);
      prelude << "static inline " << type << " diamond_skslcompat_radians("
              << type << " value) {\n";
      prelude << "  return value * " << scalarType
              << "(0.01745329251994329577);\n";
      prelude << "}\n";
    }
  }
}

void appendMetalDegreesHelpers(std::ostringstream& prelude) {
  for (const char* scalarType : {"float", "half"}) {
    for (int columns : {1, 2, 3, 4}) {
      std::string type = metalType(scalarType, columns);
      prelude << "static inline " << type << " diamond_skslcompat_degrees("
              << type << " value) {\n";
      prelude << "  return value * " << scalarType
              << "(57.29577951308232088);\n";
      prelude << "}\n";
    }
  }
}

void appendMetalDistanceHelpers(std::ostringstream& prelude) {
  for (const char* scalarType : {"float", "half"}) {
    prelude << "static inline " << scalarType << " diamond_skslcompat_distance("
            << scalarType << " x, " << scalarType << " y) {\n";
    prelude << "  return abs(x - y);\n";
    prelude << "}\n";

    for (int columns : {2, 3, 4}) {
      std::string type = metalType(scalarType, columns);
      prelude << "static inline " << scalarType
              << " diamond_skslcompat_distance(" << type << " x, " << type
              << " y) {\n";
      prelude << "  return distance(x, y);\n";
      prelude << "}\n";
    }
  }
}

void appendMetalDotHelpers(std::ostringstream& prelude) {
  for (const char* scalarType : {"float", "half"}) {
    prelude << "static inline " << scalarType << " diamond_skslcompat_dot("
            << scalarType << " x, " << scalarType << " y) {\n";
    prelude << "  return x * y;\n";
    prelude << "}\n";

    for (int columns : {2, 3, 4}) {
      std::string type = metalType(scalarType, columns);
      prelude << "static inline " << scalarType << " diamond_skslcompat_dot("
              << type << " x, " << type << " y) {\n";
      prelude << "  return dot(x, y);\n";
      prelude << "}\n";
    }
  }
}

void appendMetalFaceforwardHelpers(std::ostringstream& prelude) {
  for (const char* scalarType : {"float", "half"}) {
    prelude << "static inline " << scalarType
            << " diamond_skslcompat_faceforward(" << scalarType << " n, "
            << scalarType << " i, " << scalarType << " nref) {\n";
    prelude << "  return ((((nref) * (i) < 0) ? " << scalarType
            << "(1) : " << scalarType << "(-1)) * (n));\n";
    prelude << "}\n";

    for (int columns : {2, 3, 4}) {
      std::string type = metalType(scalarType, columns);
      prelude << "static inline " << type << " diamond_skslcompat_faceforward("
              << type << " n, " << type << " i, " << type << " nref) {\n";
      prelude << "  return faceforward(n, i, nref);\n";
      prelude << "}\n";
    }
  }
}

void appendMetalLengthHelpers(std::ostringstream& prelude) {
  for (const char* scalarType : {"float", "half"}) {
    prelude << "static inline " << scalarType << " diamond_skslcompat_length("
            << scalarType << " x) {\n";
    prelude << "  return abs(x);\n";
    prelude << "}\n";

    for (int columns : {2, 3, 4}) {
      std::string type = metalType(scalarType, columns);
      prelude << "static inline " << scalarType << " diamond_skslcompat_length("
              << type << " x) {\n";
      prelude << "  return length(x);\n";
      prelude << "}\n";
    }
  }
}

void appendMetalNormalizeHelpers(std::ostringstream& prelude) {
  for (const char* scalarType : {"float", "half"}) {
    prelude << "static inline " << scalarType
            << " diamond_skslcompat_normalize(" << scalarType << " x) {\n";
    prelude << "  return sign(x);\n";
    prelude << "}\n";

    for (int columns : {2, 3, 4}) {
      std::string type = metalType(scalarType, columns);
      prelude << "static inline " << type << " diamond_skslcompat_normalize("
              << type << " x) {\n";
      prelude << "  return normalize(x);\n";
      prelude << "}\n";
    }
  }
}

void appendMetalReflectHelpers(std::ostringstream& prelude) {
  for (const char* scalarType : {"float", "half"}) {
    prelude << "static inline " << scalarType << " diamond_skslcompat_reflect("
            << scalarType << " i, " << scalarType << " n) {\n";
    prelude << "  return i - 2 * n * i * n;\n";
    prelude << "}\n";

    for (int columns : {2, 3, 4}) {
      std::string type = metalType(scalarType, columns);
      prelude << "static inline " << type << " diamond_skslcompat_reflect("
              << type << " i, " << type << " n) {\n";
      prelude << "  return reflect(i, n);\n";
      prelude << "}\n";
    }
  }
}

void appendMetalRefractHelpers(std::ostringstream& prelude) {
  for (const char* scalarType : {"float", "half"}) {
    std::string vectorType = metalType(scalarType, 2);
    prelude << "static inline " << scalarType << " diamond_skslcompat_refract("
            << scalarType << " i, " << scalarType << " n, " << scalarType
            << " eta) {\n";
    prelude << "  return refract(" << vectorType << "(i, 0), " << vectorType
            << "(n, 0), eta).x;\n";
    prelude << "}\n";

    for (int columns : {2, 3, 4}) {
      std::string type = metalType(scalarType, columns);
      prelude << "static inline " << type << " diamond_skslcompat_refract("
              << type << " i, " << type << " n, " << scalarType << " eta) {\n";
      prelude << "  return refract(i, n, eta);\n";
      prelude << "}\n";
    }
  }
}

void appendMetalComparisonHelpers(
    std::ostringstream& prelude,
    const char* helperName,
    const char* op,
    bool supportsBoolVectors) {
  for (const char* scalarType :
       {"float", "half", "int", "short", "uint", "ushort"}) {
    for (int columns : {2, 3, 4}) {
      std::string type = metalType(scalarType, columns);
      std::string boolType = metalType("bool", columns);
      prelude << "static inline " << boolType << " " << helperName << "("
              << type << " x, " << type << " y) {\n";
      prelude << "  return x " << op << " y;\n";
      prelude << "}\n";
    }
  }

  if (!supportsBoolVectors) {
    return;
  }

  for (int columns : {2, 3, 4}) {
    std::string boolType = metalType("bool", columns);
    prelude << "static inline " << boolType << " " << helperName << "("
            << boolType << " x, " << boolType << " y) {\n";
    prelude << "  return x " << op << " y;\n";
    prelude << "}\n";
  }
}

std::string injectMetalCompatibilityPrelude(
    const std::string& metalSource,
    const std::string& prelude) {
  if (prelude.empty()) {
    return metalSource;
  }

  constexpr std::string_view kInjectionMarker = "using namespace metal;\n\n";
  std::string result = metalSource;
  size_t insertionPoint = result.find(kInjectionMarker);
  if (insertionPoint == std::string::npos) {
    return prelude + result;
  }

  insertionPoint += kInjectionMarker.size();
  result.insert(insertionPoint, prelude);
  return result;
}

// Diamond stores half uniforms as float values in Metal buffers, and the
// PipelineStage path can otherwise emit mixed half/float expressions that Metal
// builtin overload resolution rejects. Normalize user shader math to float for
// Metal while preserving half texture declarations.
std::string normalizeMetalPrecisionToFloat(const std::string& metalSource) {
  std::string result = metalSource;

  constexpr std::string_view kTexture2DHalf = "texture2d<half>";
  constexpr std::string_view kTexture2DHalfPlaceholder =
      "__diamond_texture2d_half__";
  replaceAll(
      result,
      std::string(kTexture2DHalf),
      std::string(kTexture2DHalfPlaceholder));

  for (const auto& [halfType, floatType] : {
           std::pair<const char*, const char*>{"half2x2", "float2x2"},
           std::pair<const char*, const char*>{"half3x3", "float3x3"},
           std::pair<const char*, const char*>{"half4x4", "float4x4"},
           std::pair<const char*, const char*>{"half2", "float2"},
           std::pair<const char*, const char*>{"half3", "float3"},
           std::pair<const char*, const char*>{"half4", "float4"},
           std::pair<const char*, const char*>{"half", "float"},
       }) {
    result = std::regex_replace(
        result, std::regex("\\b" + std::string(halfType) + "\\b"), floatType);
  }

  replaceAll(
      result,
      std::string(kTexture2DHalfPlaceholder),
      std::string(kTexture2DHalf));
  return result;
}

// Fixes Metal shader compatibility issues with swizzled vector compound
// assignments. Metal doesn't allow compound assignment operators (*=, +=, etc.)
// on swizzled vector components because swizzles return temporaries, not
// references.
//
// Transforms:
//   vec.swizzle *= matrix;
// Into:
//   vec.swizzle = vec.swizzle * matrix;
//
// This pattern appears when SKSL code like `p.xy *= mat2(...)` is converted
// to Metal. The Metal compiler rejects this because operator*= requires a
// non-const reference, but `p.xy` is a temporary.
std::string fixMetalSwizzleCompoundAssignment(const std::string& metalSource) {
  // Pattern matches lines like:
  //   _0_p.xy *= float2x2(...);
  //   someVar.xz *= float3x3(...);
  //   variable.rgb *= expression;
  //
  // Captures:
  //   Group 1: The swizzled lvalue (e.g., "_0_p.xy")
  //   Group 2: The compound operator without '=' (e.g., "*", "+", "-", "/")
  //   Group 3: The right-hand side expression (e.g., "float2x2(...)")
  //
  // The regex looks for:
  //   - Word characters followed by a dot and swizzle components (xyzwrgba)
  //   - A compound assignment operator (*=, +=, -=, /=)
  //   - Everything up to the semicolon
  std::regex swizzleCompoundPattern(
      R"((\b\w+\.[xyzwrgba]{2,4})\s*(\*|\+|-|/)=\s*([^;]+);)");

  std::string result;
  std::string::const_iterator searchStart = metalSource.cbegin();
  std::smatch match;

  while (std::regex_search(
      searchStart, metalSource.cend(), match, swizzleCompoundPattern)) {
    // Append everything before this match
    result.append(searchStart, match[0].first);

    // Extract the captured groups
    std::string lvalue = match[1].str(); // e.g., "_0_p.xy"
    std::string op = match[2].str(); // e.g., "*"
    std::string rhs = match[3].str(); // e.g., "float2x2(...)"

    // Transform: "lvalue op= rhs;" -> "lvalue = lvalue op rhs;"
    result += lvalue + " = " + lvalue + " " + op + " " + rhs + ";";

    // Move past this match
    searchStart = match[0].second;
  }

  // Append any remaining content after the last match
  result.append(searchStart, metalSource.cend());

  return result;
}

// Applies the Tier 1 Metal compatibility fixes that Skia's dedicated Metal
// backend already performs in writeIntrinsicCall(). Our runtime-shader path
// currently goes through PipelineStage::ConvertProgram(), so we proactively
// normalize the reachable incompatibilities here instead of waiting for Metal
// compilation failures one intrinsic at a time.
std::string fixMetalIntrinsicCompatibility(const std::string& metalSource) {
  std::string fixedSource = metalSource;
  MetalCompatibilityRequirements requirements;

  requirements.needsMod =
      replaceMetalFunctionCall(fixedSource, "mod", "diamond_skslcompat_mod");
  requirements.needsMix =
      replaceMetalFunctionCall(fixedSource, "mix", "diamond_skslcompat_mix");
  requirements.needsAtan =
      replaceMetalFunctionCall(fixedSource, "atan", "diamond_skslcompat_atan");
  requirements.needsRadians = replaceMetalFunctionCall(
      fixedSource, "radians", "diamond_skslcompat_radians");
  requirements.needsDegrees = replaceMetalFunctionCall(
      fixedSource, "degrees", "diamond_skslcompat_degrees");
  requirements.needsDistance = replaceMetalFunctionCall(
      fixedSource, "distance", "diamond_skslcompat_distance");
  requirements.needsDot =
      replaceMetalFunctionCall(fixedSource, "dot", "diamond_skslcompat_dot");
  requirements.needsFaceforward = replaceMetalFunctionCall(
      fixedSource, "faceforward", "diamond_skslcompat_faceforward");
  requirements.needsLength = replaceMetalFunctionCall(
      fixedSource, "length", "diamond_skslcompat_length");
  requirements.needsNormalize = replaceMetalFunctionCall(
      fixedSource, "normalize", "diamond_skslcompat_normalize");
  requirements.needsReflect = replaceMetalFunctionCall(
      fixedSource, "reflect", "diamond_skslcompat_reflect");
  requirements.needsRefract = replaceMetalFunctionCall(
      fixedSource, "refract", "diamond_skslcompat_refract");
  requirements.needsLessThan = replaceMetalFunctionCall(
      fixedSource, "lessThan", "diamond_skslcompat_lessThan");
  requirements.needsLessThanEqual = replaceMetalFunctionCall(
      fixedSource, "lessThanEqual", "diamond_skslcompat_lessThanEqual");
  requirements.needsGreaterThan = replaceMetalFunctionCall(
      fixedSource, "greaterThan", "diamond_skslcompat_greaterThan");
  requirements.needsGreaterThanEqual = replaceMetalFunctionCall(
      fixedSource, "greaterThanEqual", "diamond_skslcompat_greaterThanEqual");
  requirements.needsEqual = replaceMetalFunctionCall(
      fixedSource, "equal", "diamond_skslcompat_equal");
  requirements.needsNotEqual = replaceMetalFunctionCall(
      fixedSource, "notEqual", "diamond_skslcompat_notEqual");

  replaceMetalFunctionCall(fixedSource, "inversesqrt", "rsqrt");

  if (!needsMetalCompatibilityPrelude(requirements)) {
    return fixedSource;
  }

  std::ostringstream prelude;
  prelude << "// Diamond SkSL compatibility helpers\n";

  if (requirements.needsMod) {
    appendMetalModHelpers(prelude);
  }
  if (requirements.needsMix) {
    appendMetalMixHelpers(prelude);
  }
  if (requirements.needsAtan) {
    appendMetalAtanHelpers(prelude);
  }
  if (requirements.needsRadians) {
    appendMetalRadiansHelpers(prelude);
  }
  if (requirements.needsDegrees) {
    appendMetalDegreesHelpers(prelude);
  }
  if (requirements.needsDistance) {
    appendMetalDistanceHelpers(prelude);
  }
  if (requirements.needsDot) {
    appendMetalDotHelpers(prelude);
  }
  if (requirements.needsFaceforward) {
    appendMetalFaceforwardHelpers(prelude);
  }
  if (requirements.needsLength) {
    appendMetalLengthHelpers(prelude);
  }
  if (requirements.needsNormalize) {
    appendMetalNormalizeHelpers(prelude);
  }
  if (requirements.needsReflect) {
    appendMetalReflectHelpers(prelude);
  }
  if (requirements.needsRefract) {
    appendMetalRefractHelpers(prelude);
  }
  if (requirements.needsLessThan) {
    appendMetalComparisonHelpers(
        prelude, "diamond_skslcompat_lessThan", "<", false);
  }
  if (requirements.needsLessThanEqual) {
    appendMetalComparisonHelpers(
        prelude, "diamond_skslcompat_lessThanEqual", "<=", false);
  }
  if (requirements.needsGreaterThan) {
    appendMetalComparisonHelpers(
        prelude, "diamond_skslcompat_greaterThan", ">", false);
  }
  if (requirements.needsGreaterThanEqual) {
    appendMetalComparisonHelpers(
        prelude, "diamond_skslcompat_greaterThanEqual", ">=", false);
  }
  if (requirements.needsEqual) {
    appendMetalComparisonHelpers(
        prelude, "diamond_skslcompat_equal", "==", true);
  }
  if (requirements.needsNotEqual) {
    appendMetalComparisonHelpers(
        prelude, "diamond_skslcompat_notEqual", "!=", true);
  }

  prelude << "\n";
  return injectMetalCompatibilityPrelude(fixedSource, prelude.str());
}

// Captures structured error data directly from the Skia compiler.
class DiamondErrorReporter : public SkSL::ErrorReporter {
 public:
  void setSource(std::string_view source) {
#ifdef SK_GRAPHITE_ENABLED
    SkSL::ErrorReporter::setSource(source);
#endif
    source_ = source;
  }

  /// Sets the number of lines and bytes that were injected as a prefix.
  /// Error positions will be adjusted to hide the injected portion.
  void setInjectedPrefixInfo(int lineCount, size_t byteCount) {
    injectedLineCount_ = lineCount;
    injectedByteCount_ = byteCount;
  }

  const std::vector<ShaderError>& errors() const {
    return errors_;
  }

 protected:
  void handleError(std::string_view msg, SkSL::Position position) override {
    ShaderError err;
    err.message = std::string(msg);
    if (position.valid()) {
      int rawLine = position.line(source_);
      int rawStartOffset = position.startOffset();
      int rawEndOffset = position.endOffset();

      // Adjust line numbers and offsets to hide the injected prefix.
      // Only adjust if the error is in user code (after the prefix).
      if (rawLine > injectedLineCount_) {
        err.line = rawLine - injectedLineCount_;
      } else {
        // Error is in the injected prefix itself (shouldn't normally happen)
        err.line = 1;
      }

      // Adjust byte offsets
      if (rawStartOffset > static_cast<int>(injectedByteCount_)) {
        err.startOffset = rawStartOffset - static_cast<int>(injectedByteCount_);
      } else {
        err.startOffset = 0;
      }
      if (rawEndOffset > static_cast<int>(injectedByteCount_)) {
        err.endOffset = rawEndOffset - static_cast<int>(injectedByteCount_);
      } else {
        err.endOffset = 0;
      }
    } else {
      err.startOffset = -1;
      err.endOffset = -1;
      err.line = -1;
    }
    errors_.push_back(std::move(err));
  }

 private:
  std::string_view source_;
  std::vector<ShaderError> errors_;
  int injectedLineCount_ = 0;
  size_t injectedByteCount_ = 0;
};

// Classifies a SkSL Type into our UniformType enum.
UniformType classifyUniformType(const SkSL::Type& rawType, bool isColorLayout) {
  const SkSL::Type& type =
      rawType.isArray() ? rawType.componentType() : rawType;

  // layout(color) always produces Color
  if (isColorLayout) {
    return UniformType::Color;
  }

  // Child effect types (shader, colorFilter, blender)
  if (type.isEffectChild()) {
    auto typeKind = type.typeKind();
    if (typeKind == SkSL::Type::TypeKind::kShader) {
      return UniformType::Shader;
    }
    if (typeKind == SkSL::Type::TypeKind::kColorFilter) {
      return UniformType::ColorFilter;
    }
    if (typeKind == SkSL::Type::TypeKind::kBlender) {
      return UniformType::Blender;
    }
  }

  auto typeKind = type.typeKind();

  if (typeKind == SkSL::Type::TypeKind::kScalar) {
    auto name = std::string(type.displayName());
    if (name == "float") {
      return UniformType::Float;
    }
    if (name == "half") {
      return UniformType::Half;
    }
    if (name == "int" || name == "short") {
      return UniformType::Int;
    }
    return UniformType::Unknown;
  }

  if (typeKind == SkSL::Type::TypeKind::kVector) {
    auto scalarName = std::string(type.componentType().displayName());
    int cols = type.columns();

    if (scalarName == "float") {
      if (cols == 2) {
        return UniformType::Float2;
      }
      if (cols == 3) {
        return UniformType::Float3;
      }
      if (cols == 4) {
        return UniformType::Float4;
      }
    }
    if (scalarName == "half") {
      if (cols == 2) {
        return UniformType::Half2;
      }
      if (cols == 3) {
        return UniformType::Half3;
      }
      if (cols == 4) {
        return UniformType::Half4;
      }
    }
    if (scalarName == "int" || scalarName == "short") {
      if (cols == 2) {
        return UniformType::Int2;
      }
      if (cols == 3) {
        return UniformType::Int3;
      }
      if (cols == 4) {
        return UniformType::Int4;
      }
    }
    return UniformType::Unknown;
  }

  if (typeKind == SkSL::Type::TypeKind::kMatrix) {
    auto scalarName =
        std::string(type.componentType().componentType().displayName());
    int cols = type.columns();
    int rows = type.rows();

    bool isHalf = (scalarName == "half");
    if (cols == 2 && rows == 2) {
      return isHalf ? UniformType::Half2x2 : UniformType::Float2x2;
    }
    if (cols == 3 && rows == 3) {
      return isHalf ? UniformType::Half3x3 : UniformType::Float3x3;
    }
    if (cols == 4 && rows == 4) {
      return isHalf ? UniformType::Half4x4 : UniformType::Float4x4;
    }
    return UniformType::Unknown;
  }

  return UniformType::Unknown;
}

// Returns the Metal alignment for a vector of the given component count.
// float1 → 4, float2 → 8, float3/float4 → 16.
size_t metalVectorAlignment(int components) {
  switch (components) {
    case 1:
      return 4;
    case 2:
      return 8;
    case 3:
    case 4:
      return 16;
    default:
      return 4;
  }
}

// Returns the Metal alignment requirement for a uniform.
// For matrices, alignment is determined by the column vector type.
size_t metalAlignment(const UniformInfo& info) {
  if (info.rows > 1) {
    // Matrix: alignment = alignment of the column vector (which has `rows`
    // components). e.g. float3x3 columns are float3 → 16-byte aligned.
    return metalVectorAlignment(info.rows);
  }
  return metalVectorAlignment(info.columns);
}

// Rounds up offset to the given alignment.
size_t alignTo(size_t offset, size_t alignment) {
  return (offset + alignment - 1) & ~(alignment - 1);
}

// Checks if a variable has the uniform modifier.
bool isUniform(const SkSL::Variable& var) {
#ifdef SK_GRAPHITE_ENABLED
  return var.modifierFlags().isUniform();
#else
  return (var.modifiers().fFlags & SkSL::Modifiers::kUniform_Flag) != 0;
#endif
}

// Checks if a variable has the layout(color) flag.
bool hasColorLayout(const SkSL::Variable& var) {
#ifdef SK_GRAPHITE_ENABLED
  return (static_cast<int>(var.layout().fFlags) &
          static_cast<int>(SkSL::LayoutFlag::kColor)) != 0;
#else
  return (var.modifiers().fLayout.fFlags & SkSL::Layout::kColor_Flag) != 0;
#endif
}

struct ExtractedDeclarations {
  std::vector<UniformInfo> uniforms;
  std::vector<ChildInfo> children;
};

// Extracts uniform declarations and child effects from a compiled SKSL
// program.
ExtractedDeclarations extractDeclarations(const SkSL::Program& program) {
  ExtractedDeclarations result;
  size_t currentOffset = 0;
  int childIndex = 0;

  for (const auto* element : program.elements()) {
    if (!element->is<SkSL::GlobalVarDeclaration>()) {
      continue;
    }

    const auto& decl = element->as<SkSL::GlobalVarDeclaration>();
#ifdef SK_GRAPHITE_ENABLED
    const auto& varDecl = decl.varDeclaration();
    const auto& var = varDecl.var();
#else
    const auto& varDecl = decl.declaration()->as<SkSL::VarDeclaration>();
    const auto& var = varDecl.var();
#endif

    if (!isUniform(var)) {
      continue;
    }

    const SkSL::Type& type = var.type();

    // Skip samplers, textures, and other opaque types (not child effects)
    if (type.typeKind() == SkSL::Type::TypeKind::kSampler ||
        type.typeKind() == SkSL::Type::TypeKind::kTexture) {
      continue;
    }

    UniformType uniformType = classifyUniformType(type, hasColorLayout(var));

    // Child effects go to the children list, not the uniform buffer
    if (isChildEffectType(uniformType)) {
      ChildInfo child;
      child.name = std::string(var.name());
      child.type = uniformType;
      child.index = childIndex++;
      result.children.push_back(std::move(child));
      continue;
    }

    UniformInfo info;
    info.name = std::string(var.name());
    info.type = uniformType;
    info.columns = uniformColumns(info.type);
    info.rows = uniformRows(info.type);
    info.sizeInBytes = sizeOfUniformType(info.type);

    if (type.isArray()) {
      info.isArray = true;
      info.arrayCount = type.columns();
      info.sizeInBytes *= static_cast<size_t>(info.arrayCount);
    } else {
      info.isArray = false;
      info.arrayCount = 1;
    }

    // Compute offset with Metal alignment rules
    size_t alignment = metalAlignment(info);
    currentOffset = alignTo(currentOffset, alignment);
    info.offsetInBuffer = currentOffset;
    currentOffset += info.sizeInBytes;

    result.uniforms.push_back(std::move(info));
  }

  return result;
}

// Generates a Metal-compatible Uniforms struct definition string.
std::string generateUniformStruct(const std::vector<UniformInfo>& uniforms) {
  std::ostringstream out;
  out << "struct Uniforms {\n";
  for (const auto& u : uniforms) {
    out << "    " << metalTypeName(u.type);
    if (u.isArray) {
      out << "[" << u.arrayCount << "]";
    }
    out << " " << u.name << ";";
    out << "  // offset " << u.offsetInBuffer << "\n";
  }
  out << "} __attribute__((aligned(16)));\n";
  return out.str();
}

// Computes total uniform buffer size (aligned to 16 bytes).
size_t computeTotalSize(const std::vector<UniformInfo>& uniforms) {
  if (uniforms.empty()) {
    return 0;
  }
  const auto& last = uniforms.back();
  size_t rawSize = last.offsetInBuffer + last.sizeInBytes;
  return alignTo(rawSize, 16);
}

// Runs Skia's Metal codegen on a compiled program.
// For kRuntimeShader programs, we use PipelineStage::ConvertProgram() to
// transform the shader into a standalone Metal fragment shader that can be
// used with CAMetalLayer and Core Animation renderer.
MetalGenerationResult convertToMetal(
    [[maybe_unused]] SkSL::Compiler& compiler,
    SkSL::Program& program,
    const std::vector<UniformInfo>& uniforms) {
  if (gForceMetalGenerationFailureForTesting.load()) {
    return {};
  }

  MetalShaderOutput output;

  // Generate Metal fragment shader using PipelineStage::ConvertProgram
  // This transforms the runtime shader into a form we can wrap with Metal
  // boilerplate

  std::ostringstream metalCode;
  std::ostringstream functionBodies;

  // Metal shader header
  metalCode << "#include <metal_stdlib>\n";
  metalCode << "using namespace metal;\n\n";

  // Generate uniforms struct
  metalCode << generateUniformStruct(uniforms) << "\n";

  // Callbacks to capture the transformed shader code
  class MetalCallbacks : public SkSL::PipelineStage::Callbacks {
   public:
    explicit MetalCallbacks(std::ostringstream& functions)
        : functions_(functions) {}

    std::string getMangledName(const char* name) override {
      std::string mangled = std::string("_") + name;
      bool alreadyTracked = false;
      for (const auto& n : helperFunctionNames_) {
        if (n == mangled) {
          alreadyTracked = true;
          break;
        }
      }
      if (!alreadyTracked) {
        helperFunctionNames_.push_back(mangled);
      }
      return mangled;
    }

    void defineFunction(const char* declaration, const char* body, bool isMain)
        override {
      if (isMain) {
        mainDeclaration_ = declaration;
        mainBody_ = body;
      } else {
        std::string decl = addUniformsParameter(declaration);
        std::string processedBody =
            rewriteMutableGlobalReferences(addUniformsToCallSites(body));
        functions_ << decl << " {\n" << processedBody << "}\n\n";
      }
    }

    void declareFunction(const char* declaration) override {
      std::string decl = addUniformsParameter(declaration);
      functions_ << decl << ";\n";
    }

    void defineStruct(const char* definition) override {
      functions_ << definition << "\n";
    }

    // Metal forbids program-scope variables outside the constant address space,
    // so we do not emit globals inline here. Instead we categorize them and let
    // convertToMetal() emit constants and the Globals struct in the right
    // place.
    void declareGlobal(const char* declaration) override {
      std::string decl(declaration);
      if (isConstGlobalDeclaration(decl)) {
        constantGlobalDecls_.push_back(constToConstantAddressSpace(decl));
        return;
      }
      mutableGlobalDecls_.push_back(decl);
      std::string name = globalVariableName(decl);
      if (!name.empty()) {
        mutableGlobalNames_.push_back(name);
      }
    }

    std::string declareUniform(const SkSL::VarDeclaration* decl) override {
      // Map uniform to our Uniforms struct
      std::string name(decl->var().name());
      return "uniforms." + name;
    }

    std::string sampleShader(int index, std::string coords) override {
      // Only the built-in child texture is supported in this stack.
      if (index == 0) {
        return "float4(iImage1Texture.sample(iImage1Sampler, float2(((" +
            coords + ").x) / uniforms.iResolution.x, 1.0 - (((" + coords +
            ").y) / uniforms.iResolution.y))))";
      }
      return "half4(0.0)";
    }

    std::string sampleColorFilter(int index, std::string color) override {
      // Child color filters not supported yet - pass through
      return color;
    }

    std::string sampleBlender(int index, std::string src, std::string dst)
        override {
      // Child blenders not supported yet - return src
      return src;
    }

    std::string toLinearSrgb(std::string color) override {
      // Simplified sRGB to linear conversion
      return "pow(" + color + ", half4(2.2))";
    }

    std::string fromLinearSrgb(std::string color) override {
      // Simplified linear to sRGB conversion
      return "pow(" + color + ", half4(1.0/2.2))";
    }

    const std::string& mainDeclaration() const {
      return mainDeclaration_;
    }
    const std::string& mainBody() const {
      return mainBody_;
    }

    // Returns the main body with uniforms arguments added to helper function
    // calls and mutable global references redirected through the local Globals
    // instance.
    std::string processedMainBody() const {
      return rewriteMutableGlobalReferences(addUniformsToCallSites(mainBody_));
    }

    // Program-scope `const` globals promoted to Metal's constant address space.
    const std::vector<std::string>& constantGlobalDeclarations() const {
      return constantGlobalDecls_;
    }
    // Declarations for mutable globals that must be moved into a Globals
    // struct.
    const std::vector<std::string>& mutableGlobalDeclarations() const {
      return mutableGlobalDecls_;
    }
    bool hasMutableGlobals() const {
      return !mutableGlobalNames_.empty();
    }

   private:
    // Adds the generated runtime resources to a function declaration.
    std::string addUniformsParameter(const std::string& declaration) const {
      auto closeParen = declaration.rfind(')');
      if (closeParen == std::string::npos) {
        return declaration;
      }
      auto openParen = declaration.rfind('(', closeParen);
      if (openParen == std::string::npos) {
        return declaration;
      }
      bool hasParams = false;
      for (size_t i = openParen + 1; i < closeParen; ++i) {
        if (declaration[i] != ' ' && declaration[i] != '\t' &&
            declaration[i] != '\n' && declaration[i] != '\r') {
          hasParams = true;
          break;
        }
      }
      std::string runtimeParams =
          "constant Uniforms& uniforms, texture2d<half> iImage1Texture, "
          "sampler iImage1Sampler";
      if (hasMutableGlobals()) {
        runtimeParams += ", thread Globals& _globals";
      }
      std::string result = declaration.substr(0, closeParen);
      result += hasParams ? ", " + runtimeParams : runtimeParams;
      result += declaration.substr(closeParen);
      return result;
    }

    // Adds the generated runtime resources to all helper function call sites.
    std::string addUniformsToCallSites(const std::string& code) const {
      std::string result = code;
      bool includeGlobals = hasMutableGlobals();
      for (const auto& funcName : helperFunctionNames_) {
        result = addUniformsArgument(result, funcName, includeGlobals);
      }
      return result;
    }

    // Redirects every reference to a mutable global through the thread-local
    // Globals instance: "_points[i]" -> "_globals._points[i]". Names are
    // uniquely mangled identifiers, so a word-boundary match is unambiguous.
    std::string rewriteMutableGlobalReferences(const std::string& code) const {
      if (mutableGlobalNames_.empty()) {
        return code;
      }
      std::string result = code;
      for (const auto& name : mutableGlobalNames_) {
        result = std::regex_replace(
            result, std::regex("\\b" + name + "\\b"), "_globals." + name);
      }
      return result;
    }

    // Finds all calls to funcName and adds the generated runtime resources as
    // the last arguments.
    static std::string addUniformsArgument(
        const std::string& code,
        const std::string& funcName,
        bool includeGlobals) {
      std::string result;
      size_t pos = 0;
      std::string pattern = funcName + "(";
      while (pos < code.size()) {
        size_t found = code.find(pattern, pos);
        if (found == std::string::npos) {
          result += code.substr(pos);
          break;
        }
        // Word boundary check: preceding char must not be alphanumeric or '_'
        if (found > 0) {
          char prev = code[found - 1];
          bool isWordChar = (prev >= 'a' && prev <= 'z') ||
              (prev >= 'A' && prev <= 'Z') || (prev >= '0' && prev <= '9') ||
              prev == '_';
          if (isWordChar) {
            result += code.substr(pos, found + 1 - pos);
            pos = found + 1;
            continue;
          }
        }
        size_t openParen = found + funcName.size();
        result += code.substr(pos, openParen - pos);
        int depth = 0;
        size_t i = openParen;
        while (i < code.size()) {
          if (code[i] == '(') {
            depth++;
          } else if (code[i] == ')') {
            depth--;
            if (depth == 0) {
              break;
            }
          }
          i++;
        }
        if (i >= code.size()) {
          result += code.substr(openParen);
          pos = code.size();
          break;
        }
        std::string args = code.substr(openParen + 1, i - openParen - 1);
        bool hasArgs = false;
        for (char c : args) {
          if (c != ' ' && c != '\t' && c != '\n' && c != '\r') {
            hasArgs = true;
            break;
          }
        }
        std::string runtimeArgs = "uniforms, iImage1Texture, iImage1Sampler";
        if (includeGlobals) {
          runtimeArgs += ", _globals";
        }
        result += "(";
        result += args;
        if (hasArgs) {
          result += ", " + runtimeArgs;
        } else {
          result += runtimeArgs;
        }
        result += ")";
        pos = i + 1;
      }
      return result;
    }

    std::ostringstream& functions_;
    std::string mainDeclaration_;
    std::string mainBody_;
    std::vector<std::string> helperFunctionNames_;
    // Program-scope `const` globals, already rewritten into Metal's constant
    // address space.
    std::vector<std::string> constantGlobalDecls_;
    // Mutable globals (declarations and names) collected into the Globals
    // struct.
    std::vector<std::string> mutableGlobalDecls_;
    std::vector<std::string> mutableGlobalNames_;
  };

  MetalCallbacks callbacks(functionBodies);

  // Name used for the fragment coordinate input throughout the generated Metal.
  // PipelineStage substitutes every reference to the main-coords builtin with
  // this string, so it doubles as the parameter name on sksl_main(). We give it
  // a Diamond-namespaced name (rather than the bare GLSL-idiomatic "fragCoord")
  // so it cannot collide with a user-declared local or parameter named
  // "fragCoord", which would otherwise produce a Metal redefinition error.
  constexpr const char* kMainCoordsName = "diamond_sksl_fragCoord";

  // Transform the runtime shader
  SkSL::PipelineStage::ConvertProgram(
      program,
      kMainCoordsName, // sampleCoords - the coordinate input
      "half4(1.0)", // inputColor - default white (not used in most shaders)
      "half4(0.0)", // destColor - for blenders (not used)
      &callbacks);

  if (!containsNonWhitespace(callbacks.mainDeclaration()) ||
      !containsNonWhitespace(callbacks.mainBody())) {
    MetalGenerationResult result;
    result.failureMessage =
        "Shader is missing a valid main(float2 fragCoord) entrypoint. "
        "This can happen when the shader source is truncated or a block "
        "comment is left open.";
    return result;
  }

  // Emit program-scope `const` globals in Metal's constant address space, and
  // gather any mutable globals into a Globals struct. Both must precede the
  // helper functions that reference them.
  for (const auto& constantGlobal : callbacks.constantGlobalDeclarations()) {
    metalCode << constantGlobal << ";\n";
  }
  if (callbacks.hasMutableGlobals()) {
    metalCode << "struct Globals {\n";
    for (const auto& decl : callbacks.mutableGlobalDeclarations()) {
      metalCode << "  " << decl << ";\n";
    }
    metalCode << "};\n";
  }
  metalCode << "\n";

  // Add helper functions
  metalCode << functionBodies.str();

  // Generate the Metal fragment function
  metalCode << "// Transformed main function from SKSL\n";
  metalCode << "static half4 sksl_main(float2 " << kMainCoordsName
            << ", constant Uniforms& uniforms, texture2d<half> "
               "iImage1Texture, sampler iImage1Sampler) {\n";
  // SkSL zero-initializes globals; mirror that for the thread-local Globals
  // instance that helper functions mutate by reference.
  if (callbacks.hasMutableGlobals()) {
    metalCode << "Globals _globals = {};\n";
  }
  metalCode << callbacks.processedMainBody();
  metalCode << "}\n\n";

  // Generate the Metal fragment shader entry point
  metalCode << "fragment half4 fragmentMain(\n";
  metalCode << "    float4 position [[position]],\n";
  metalCode << "    constant Uniforms& uniforms [[buffer(0)]],\n";
  metalCode << "    texture2d<half> iImage1Texture [[texture(0)]],\n";
  metalCode << "    sampler iImage1Sampler [[sampler(0)]]) {\n";
  metalCode << "    float2 " << kMainCoordsName << " = position.xy;\n";
  metalCode << "    return sksl_main(" << kMainCoordsName
            << ", uniforms, iImage1Texture, iImage1Sampler);\n";
  metalCode << "}\n";

  output.metalSource =
      fixMetalIntrinsicCompatibility(fixMetalSwizzleCompoundAssignment(
          normalizeMetalPrecisionToFloat(metalCode.str())));
  output.uniforms = uniforms;
  output.uniformStructSource = generateUniformStruct(uniforms);
  output.totalUniformBufferSize = computeTotalSize(uniforms);

  MetalGenerationResult result;
  result.output = std::move(output);
  return result;
}

} // namespace

CompilationResult SKSLShaderCompiler::compile(const std::string& skslSource) {
  CompilationResult result;
  result.success = false;

  // Create compiler — API differs by Skia version
#ifdef SK_GRAPHITE_ENABLED
  SkSL::Compiler compiler;
  SkSL::ProgramSettings settings;
#else
  SkSL::ShaderCaps caps;
  SkSL::Compiler compiler(&caps);
  SkSL::ProgramSettings settings;
#endif

  // Parse //@origami annotations from the original source before we inject
  // built-in declarations (annotations reference user uniforms, not built-ins).
  result.annotations = parseUniformAnnotations(skslSource);

  // Inject built-in declarations at the start of the source.
  std::string augmentedSource =
      std::string(kBuiltinDeclarationPrefix) + skslSource;

  // Set up custom error reporter for structured error capture
  DiamondErrorReporter errorReporter;
  errorReporter.setSource(augmentedSource);
  errorReporter.setInjectedPrefixInfo(
      kBuiltinDeclarationPrefixLineCount, kBuiltinDeclarationPrefix.size());
  compiler.context().fErrors = &errorReporter;

  // Parse and compile
  auto program = compiler.convertProgram(
      SkSL::ProgramKind::kRuntimeShader, augmentedSource, settings);

  if (!program) {
    result.errors = errorReporter.errors();
    if (result.errors.empty()) {
      result.errors.push_back({-1, -1, -1, compiler.errorText(false)});
    }
    return result;
  }

  // Extract uniforms and children from the compiled program
  auto declarations = extractDeclarations(*program);

  // Convert to Metal FIRST, before we filter the uniforms.
  // This ensures all uniforms (including built-ins) are in the Metal output.
  auto metalGenerationResult =
      convertToMetal(compiler, *program, declarations.uniforms);
  result.metalOutput = std::move(metalGenerationResult.output);
  if (!result.metalOutput.has_value()) {
    std::string errorMessage =
        "Origami failed to generate Metal from valid SkSL. This is an "
        "internal shader compiler bug; please report it to the Origami team.";
    if (metalGenerationResult.failureMessage.has_value()) {
      errorMessage = *metalGenerationResult.failureMessage;
    }
    result.errors.push_back({-1, -1, -1, std::move(errorMessage)});
    return result;
  }

  // Filter out built-in uniforms from the user-facing list.
  // Built-in uniforms (like iResolution) are set automatically by the
  // renderers and should not appear in the Editor's inspector UI.
  std::vector<UniformInfo> userUniforms;
  for (const auto& uniform : declarations.uniforms) {
    if (!isBuiltinUniform(uniform.name)) {
      userUniforms.push_back(uniform);
    }
  }
  result.uniforms = std::move(userUniforms);
  std::vector<ChildInfo> userChildren;
  int visibleChildIndex = 0;
  for (const auto& child : declarations.children) {
    if (!isBuiltinChild(child.name)) {
      ChildInfo visibleChild = child;
      visibleChild.index = visibleChildIndex++;
      userChildren.push_back(std::move(visibleChild));
    }
  }
  result.children = std::move(userChildren);

  result.success = true;
  return result;
}

void SKSLShaderCompiler::setForceMetalGenerationFailureForTesting(
    bool shouldFail) {
  gForceMetalGenerationFailureForTesting.store(shouldFail);
}

bool SKSLShaderCompiler::areUniformsEqual(
    const std::vector<UniformInfo>& a,
    const std::vector<UniformInfo>& b) {
  if (a.size() != b.size()) {
    return false;
  }
  for (size_t i = 0; i < a.size(); ++i) {
    if (a[i].name != b[i].name || a[i].type != b[i].type ||
        a[i].isArray != b[i].isArray || a[i].arrayCount != b[i].arrayCount) {
      return false;
    }
  }
  return true;
}

} // namespace diamond::shadercore
