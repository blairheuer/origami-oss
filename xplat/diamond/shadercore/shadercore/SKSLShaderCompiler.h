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

#include <optional>
#include <string>
#include <string_view>
#include <unordered_map>
#include <vector>

namespace diamond::shadercore {

// Built-in declarations that are automatically injected into all shaders.
// These are prepended to user shader source before compilation.
//
// Standard uniforms:
//   iResolution - Layer size in pixels (width, height, 0)
// Standard child shaders:
//   iImage1 - Child subtree texture sampled by the renderer
//
// The third component of iResolution is reserved for future use (e.g., scale).
constexpr std::string_view kBuiltinDeclarationPrefix =
    "uniform float3 iResolution;\n"
    "uniform shader iImage1;\n";
constexpr int kBuiltinDeclarationPrefixLineCount = 2;

/// Returns true if the uniform name is a built-in that should be hidden
/// from the user-facing uniform inspector.
inline bool isBuiltinUniform(const std::string& name) {
  return name == "iResolution";
}

/// Returns true if the child effect name is a built-in that should be hidden
/// from the user-facing child inspector.
inline bool isBuiltinChild(const std::string& name) {
  return name == "iImage1";
}

/// A single compilation error with position info.
struct ShaderError {
  int line; // 1-based line number
  int startOffset; // byte offset into source
  int endOffset; // byte offset end
  std::string message;
};

/// All SKSL types that can appear as uniforms in a runtime effect.
///
/// Data uniforms (go into the uniform buffer):
///   float, float2..4, half, half2..4, int, int2..4,
///   float2x2/3x3/4x4, half2x2/3x3/4x4.
///   Color is a layout(color) float4.
///
/// Child effects (bound as separate resources, NOT in the uniform buffer):
///   shader, colorFilter, blender.
///   These are declared as `uniform` in SKSL but represent Skia pipeline
///   stages that are sampled/composed, not plain data.
///
/// Note: bool, uint, and non-square matrices are NOT valid as uniforms
/// in SKSL runtime effects — the SkSL compiler rejects them.
enum class UniformType {
  // Float scalars and vectors
  Float,
  Float2,
  Float3,
  Float4,

  // Half-precision float (promoted to float in Metal uniform buffers)
  Half,
  Half2,
  Half3,
  Half4,

  // Signed integers
  Int,
  Int2,
  Int3,
  Int4,

  // Float matrices (square only in runtime effects)
  Float2x2,
  Float3x3,
  Float4x4,

  // Half matrices (promoted to float matrices in Metal)
  Half2x2,
  Half3x3,
  Half4x4,

  // Color — layout(color) uniform float4. Premultiplied sRGB.
  Color,

  // Child effect types — declared as `uniform` in SKSL but bound as
  // separate resources. They do NOT contribute to the uniform buffer.
  Shader,
  ColorFilter,
  Blender,

  Unknown,
};

/// Returns true if this type is a child effect (shader/colorFilter/blender).
inline bool isChildEffectType(UniformType type) {
  return type == UniformType::Shader || type == UniformType::ColorFilter ||
      type == UniformType::Blender;
}

/// Returns the SKSL display name for a uniform type.
/// e.g. Float4 → "float4", Color → "float4", Half → "half",
///      Shader → "shader".
std::string skslTypeName(UniformType type);

/// Returns the Metal type name for a data uniform type.
/// e.g. Float4 → "float4", Half → "float", Int → "int".
/// Returns empty string for child effect types (no Metal representation).
std::string metalTypeName(UniformType type);

/// Returns the number of columns for a data uniform type.
/// Returns 0 for child effect types.
int uniformColumns(UniformType type);

/// Returns the number of rows for a uniform type (1 for non-matrix types).
/// Returns 0 for child effect types.
int uniformRows(UniformType type);

/// Returns the size in bytes for a single element of this data uniform type.
/// Returns 0 for child effect types.
size_t sizeOfUniformType(UniformType type);

/// Metadata about a single data uniform declared in SKSL.
/// Only represents types that go into the uniform buffer.
struct UniformInfo {
  std::string name;
  UniformType type;
  int columns;
  int rows;
  size_t sizeInBytes;
  size_t offsetInBuffer;
  bool isArray;
  int arrayCount;
};

/// Metadata about a child effect declared in SKSL (shader, colorFilter,
/// blender). These are bound as separate resources, not part of the uniform
/// buffer.
struct ChildInfo {
  std::string name;
  UniformType type; // Shader, ColorFilter, or Blender
  int index; // sequential index in children list
};

/// Editor-facing metadata parsed from `//@origami` annotation comments.
///
/// These annotations live in SkSL source comments and are invisible to the
/// SkSL compiler. They let shader authors specify default values, value
/// ranges, and UI type hints so the Origami editor can present a useful
/// starting state instead of all-zeros.
///
/// Example:
///   //@origami default: 0.04, min: 0, max: 0.2, type: progress
///   uniform float fractionalWidthOfPixel;
struct UniformAnnotation {
  std::vector<double> defaultValue; // empty if not specified
  std::optional<double> minValue;
  std::optional<double> maxValue;
  std::string uiType; // "progress", "bool", "angle", etc. Empty if not set.
};

/// Parses `//@origami` annotation comments from SkSL source.
/// Returns a map from uniform name to its annotation. Annotations are
/// associated with the uniform declaration on the next non-empty,
/// non-comment line after the annotation comment.
///
/// This is a pure text operation — it does not require SkSL compilation.
std::unordered_map<std::string, UniformAnnotation> parseUniformAnnotations(
    const std::string& skslSource);

/// The result of SKSL to Metal conversion.
struct MetalShaderOutput {
  std::string metalSource; // Full Metal fragment shader source
  std::string uniformStructSource; // Just the "struct Uniforms { ... }" portion
  std::vector<UniformInfo> uniforms; // Ordered uniforms with offsets
  size_t totalUniformBufferSize; // Total aligned size of the struct
};

/// Result of compilation.
struct CompilationResult {
  bool success;
  std::vector<ShaderError> errors; // Populated on failure
  std::vector<UniformInfo> uniforms; // Data uniforms (on success)
  std::vector<ChildInfo> children; // Child effects (on success)
  std::optional<MetalShaderOutput> metalOutput; // Populated on success

  /// Annotations parsed from //@origami comments, keyed by uniform name.
  /// Populated regardless of compilation success (annotations are parsed
  /// from source text, not from the compiled program).
  std::unordered_map<std::string, UniformAnnotation> annotations;
};

/// Compiles SKSL (Skia Shader Language) source and produces:
/// - Structured errors with line/offset info (on failure)
/// - Extracted data uniforms with type info (on success)
/// - Extracted child effects (shader, colorFilter, blender) (on success)
/// - Metal fragment shader source with a generated Uniforms struct (on success)
///
/// Usage:
///   auto result = SKSLShaderCompiler::compile(skslSource);
///   if (!result.success) { /* inspect result.errors */ }
///   else { /* use result.uniforms, result.children, result.metalOutput */ }
///
class SKSLShaderCompiler {
 public:
  /// Compile SKSL source. Returns errors on failure, or uniforms + children +
  /// Metal shader output on success. All work is done in this single call.
  static CompilationResult compile(const std::string& skslSource);

  /// Test-only hook to force the Metal generation stage to fail after SkSL
  /// compilation succeeds. This exists so unit tests can validate the compile
  /// contract without depending on Metal runtime availability.
  static void setForceMetalGenerationFailureForTesting(bool shouldFail);

  /// Compare two uniform lists to detect interface changes.
  /// Compares name, type, array status — the fields that affect a patch's
  /// external interface. Ignores offset/size (derived).
  static bool areUniformsEqual(
      const std::vector<UniformInfo>& a,
      const std::vector<UniformInfo>& b);
};

} // namespace diamond::shadercore
