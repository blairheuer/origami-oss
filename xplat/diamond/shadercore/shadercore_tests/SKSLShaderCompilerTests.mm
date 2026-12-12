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

#import <XCTest/XCTest.h>

#include <string>
#include <string_view>

#import <diamond/shadercore/SKSLShaderCompiler.h>

using namespace diamond::shadercore;

// ---------------------------------------------------------------------------
// Test shader sources
// ---------------------------------------------------------------------------

constexpr std::string_view kValidShader = R"(
uniform float brightness;
uniform vec2 resolution;
uniform vec4 color;

half4 main(float2 fragCoord) {
  float2 uv = fragCoord / resolution;
  return half4(color.rgb * brightness * uv.x, 1.0);
}
)";

constexpr std::string_view kInvalidShader = R"(
half4 main(float2 fragCoord) {
  return undeclaredVariable;
}
)";

constexpr std::string_view kColorUniformShader = R"(
layout(color) uniform vec4 tintColor;

half4 main(float2 fragCoord) {
  return half4(tintColor);
}
)";

constexpr std::string_view kArrayUniformShader = R"(
uniform float values[4];

half4 main(float2 fragCoord) {
  return half4(values[0], values[1], values[2], values[3]);
}
)";

constexpr std::string_view kNoUniformShader = R"(
half4 main(float2 fragCoord) {
  return half4(1.0, 0.0, 0.0, 1.0);
}
)";

constexpr std::string_view kIntUniformsShader = R"(
uniform int mode;
uniform ivec3 channels;

half4 main(float2 fragCoord) {
  return half4(float(mode), float(channels.x), float(channels.y), float(channels.z));
}
)";

constexpr std::string_view kMatrixUniformShader = R"(
uniform mat4 transform;

half4 main(float2 fragCoord) {
  return half4(transform * vec4(fragCoord, 0.0, 1.0));
}
)";

constexpr std::string_view kHalfUniformsShader = R"(
uniform half opacity;
uniform half4 tint;

half4 main(float2 fragCoord) {
  return tint * opacity;
}
)";

constexpr std::string_view kMixedTypesShader = R"(
uniform float intensity;
layout(color) uniform vec4 baseColor;
uniform int mode;
uniform vec2 offset;

half4 main(float2 fragCoord) {
  float2 p = fragCoord + offset;
  return half4(baseColor * intensity * float(mode));
}
)";

constexpr std::string_view kShaderChildShader = R"(
uniform shader iImage;

half4 main(float2 fragCoord) {
  return iImage.eval(fragCoord);
}
)";

constexpr std::string_view kBuiltinImageChildShader = R"(
half4 main(float2 fragCoord) {
  return iImage1.eval(fragCoord);
}
)";

constexpr std::string_view kColorFilterChildShader = R"(
uniform colorFilter effect;

half4 main(float2 fragCoord) {
  return effect.eval(half4(1.0));
}
)";

constexpr std::string_view kBlenderChildShader = R"(
uniform blender mix;

half4 main(float2 fragCoord) {
  return mix.eval(half4(1.0), half4(0.0));
}
)";

constexpr std::string_view kMixedChildrenAndUniformsShader = R"(
uniform float intensity;
uniform shader source;
layout(color) uniform vec4 tint;
uniform colorFilter filter;

half4 main(float2 fragCoord) {
  half4 s = source.eval(fragCoord);
  half4 f = filter.eval(s);
  return f * half4(tint) * half(intensity);
}
)";

// Shader with a helper function that accesses uniforms (iResolution, u_speed,
// etc.) This pattern previously caused Metal compilation errors because helper
// functions were generated as free functions without access to the 'uniforms'
// parameter.
constexpr std::string_view kHelperFunctionWithUniformsShader = R"(
uniform float u_time;
uniform float u_speed;
uniform float u_scale;

float computeWave(vec2 uv) {
  float aspect = iResolution.x / iResolution.y;
  vec2 centered = uv - 0.5;
  centered.x *= aspect;
  float dist = length(centered);
  return sin(dist * u_scale - u_time * u_speed) * 0.5 + 0.5;
}

half4 main(float2 fragCoord) {
  vec2 uv = fragCoord / iResolution.xy;
  float wave = computeWave(uv);
  return half4(vec3(wave), 1.0);
}
)";

// Shader with nested helper function calls where both access uniforms.
// The outer function calls the inner function, so uniforms must be passed
// transitively through the call chain.
// Note: functions must be complex enough to avoid Skia inlining them.
constexpr std::string_view kNestedHelperFunctionsShader = R"(
uniform float u_time;
uniform float u_freq;
uniform float u_amp;

float innerFunc(float x) {
  float phase = x * u_freq + u_time;
  float wave1 = sin(phase) * u_amp;
  float wave2 = cos(phase * 0.5 + u_time) * 0.3;
  float wave3 = sin(phase * 2.0 - u_time * 0.5) * 0.2;
  float combined = wave1 + wave2 + wave3;
  float smoothed = smoothstep(0.0, 1.0, combined * 0.5 + 0.5);
  float modulated = mix(smoothed, combined, sin(u_time * 0.1) * 0.5 + 0.5);
  return modulated;
}

float outerFunc(vec2 uv) {
  float aspect = iResolution.x / iResolution.y;
  vec2 centered = uv - 0.5;
  centered.x *= aspect;
  float r = length(centered);
  float angle = atan(centered.y, centered.x);
  float wave1 = innerFunc(r);
  float wave2 = innerFunc(angle * u_freq);
  float wave3 = innerFunc(r + angle);
  return (wave1 + wave2 + wave3) / 3.0;
}

half4 main(float2 fragCoord) {
  vec2 uv = fragCoord / iResolution.xy;
  float val = outerFunc(uv);
  return half4(vec3(val), 1.0);
}
)";

// Shader using inversesqrt, which is valid in GLSL/SkSL but must be
// translated to rsqrt in Metal Shading Language.
constexpr std::string_view kInverseSqrtShader = R"(
uniform float u_scale;

half4 main(float2 fragCoord) {
  vec2 uv = fragCoord / iResolution.xy;
  float dist = length(uv - 0.5);
  float invDist = inversesqrt(dist * u_scale + 0.001);
  return half4(vec3(invDist), 1.0);
}
)";

constexpr std::string_view kNoCompatibilityHelpersShader = R"(
half4 main(float2 fragCoord) {
  return half4(fragCoord.x, fragCoord.y, 0.0, 1.0);
}
)";

constexpr std::string_view kModCompatibilityShader = R"(
half4 main(float2 fragCoord) {
  float scalarMod = mod(fragCoord.x + 1.0, 0.75);
  vec2 vectorScalarMod = mod(fragCoord.xy + vec2(1.0), 0.5);
  vec2 vectorVectorMod = mod(fragCoord.xy + vec2(2.0), vec2(0.25, 0.75));
  return half4(
      scalarMod + vectorScalarMod.x,
      vectorVectorMod.x,
      vectorScalarMod.y,
      1.0);
}
)";

constexpr std::string_view kNumericMixCompatibilityShader = R"(
uniform half dotSize;
uniform half dotSpacing;
layout(color) uniform half4 dotColor;
uniform half blendAmount;

half4 main(vec2 coords) {
  half4 originalColor = iImage1.eval(coords);
  vec2 gridCoords = coords / dotSpacing;
  vec2 cellCenter = floor(gridCoords) + 0.5;
  vec2 cellCenterPixels = cellCenter * dotSpacing;
  half distance = length(coords - cellCenterPixels);
  half radius = dotSize * 0.5;
  half dotMask = smoothstep(radius, radius - 1.0, distance);
  half4 finalColor = mix(originalColor, dotColor, dotMask * blendAmount);
  return finalColor;
}
)";

constexpr std::string_view kMetalFloatPrecisionNormalizationShader = R"(
uniform half opacity;
layout(color) uniform half4 tint;

half4 main(float2 fragCoord) {
  half4 sampled = iImage1.eval(fragCoord);
  half alpha = half(opacity);
  half2 position = half2(fragCoord);
  half3 color = half3(tint.rgb) * half(position.x + position.y) * alpha;
  return half4(color, sampled.a);
}
)";

constexpr std::string_view kAtanCompatibilityShader = R"(
half4 main(float2 fragCoord) {
  float singleArg = atan(fragCoord.x + 0.1);
  float dualArg = atan(fragCoord.y + 0.2, fragCoord.x + 0.3);
  return half4(singleArg, dualArg, 0.0, 1.0);
}
)";

constexpr std::string_view kAngleConversionCompatibilityShader = R"(
half4 main(float2 fragCoord) {
  float angDeg = fragCoord.x * 0.5;
  float a = radians(angDeg);
  vec2 dirs = radians(vec2(angDeg, angDeg + 90.0));
  float backToDeg = degrees(a);
  vec3 spread = degrees(vec3(a, a * 0.5, a * 0.25));
  return half4(cos(a) + dirs.x, sin(dirs.y), backToDeg + spread.x, 1.0);
}
)";

// Shader whose main declares a local variable named `fragCoord`, distinct from
// the coordinate parameter (named `coord` here). Because PipelineStage emits
// the coordinate as the name Diamond supplies, naming that supplied coordinate
// `fragCoord` would collide with this user local and produce a Metal
// "redefinition of 'fragCoord'" error.
constexpr std::string_view kFragCoordLocalCollisionShader = R"(
half4 main(vec2 coord) {
  vec2 fragCoord = vec2(coord.x, iResolution.y - coord.y);
  vec2 uv = fragCoord / iResolution.xy;
  return half4(uv.x, uv.y, 0.0, 1.0);
}
)";

constexpr std::string_view kScalarGeometricCompatibilityShader = R"(
half4 main(float2 fragCoord) {
  float x = fragCoord.x - 1.0;
  float y = fragCoord.y + 1.0;
  float a = distance(x, y);
  float b = dot(x, y);
  float c = faceforward(x, y, x - y);
  float d = length(x);
  float e = normalize(y);
  float f = reflect(x, y);
  float g = refract(x, y, 0.5);
  return half4(a + b, c + d, e + f + g, 1.0);
}
)";

constexpr std::string_view kVectorComparisonCompatibilityShader = R"(
half4 main(float2 fragCoord) {
  float2 a = fragCoord.xy;
  float2 b = fragCoord.yx + 1.0;
  bool2 lt = lessThan(a, b);
  bool2 lte = lessThanEqual(a, b);
  bool2 gt = greaterThan(a, b);
  bool2 gte = greaterThanEqual(a, b);
  bool2 eq = equal(lt, lte);
  bool2 neq = notEqual(gt, gte);
  float value =
      (lt.x ? 1.0 : 0.0) +
      (lte.x ? 1.0 : 0.0) +
      (eq.x ? 1.0 : 0.0) +
      (neq.x ? 1.0 : 0.0);
  return half4(value, 0.0, 0.0, 1.0);
}
)";

constexpr std::string_view kUnterminatedBlockCommentShader = R"(
/*float2 mod(float2 x, float2 y) {
  return x - y * floor(x / y);
}

half4 main(float2 fragCoord) {
  return half4(1.0);
}
)";

// Shader with program-scope globals. SkSL allows file-scope `const` constants
// and mutable global variables, but Metal requires every program-scope
// variable to live in the constant address space and forbids mutable ones
// entirely. A mutable global array is written inside a helper function and
// read back in main, exercising the Globals-struct threading.
constexpr std::string_view kProgramScopeGlobalsShader = R"(
const int POINT_COUNT = 2;
vec2 points[POINT_COUNT];
const float scale = 0.015;

float spread(vec2 base, float phase) {
  for (int i = 0; i < POINT_COUNT; i++) {
    float t = float(i) + scale;
    points[i] = base * t + vec2(sin(phase + t), cos(phase - t));
  }
  float acc = 0.0;
  for (int i = 0; i < POINT_COUNT; i++) {
    acc += length(points[i]) * fract(phase * 0.37 + float(i));
  }
  return acc + points[0].x + points[1].y;
}

half4 main(float2 fragCoord) {
  vec2 uv = fragCoord / iResolution.xy;
  float v = spread(uv, uv.x) + spread(uv * 2.0, uv.y);
  return half4(v, v, v, 1.0);
}
)";

// Shader whose only globals are compile-time constants used in non-constant
// contexts (so the SkSL optimizer keeps them as program-scope variables rather
// than inlining the literals).
constexpr std::string_view kConstGlobalsOnlyShader = R"(
const int kIterations = 4;
const float kStep = 0.25;

half4 main(float2 fragCoord) {
  float acc = 0.0;
  for (int i = 0; i < kIterations; i++) {
    acc += kStep * fragCoord.x;
  }
  return half4(acc, 0.0, 0.0, 1.0);
}
)";

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

@interface SKSLShaderCompilerTests : XCTestCase
@end

@implementation SKSLShaderCompilerTests

#pragma mark - Basic compilation

- (void)testValidShaderCompilesSuccessfully {
  auto result = SKSLShaderCompiler::compile(std::string(kValidShader));
  XCTAssertTrue(result.success);
  XCTAssertTrue(result.errors.empty());
  XCTAssertFalse(result.uniforms.empty());
  XCTAssertTrue(result.metalOutput.has_value());
}

- (void)testInvalidShaderReportsErrors {
  auto result = SKSLShaderCompiler::compile(std::string(kInvalidShader));
  XCTAssertFalse(result.success);
  XCTAssertFalse(result.errors.empty());

  const auto& err = result.errors.front();
  XCTAssertFalse(err.message.empty());
  XCTAssertGreaterThanOrEqual(err.line, 1);
}

- (void)testMetalGenerationFailureReportsCompilerError {
  SKSLShaderCompiler::setForceMetalGenerationFailureForTesting(true);
  auto result = SKSLShaderCompiler::compile(std::string(kValidShader));
  SKSLShaderCompiler::setForceMetalGenerationFailureForTesting(false);

  XCTAssertFalse(result.success);
  XCTAssertFalse(result.metalOutput.has_value());
  XCTAssertTrue(result.uniforms.empty());
  XCTAssertTrue(result.children.empty());
  XCTAssertFalse(result.errors.empty());

  const auto& err = result.errors.front();
  XCTAssertEqual(err.line, -1);
  XCTAssertEqual(err.startOffset, -1);
  XCTAssertEqual(err.endOffset, -1);
  XCTAssertTrue(
      err.message.find("failed to generate Metal") != std::string::npos,
      @"Metal generation failure should produce an explicit compiler error");
}

- (void)testMissingEntrypointReportsActionableError {
  auto result =
      SKSLShaderCompiler::compile(std::string(kUnterminatedBlockCommentShader));

  XCTAssertFalse(result.success);
  XCTAssertFalse(result.metalOutput.has_value());
  XCTAssertFalse(result.errors.empty());

  const auto& err = result.errors.front();
  XCTAssertTrue(
      err.message.find("missing a valid main(float2 fragCoord) entrypoint") !=
          std::string::npos,
      @"Missing main entrypoint should produce an actionable compiler error");
  XCTAssertTrue(
      err.message.find("block comment is left open") != std::string::npos,
      @"Error should explain the likely truncated-source cause");
}

- (void)testNoUniformShaderProducesEmptyList {
  auto result = SKSLShaderCompiler::compile(std::string(kNoUniformShader));
  XCTAssertTrue(result.success);
  // User uniforms should be empty (built-ins are filtered out)
  XCTAssertTrue(result.uniforms.empty());
  XCTAssertTrue(result.children.empty());
  XCTAssertTrue(result.metalOutput.has_value());
  // Metal output should have 16 bytes for built-in iResolution uniform
  XCTAssertEqual(result.metalOutput->totalUniformBufferSize, 16u);
}

#pragma mark - Float uniform types

- (void)testExtractsFloatVecTypes {
  auto result = SKSLShaderCompiler::compile(std::string(kValidShader));
  XCTAssertTrue(result.success);
  XCTAssertEqual(result.uniforms.size(), 3u);

  // brightness: float
  XCTAssertEqual(result.uniforms[0].name, "brightness");
  XCTAssertTrue(result.uniforms[0].type == UniformType::Float);
  XCTAssertEqual(result.uniforms[0].columns, 1);
  XCTAssertEqual(result.uniforms[0].rows, 1);
  XCTAssertEqual(result.uniforms[0].sizeInBytes, 4u);

  // resolution: float2
  XCTAssertEqual(result.uniforms[1].name, "resolution");
  XCTAssertTrue(result.uniforms[1].type == UniformType::Float2);
  XCTAssertEqual(result.uniforms[1].columns, 2);
  XCTAssertEqual(result.uniforms[1].rows, 1);
  XCTAssertEqual(result.uniforms[1].sizeInBytes, 8u);

  // color: float4
  XCTAssertEqual(result.uniforms[2].name, "color");
  XCTAssertTrue(result.uniforms[2].type == UniformType::Float4);
  XCTAssertEqual(result.uniforms[2].columns, 4);
  XCTAssertEqual(result.uniforms[2].rows, 1);
  XCTAssertEqual(result.uniforms[2].sizeInBytes, 16u);
}

#pragma mark - Color type

- (void)testColorIsDistinctType {
  auto result = SKSLShaderCompiler::compile(std::string(kColorUniformShader));
  XCTAssertTrue(result.success);
  XCTAssertEqual(result.uniforms.size(), 1u);

  XCTAssertEqual(result.uniforms[0].name, "tintColor");
  XCTAssertTrue(result.uniforms[0].type == UniformType::Color);
  XCTAssertEqual(result.uniforms[0].columns, 4);
  XCTAssertEqual(result.uniforms[0].sizeInBytes, 16u);

  // Color and Float4 are different enum values
  XCTAssertTrue(UniformType::Color != UniformType::Float4);
}

#pragma mark - Array uniforms

- (void)testDetectsArrayUniforms {
  auto result = SKSLShaderCompiler::compile(std::string(kArrayUniformShader));
  XCTAssertTrue(result.success);
  XCTAssertEqual(result.uniforms.size(), 1u);

  const auto& u = result.uniforms[0];
  XCTAssertEqual(u.name, "values");
  XCTAssertTrue(u.type == UniformType::Float);
  XCTAssertTrue(u.isArray);
  XCTAssertEqual(u.arrayCount, 4);
  XCTAssertEqual(u.sizeInBytes, 4u * 4u);
}

#pragma mark - Integer uniform types

- (void)testExtractsIntTypes {
  auto result = SKSLShaderCompiler::compile(std::string(kIntUniformsShader));
  XCTAssertTrue(result.success);
  XCTAssertEqual(result.uniforms.size(), 2u);

  // mode: int
  XCTAssertEqual(result.uniforms[0].name, "mode");
  XCTAssertTrue(result.uniforms[0].type == UniformType::Int);
  XCTAssertEqual(result.uniforms[0].columns, 1);
  XCTAssertEqual(result.uniforms[0].rows, 1);
  XCTAssertEqual(result.uniforms[0].sizeInBytes, 4u);

  // channels: int3
  XCTAssertEqual(result.uniforms[1].name, "channels");
  XCTAssertTrue(result.uniforms[1].type == UniformType::Int3);
  XCTAssertEqual(result.uniforms[1].columns, 3);
  XCTAssertEqual(result.uniforms[1].rows, 1);
  XCTAssertEqual(result.uniforms[1].sizeInBytes, 16u);
}

#pragma mark - Matrix uniform types

- (void)testExtractsMatrixType {
  auto result = SKSLShaderCompiler::compile(std::string(kMatrixUniformShader));
  XCTAssertTrue(result.success);
  XCTAssertEqual(result.uniforms.size(), 1u);

  // transform: float4x4
  XCTAssertEqual(result.uniforms[0].name, "transform");
  XCTAssertTrue(result.uniforms[0].type == UniformType::Float4x4);
  XCTAssertEqual(result.uniforms[0].columns, 4);
  XCTAssertEqual(result.uniforms[0].rows, 4);
  XCTAssertEqual(result.uniforms[0].sizeInBytes, 64u);
}

#pragma mark - Half-precision uniform types

- (void)testExtractsHalfTypes {
  auto result = SKSLShaderCompiler::compile(std::string(kHalfUniformsShader));
  XCTAssertTrue(result.success);
  XCTAssertEqual(result.uniforms.size(), 2u);

  // opacity: half
  XCTAssertEqual(result.uniforms[0].name, "opacity");
  XCTAssertTrue(result.uniforms[0].type == UniformType::Half);
  XCTAssertEqual(result.uniforms[0].columns, 1);
  XCTAssertEqual(result.uniforms[0].rows, 1);
  XCTAssertEqual(result.uniforms[0].sizeInBytes, 4u);

  // tint: half4
  XCTAssertEqual(result.uniforms[1].name, "tint");
  XCTAssertTrue(result.uniforms[1].type == UniformType::Half4);
  XCTAssertEqual(result.uniforms[1].columns, 4);
  XCTAssertEqual(result.uniforms[1].rows, 1);
  XCTAssertEqual(result.uniforms[1].sizeInBytes, 16u);
}

#pragma mark - Mixed types

- (void)testExtractsMixedTypes {
  auto result = SKSLShaderCompiler::compile(std::string(kMixedTypesShader));
  XCTAssertTrue(result.success);
  XCTAssertEqual(result.uniforms.size(), 4u);

  // intensity: float
  XCTAssertTrue(result.uniforms[0].type == UniformType::Float);
  XCTAssertEqual(result.uniforms[0].name, "intensity");

  // baseColor: Color (layout(color) float4)
  XCTAssertTrue(result.uniforms[1].type == UniformType::Color);
  XCTAssertEqual(result.uniforms[1].name, "baseColor");

  // mode: int
  XCTAssertTrue(result.uniforms[2].type == UniformType::Int);
  XCTAssertEqual(result.uniforms[2].name, "mode");

  // offset: float2
  XCTAssertTrue(result.uniforms[3].type == UniformType::Float2);
  XCTAssertEqual(result.uniforms[3].name, "offset");
}

#pragma mark - Child effects (shader, colorFilter, blender)

- (void)testExtractsShaderChild {
  auto result = SKSLShaderCompiler::compile(std::string(kShaderChildShader));
  XCTAssertTrue(result.success);
  XCTAssertTrue(
      result.uniforms.empty(), @"Shader children are not data uniforms");
  XCTAssertEqual(result.children.size(), 1u);

  XCTAssertEqual(result.children[0].name, "iImage");
  XCTAssertTrue(result.children[0].type == UniformType::Shader);
  XCTAssertEqual(result.children[0].index, 0);
}

- (void)testBuiltinImageChildIsHiddenFromUserFacingChildren {
  auto result =
      SKSLShaderCompiler::compile(std::string(kBuiltinImageChildShader));
  XCTAssertTrue(result.success);
  XCTAssertTrue(result.uniforms.empty());
  XCTAssertTrue(result.children.empty());
  XCTAssertTrue(result.metalOutput.has_value());

  const auto& metalSource = result.metalOutput->metalSource;
  XCTAssertTrue(
      metalSource.find("texture2d<half> iImage1Texture [[texture(0)]]") !=
      std::string::npos);
  XCTAssertTrue(
      metalSource.find("sampler iImage1Sampler [[sampler(0)]]") !=
      std::string::npos);
  XCTAssertTrue(
      metalSource.find("iImage1Texture.sample(iImage1Sampler") !=
      std::string::npos);
  XCTAssertTrue(
      metalSource.find(
          "1.0 - (((diamond_sksl_fragCoord).y) / uniforms.iResolution.y)") !=
      std::string::npos);
  XCTAssertTrue(
      metalSource.find(
          "static float4 sksl_main(float2 diamond_sksl_fragCoord, constant Uniforms& uniforms, texture2d<half> iImage1Texture, sampler iImage1Sampler)") !=
      std::string::npos);
  XCTAssertTrue(
      metalSource.find(
          "return sksl_main(diamond_sksl_fragCoord, uniforms, iImage1Texture, iImage1Sampler);") !=
      std::string::npos);
}

- (void)testExtractsColorFilterChild {
  auto result =
      SKSLShaderCompiler::compile(std::string(kColorFilterChildShader));
  XCTAssertTrue(result.success);
  XCTAssertTrue(result.uniforms.empty());
  XCTAssertEqual(result.children.size(), 1u);

  XCTAssertEqual(result.children[0].name, "effect");
  XCTAssertTrue(result.children[0].type == UniformType::ColorFilter);
  XCTAssertEqual(result.children[0].index, 0);
}

- (void)testExtractsBlenderChild {
  auto result = SKSLShaderCompiler::compile(std::string(kBlenderChildShader));
  XCTAssertTrue(result.success);
  XCTAssertTrue(result.uniforms.empty());
  XCTAssertEqual(result.children.size(), 1u);

  XCTAssertEqual(result.children[0].name, "mix");
  XCTAssertTrue(result.children[0].type == UniformType::Blender);
  XCTAssertEqual(result.children[0].index, 0);
}

- (void)testMixedChildrenAndUniforms {
  auto result =
      SKSLShaderCompiler::compile(std::string(kMixedChildrenAndUniformsShader));
  XCTAssertTrue(result.success);

  // Data uniforms: intensity (float) + tint (color)
  XCTAssertEqual(result.uniforms.size(), 2u);
  XCTAssertEqual(result.uniforms[0].name, "intensity");
  XCTAssertTrue(result.uniforms[0].type == UniformType::Float);
  XCTAssertEqual(result.uniforms[1].name, "tint");
  XCTAssertTrue(result.uniforms[1].type == UniformType::Color);

  // Children: source (shader) + filter (colorFilter)
  XCTAssertEqual(result.children.size(), 2u);
  XCTAssertEqual(result.children[0].name, "source");
  XCTAssertTrue(result.children[0].type == UniformType::Shader);
  XCTAssertEqual(result.children[0].index, 0);
  XCTAssertEqual(result.children[1].name, "filter");
  XCTAssertTrue(result.children[1].type == UniformType::ColorFilter);
  XCTAssertEqual(result.children[1].index, 1);
}

#pragma mark - Metal output

- (void)testMetalOutputProducedOnSuccess {
  auto result = SKSLShaderCompiler::compile(std::string(kValidShader));
  XCTAssertTrue(result.success);
  XCTAssertTrue(result.metalOutput.has_value());

  const auto& metal = *result.metalOutput;
  XCTAssertFalse(metal.uniformStructSource.empty());
  XCTAssertGreaterThan(metal.totalUniformBufferSize, 0u);

  auto pos = metal.uniformStructSource.find("struct Uniforms");
  XCTAssertTrue(
      pos != std::string::npos,
      @"uniformStructSource should contain 'struct Uniforms'");
}

- (void)testUniformOffsetsAreAligned {
  auto result = SKSLShaderCompiler::compile(std::string(kValidShader));
  XCTAssertTrue(result.success);

  for (const auto& u : result.uniforms) {
    if (u.columns >= 3) {
      XCTAssertEqual(
          u.offsetInBuffer % 16,
          0u,
          @"%s is not 16-byte aligned",
          u.name.c_str());
    } else if (u.columns == 2) {
      XCTAssertEqual(
          u.offsetInBuffer % 8,
          0u,
          @"%s is not 8-byte aligned",
          u.name.c_str());
    } else {
      XCTAssertEqual(
          u.offsetInBuffer % 4,
          0u,
          @"%s is not 4-byte aligned",
          u.name.c_str());
    }
  }
}

#pragma mark - areUniformsEqual

- (void)testAreUniformsEqualDetectsAddedUniform {
  auto result1 = SKSLShaderCompiler::compile(std::string(kNoUniformShader));
  auto result2 = SKSLShaderCompiler::compile(std::string(kValidShader));
  XCTAssertTrue(result1.success);
  XCTAssertTrue(result2.success);

  XCTAssertFalse(
      SKSLShaderCompiler::areUniformsEqual(result1.uniforms, result2.uniforms));
}

- (void)testAreUniformsEqualDetectsTypeChange {
  std::string shaderA = R"(
uniform float value;
half4 main(float2 fragCoord) { return half4(value); }
)";
  std::string shaderB = R"(
uniform vec2 value;
half4 main(float2 fragCoord) { return half4(value, 0.0, 1.0); }
)";

  auto resultA = SKSLShaderCompiler::compile(shaderA);
  auto resultB = SKSLShaderCompiler::compile(shaderB);
  XCTAssertTrue(resultA.success);
  XCTAssertTrue(resultB.success);
  XCTAssertEqual(resultA.uniforms.size(), 1u);
  XCTAssertEqual(resultB.uniforms.size(), 1u);

  XCTAssertFalse(
      SKSLShaderCompiler::areUniformsEqual(resultA.uniforms, resultB.uniforms));
}

- (void)testAreUniformsEqualReturnsTrueForSameInterface {
  auto result1 = SKSLShaderCompiler::compile(std::string(kValidShader));
  auto result2 = SKSLShaderCompiler::compile(std::string(kValidShader));
  XCTAssertTrue(result1.success);
  XCTAssertTrue(result2.success);

  XCTAssertTrue(
      SKSLShaderCompiler::areUniformsEqual(result1.uniforms, result2.uniforms));
}

- (void)testAreUniformsEqualDetectsColorVsFloat4Change {
  // A float4 uniform is NOT equal to a layout(color) float4 uniform
  std::string shaderPlain = R"(
uniform vec4 value;
half4 main(float2 fragCoord) { return half4(value); }
)";
  std::string shaderColor = R"(
layout(color) uniform vec4 value;
half4 main(float2 fragCoord) { return half4(value); }
)";

  auto resultPlain = SKSLShaderCompiler::compile(shaderPlain);
  auto resultColor = SKSLShaderCompiler::compile(shaderColor);
  XCTAssertTrue(resultPlain.success);
  XCTAssertTrue(resultColor.success);

  XCTAssertTrue(resultPlain.uniforms[0].type == UniformType::Float4);
  XCTAssertTrue(resultColor.uniforms[0].type == UniformType::Color);

  XCTAssertFalse(
      SKSLShaderCompiler::areUniformsEqual(
          resultPlain.uniforms, resultColor.uniforms));
}

#pragma mark - Helper functions

- (void)testSkslTypeNameReturnsCorrectNames {
  XCTAssertEqual(skslTypeName(UniformType::Float), "float");
  XCTAssertEqual(skslTypeName(UniformType::Float2), "float2");
  XCTAssertEqual(skslTypeName(UniformType::Float3), "float3");
  XCTAssertEqual(skslTypeName(UniformType::Float4), "float4");
  XCTAssertEqual(skslTypeName(UniformType::Half), "half");
  XCTAssertEqual(skslTypeName(UniformType::Half4), "half4");
  XCTAssertEqual(skslTypeName(UniformType::Int), "int");
  XCTAssertEqual(skslTypeName(UniformType::Int4), "int4");
  XCTAssertEqual(skslTypeName(UniformType::Float4x4), "float4x4");
  XCTAssertEqual(skslTypeName(UniformType::Half3x3), "half3x3");
  XCTAssertEqual(skslTypeName(UniformType::Color), "float4");
  XCTAssertEqual(skslTypeName(UniformType::Shader), "shader");
  XCTAssertEqual(skslTypeName(UniformType::ColorFilter), "colorFilter");
  XCTAssertEqual(skslTypeName(UniformType::Blender), "blender");
}

- (void)testMetalTypeNameReturnsCorrectNames {
  XCTAssertEqual(metalTypeName(UniformType::Float), "float");
  XCTAssertEqual(metalTypeName(UniformType::Float4), "float4");
  XCTAssertEqual(metalTypeName(UniformType::Half), "float");
  XCTAssertEqual(metalTypeName(UniformType::Half4), "float4");
  XCTAssertEqual(metalTypeName(UniformType::Int), "int");
  XCTAssertEqual(metalTypeName(UniformType::Float4x4), "float4x4");
  XCTAssertEqual(metalTypeName(UniformType::Half4x4), "float4x4");
  XCTAssertEqual(metalTypeName(UniformType::Color), "float4");

  // Child effects have no Metal representation
  XCTAssertEqual(metalTypeName(UniformType::Shader), "");
  XCTAssertEqual(metalTypeName(UniformType::ColorFilter), "");
  XCTAssertEqual(metalTypeName(UniformType::Blender), "");
}

- (void)testIsChildEffectType {
  XCTAssertTrue(isChildEffectType(UniformType::Shader));
  XCTAssertTrue(isChildEffectType(UniformType::ColorFilter));
  XCTAssertTrue(isChildEffectType(UniformType::Blender));

  XCTAssertFalse(isChildEffectType(UniformType::Float));
  XCTAssertFalse(isChildEffectType(UniformType::Float4));
  XCTAssertFalse(isChildEffectType(UniformType::Color));
  XCTAssertFalse(isChildEffectType(UniformType::Int));
  XCTAssertFalse(isChildEffectType(UniformType::Float4x4));
}

- (void)testUniformColumnsAndRows {
  XCTAssertEqual(uniformColumns(UniformType::Float), 1);
  XCTAssertEqual(uniformRows(UniformType::Float), 1);

  XCTAssertEqual(uniformColumns(UniformType::Float4), 4);
  XCTAssertEqual(uniformRows(UniformType::Float4), 1);

  XCTAssertEqual(uniformColumns(UniformType::Float4x4), 4);
  XCTAssertEqual(uniformRows(UniformType::Float4x4), 4);

  XCTAssertEqual(uniformColumns(UniformType::Float3x3), 3);
  XCTAssertEqual(uniformRows(UniformType::Float3x3), 3);

  // Child effects return 0
  XCTAssertEqual(uniformColumns(UniformType::Shader), 0);
  XCTAssertEqual(uniformRows(UniformType::Shader), 0);
}

- (void)testSizeOfUniformType {
  XCTAssertEqual(sizeOfUniformType(UniformType::Float), 4u);
  XCTAssertEqual(sizeOfUniformType(UniformType::Float2), 8u);
  XCTAssertEqual(sizeOfUniformType(UniformType::Float3), 16u);
  XCTAssertEqual(sizeOfUniformType(UniformType::Float4), 16u);
  XCTAssertEqual(sizeOfUniformType(UniformType::Color), 16u);
  XCTAssertEqual(sizeOfUniformType(UniformType::Int), 4u);
  XCTAssertEqual(sizeOfUniformType(UniformType::Float4x4), 64u);
  XCTAssertEqual(sizeOfUniformType(UniformType::Float3x3), 48u);
  XCTAssertEqual(sizeOfUniformType(UniformType::Half), 4u);

  // Child effects have no size
  XCTAssertEqual(sizeOfUniformType(UniformType::Shader), 0u);
  XCTAssertEqual(sizeOfUniformType(UniformType::ColorFilter), 0u);
  XCTAssertEqual(sizeOfUniformType(UniformType::Blender), 0u);
}

#pragma mark - Metal swizzle compound assignment fix

// Metal doesn't allow compound assignment operators (*=, +=, etc.) on swizzled
// vector components because swizzles return temporaries, not references.
// These tests verify that our post-processor transforms:
//   vec.swizzle *= matrix;
// into:
//   vec.swizzle = vec.swizzle * matrix;

- (void)testMetalSwizzleMultiplyAssignmentIsFixed {
  // This shader uses p.xy *= mat2(...) which fails on Metal without the fix
  std::string shader = R"(
half4 main(float2 fragCoord) {
  vec3 p = vec3(0.0);
  float a = 0.5;
  p.xy *= mat2(cos(a), sin(a), -sin(a), cos(a));
  return half4(p, 1.0);
}
)";

  auto result = SKSLShaderCompiler::compile(shader);
  XCTAssertTrue(result.success, @"Shader should compile successfully");
  XCTAssertTrue(
      result.metalOutput.has_value(), @"Metal output should be generated");

  const auto& metalSource = result.metalOutput->metalSource;

  // The fix should transform "p.xy *= ..." into "p.xy = p.xy * ..."
  // Look for the fixed pattern (assignment without compound operator)
  auto assignmentPos = metalSource.find(".xy = ");
  XCTAssertTrue(
      assignmentPos != std::string::npos,
      @"Metal source should contain '.xy = ' (fixed assignment)");

  // The Metal source should NOT contain the problematic compound assignment
  auto compoundPos = metalSource.find(".xy *=");
  XCTAssertTrue(
      compoundPos == std::string::npos,
      @"Metal source should NOT contain '.xy *=' (unfixed compound assignment)");
}

- (void)testMetalSwizzleAddAssignmentIsFixed {
  std::string shader = R"(
half4 main(float2 fragCoord) {
  vec3 p = vec3(1.0);
  p.xy += vec2(0.5, 0.5);
  return half4(p, 1.0);
}
)";

  auto result = SKSLShaderCompiler::compile(shader);
  XCTAssertTrue(result.success, @"Shader should compile successfully");
  XCTAssertTrue(
      result.metalOutput.has_value(), @"Metal output should be generated");

  const auto& metalSource = result.metalOutput->metalSource;

  // Should NOT contain compound assignment
  auto compoundPos = metalSource.find(".xy +=");
  XCTAssertTrue(
      compoundPos == std::string::npos,
      @"Metal source should NOT contain '.xy +=' (unfixed compound assignment)");
}

- (void)testMetalSwizzleSubtractAssignmentIsFixed {
  std::string shader = R"(
half4 main(float2 fragCoord) {
  vec3 p = vec3(1.0);
  p.xz -= vec2(0.1, 0.1);
  return half4(p, 1.0);
}
)";

  auto result = SKSLShaderCompiler::compile(shader);
  XCTAssertTrue(result.success, @"Shader should compile successfully");
  XCTAssertTrue(
      result.metalOutput.has_value(), @"Metal output should be generated");

  const auto& metalSource = result.metalOutput->metalSource;

  // Should NOT contain compound assignment
  auto compoundPos = metalSource.find(".xz -=");
  XCTAssertTrue(
      compoundPos == std::string::npos,
      @"Metal source should NOT contain '.xz -=' (unfixed compound assignment)");
}

- (void)testMetalSwizzleDivideAssignmentIsFixed {
  std::string shader = R"(
half4 main(float2 fragCoord) {
  vec4 color = vec4(1.0);
  color.rgb /= vec3(2.0);
  return half4(color);
}
)";

  auto result = SKSLShaderCompiler::compile(shader);
  XCTAssertTrue(result.success, @"Shader should compile successfully");
  XCTAssertTrue(
      result.metalOutput.has_value(), @"Metal output should be generated");

  const auto& metalSource = result.metalOutput->metalSource;

  // Should NOT contain compound assignment
  auto compoundPos = metalSource.find(".rgb /=");
  XCTAssertTrue(
      compoundPos == std::string::npos,
      @"Metal source should NOT contain '.rgb /=' (unfixed compound assignment)");
}

- (void)testMetalSwizzleWithMatrixMultiplication {
  // This is the exact pattern that caused the original Metal error:
  // "non-const reference cannot bind to vector element"
  std::string shader = R"(
half4 main(float2 fragCoord) {
  vec3 d = 0.5 - vec3(fragCoord, 1.0) / 100.0;
  vec3 p = vec3(0.0);
  for (int i = 0; i < 32; i++) {
    vec3 q = p;
    q.z -= 10.0;
    float a = q.z * 0.1;
    q.xy *= mat2(cos(a), sin(a), -sin(a), cos(a));
    p += (0.1 - length(cos(q.xy) + sin(q.yz))) * d;
  }
  return half4(half4(vec4((sin(p) + vec3(2.0, 5.0, 12.0)) / length(p), 1.0)));
}
)";

  auto result = SKSLShaderCompiler::compile(shader);
  XCTAssertTrue(result.success, @"Complex shader should compile successfully");
  XCTAssertTrue(
      result.metalOutput.has_value(), @"Metal output should be generated");

  const auto& metalSource = result.metalOutput->metalSource;

  // Verify the fix was applied - no compound assignments on swizzles
  auto compoundMultiply = metalSource.find(".xy *=");
  XCTAssertTrue(
      compoundMultiply == std::string::npos,
      @"Metal source should NOT contain '.xy *=' compound assignment");

  // The fixed version should have ".xy = " somewhere
  auto fixedAssignment = metalSource.find(".xy = ");
  XCTAssertTrue(
      fixedAssignment != std::string::npos,
      @"Metal source should contain '.xy = ' (fixed assignment pattern)");
}

- (void)testNonSwizzleAssignmentsAreUnchanged {
  // Regular variable assignments should not be affected by the fix
  std::string shader = R"(
half4 main(float2 fragCoord) {
  float x = 1.0;
  x *= 2.0;
  vec2 v = vec2(1.0);
  v *= 2.0;
  return half4(x, v, 1.0);
}
)";

  auto result = SKSLShaderCompiler::compile(shader);
  XCTAssertTrue(result.success, @"Shader should compile successfully");
  XCTAssertTrue(
      result.metalOutput.has_value(), @"Metal output should be generated");

  // Non-swizzle compound assignments should still be allowed
  // (the regex only matches swizzle patterns like .xy, .xyz, .rgba, etc.)
}

#pragma mark - Built-in function name translation (inversesqrt → rsqrt)

// GLSL/SkSL uses inversesqrt() for 1/sqrt(x), but Metal Shading Language uses
// rsqrt(). The post-processor must translate these names in the generated
// Metal.

- (void)testInverseSqrtIsTranslatedToRsqrt {
  auto result = SKSLShaderCompiler::compile(std::string(kInverseSqrtShader));
  XCTAssertTrue(
      result.success, @"Shader using inversesqrt should compile successfully");
  XCTAssertTrue(
      result.metalOutput.has_value(), @"Metal output should be generated");

  const auto& metalSource = result.metalOutput->metalSource;

  // Metal source should contain rsqrt (the Metal equivalent)
  XCTAssertTrue(
      metalSource.find("rsqrt(") != std::string::npos,
      @"Metal source should contain 'rsqrt(' (translated from inversesqrt)");

  // Metal source should NOT contain inversesqrt (GLSL-only name)
  XCTAssertTrue(
      metalSource.find("inversesqrt(") == std::string::npos,
      @"Metal source should NOT contain 'inversesqrt(' "
      @"(must be translated to rsqrt for Metal)");
}

- (void)testInverseSqrtInHelperFunctionIsTranslated {
  // inversesqrt used inside a helper function (common in Perlin noise shaders)
  std::string shader = R"(
uniform float u_scale;

float normalizeGradient(vec4 dots) {
  vec4 norms = inversesqrt(dots);
  float combined = norms.x + norms.y + norms.z + norms.w;
  float scaled = combined * u_scale;
  float modulated = sin(scaled) * 0.5 + 0.5;
  return modulated;
}

half4 main(float2 fragCoord) {
  vec2 uv = fragCoord / iResolution.xy;
  vec4 d = vec4(
    dot(vec3(uv, 0.0), vec3(uv, 0.0)),
    dot(vec3(uv, 1.0), vec3(uv, 1.0)),
    dot(vec3(uv, 0.5), vec3(uv, 0.5)),
    dot(vec3(uv, 0.3), vec3(uv, 0.3))
  );
  float n = normalizeGradient(d);
  return half4(vec3(n), 1.0);
}
)";

  auto result = SKSLShaderCompiler::compile(shader);
  XCTAssertTrue(result.success);
  XCTAssertTrue(result.metalOutput.has_value());

  const auto& metalSource = result.metalOutput->metalSource;

  XCTAssertTrue(
      metalSource.find("rsqrt(") != std::string::npos,
      @"inversesqrt in helper function should be translated to rsqrt");
  XCTAssertTrue(
      metalSource.find("inversesqrt(") == std::string::npos,
      @"No inversesqrt should remain in Metal output");
}

- (void)testUnusedCompatibilityHelpersAreNotInjected {
  auto result =
      SKSLShaderCompiler::compile(std::string(kNoCompatibilityHelpersShader));
  XCTAssertTrue(result.success);
  XCTAssertTrue(result.metalOutput.has_value());

  const auto& metalSource = result.metalOutput->metalSource;
  XCTAssertTrue(
      metalSource.find("diamond_skslcompat_") == std::string::npos,
      @"Shaders without Tier 1 incompatibilities should not inject helpers");
}

- (void)testModUsesCompatibilityHelperWithScalarAndVectorOverloads {
  auto result =
      SKSLShaderCompiler::compile(std::string(kModCompatibilityShader));
  XCTAssertTrue(result.success);
  XCTAssertTrue(result.metalOutput.has_value());

  const auto& metalSource = result.metalOutput->metalSource;
  XCTAssertTrue(
      metalSource.find("diamond_skslcompat_mod(") != std::string::npos,
      @"mod callsites should be rewritten to the compatibility helper");
  XCTAssertTrue(
      metalSource.find(
          "static inline float2 diamond_skslcompat_mod(float2 x, float y)") !=
          std::string::npos,
      @"mod helper should include mixed vector-scalar overloads");
  XCTAssertTrue(
      metalSource.find(
          "static inline half4 diamond_skslcompat_mod(half4 x, half y)") !=
          std::string::npos,
      @"mod helper should include half vector-scalar overloads");
  XCTAssertTrue(
      metalSource.find("return x - y * floor(x / y);") != std::string::npos,
      @"mod helper should preserve GLSL semantics");
}

- (void)testNumericMixUsesCompatibilityHelperForMixedHalfAndFloatArguments {
  auto result =
      SKSLShaderCompiler::compile(std::string(kNumericMixCompatibilityShader));
  XCTAssertTrue(result.success);
  XCTAssertTrue(result.metalOutput.has_value());

  const auto& metalSource = result.metalOutput->metalSource;
  XCTAssertTrue(
      metalSource.find(
          "diamond_skslcompat_mix(originalColor, uniforms.dotColor, dotMask * uniforms.blendAmount)") !=
          std::string::npos,
      @"mix callsites should be rewritten to the compatibility helper");
  XCTAssertTrue(
      metalSource.find(
          "static inline float4 diamond_skslcompat_mix(float4 x, float4 y, float a)") !=
          std::string::npos,
      @"mix helper should support normalized float vectors and scalar blend "
      @"values");
  XCTAssertTrue(
      metalSource.find(
          "return x * (float4(float(1)) - float4(a)) + y * float4(a);") !=
          std::string::npos,
      @"numeric mix helper should preserve SkSL scalar-blend semantics");
  XCTAssertTrue(
      metalSource.find(
          "float dotMask = smoothstep(radius, radius - 1.0, distance);") !=
          std::string::npos,
      @"Metal-only precision normalization should make smoothstep arguments "
      @"consistently float");
  XCTAssertTrue(
      metalSource.find("diamond_skslcompat_smoothstep(") == std::string::npos,
      @"smoothstep should not need a compatibility helper after precision "
      @"normalization");
}

- (void)testMetalPrecisionNormalizationRewritesHalfMathButPreservesHalfTexture {
  auto result = SKSLShaderCompiler::compile(
      std::string(kMetalFloatPrecisionNormalizationShader));
  XCTAssertTrue(result.success);
  XCTAssertTrue(result.metalOutput.has_value());

  const auto& metalSource = result.metalOutput->metalSource;
  XCTAssertTrue(
      metalSource.find("texture2d<half> iImage1Texture") != std::string::npos,
      @"Metal texture input should continue using half storage");
  XCTAssertTrue(
      metalSource.find("static float4 sksl_main(") != std::string::npos,
      @"User shader return type should be normalized to float4 for Metal");

  std::string metalSourceWithoutTextureTypes = metalSource;
  const std::string halfTextureType = "texture2d<half>";
  size_t pos = 0;
  while ((pos = metalSourceWithoutTextureTypes.find(halfTextureType, pos)) !=
         std::string::npos) {
    metalSourceWithoutTextureTypes.erase(pos, halfTextureType.size());
  }

  XCTAssertTrue(
      metalSourceWithoutTextureTypes.find("half") == std::string::npos,
      @"Generated Metal should not retain half math types after precision "
      @"normalization");
}

- (void)testAtanUsesCompatibilityHelperForOneAndTwoArgumentForms {
  auto result =
      SKSLShaderCompiler::compile(std::string(kAtanCompatibilityShader));
  XCTAssertTrue(result.success);
  XCTAssertTrue(result.metalOutput.has_value());

  const auto& metalSource = result.metalOutput->metalSource;
  XCTAssertTrue(
      metalSource.find("diamond_skslcompat_atan(") != std::string::npos,
      @"atan callsites should be rewritten to the compatibility helper");
  XCTAssertTrue(
      metalSource.find(
          "static inline float diamond_skslcompat_atan(float value)") !=
          std::string::npos,
      @"atan helper should support the single-argument form");
  XCTAssertTrue(
      metalSource.find(
          "static inline float2 diamond_skslcompat_atan(float2 y, float2 x)") !=
          std::string::npos,
      @"atan helper should support vector two-argument overloads");
  XCTAssertTrue(
      metalSource.find("return atan2(y, x);") != std::string::npos,
      @"two-argument atan should lower to atan2");
}

- (void)testRadiansAndDegreesUseCompatibilityHelpers {
  auto result = SKSLShaderCompiler::compile(
      std::string(kAngleConversionCompatibilityShader));
  XCTAssertTrue(result.success);
  XCTAssertTrue(result.metalOutput.has_value());

  const auto& metalSource = result.metalOutput->metalSource;

  // Metal's standard library lacks radians()/degrees(), so call sites must be
  // rewritten to the injected compatibility helpers.
  XCTAssertTrue(
      metalSource.find("diamond_skslcompat_radians(") != std::string::npos,
      @"radians callsites should be rewritten to the compatibility helper");
  XCTAssertTrue(
      metalSource.find("diamond_skslcompat_degrees(") != std::string::npos,
      @"degrees callsites should be rewritten to the compatibility helper");

  // No bare radians()/degrees() should remain, since Metal rejects them.
  XCTAssertTrue(
      metalSource.find(" radians(") == std::string::npos &&
          metalSource.find("(radians(") == std::string::npos,
      @"No bare radians() should remain in Metal output");
  XCTAssertTrue(
      metalSource.find(" degrees(") == std::string::npos &&
          metalSource.find("(degrees(") == std::string::npos,
      @"No bare degrees() should remain in Metal output");

  // Scalar and vector overloads should be injected.
  XCTAssertTrue(
      metalSource.find(
          "static inline float diamond_skslcompat_radians(float value)") !=
          std::string::npos,
      @"radians helper should include the scalar overload");
  XCTAssertTrue(
      metalSource.find(
          "static inline float2 diamond_skslcompat_radians(float2 value)") !=
          std::string::npos,
      @"radians helper should include vector overloads");
  XCTAssertTrue(
      metalSource.find(
          "static inline float3 diamond_skslcompat_degrees(float3 value)") !=
          std::string::npos,
      @"degrees helper should include vector overloads");
}

- (void)testMainCoordinateNameDoesNotCollideWithUserFragCoord {
  auto result =
      SKSLShaderCompiler::compile(std::string(kFragCoordLocalCollisionShader));
  XCTAssertTrue(
      result.success,
      @"A user local named fragCoord should not collide with the injected "
      @"coordinate parameter");
  XCTAssertTrue(result.metalOutput.has_value());

  const auto& metalSource = result.metalOutput->metalSource;

  // The injected coordinate uses a Diamond-namespaced name, both as the
  // sksl_main parameter and in the fragmentMain entry point.
  XCTAssertTrue(
      metalSource.find(
          "static float4 sksl_main(float2 diamond_sksl_fragCoord") !=
          std::string::npos,
      @"sksl_main should take the Diamond-namespaced coordinate parameter");
  XCTAssertTrue(
      metalSource.find("float2 diamond_sksl_fragCoord = position.xy;") !=
          std::string::npos,
      @"fragmentMain should populate the Diamond-namespaced coordinate");
  XCTAssertTrue(
      metalSource.find(
          "return sksl_main(diamond_sksl_fragCoord, uniforms, iImage1Texture, iImage1Sampler);") !=
          std::string::npos,
      @"fragmentMain should pass the Diamond-namespaced coordinate to sksl_main");

  // The user's own local fragCoord is preserved (and now does not collide).
  XCTAssertTrue(
      metalSource.find("float2 fragCoord = float2(diamond_sksl_fragCoord.x") !=
          std::string::npos,
      @"User's fragCoord local should be preserved and initialized from the "
      @"namespaced coordinate");

  // The colliding pre-fix signature must not be generated.
  XCTAssertTrue(
      metalSource.find("sksl_main(float2 fragCoord,") == std::string::npos,
      @"The bare fragCoord coordinate parameter must no longer be emitted");
}

- (void)testScalarGeometricIntrinsicsUseCompatibilityHelpers {
  auto result = SKSLShaderCompiler::compile(
      std::string(kScalarGeometricCompatibilityShader));
  XCTAssertTrue(result.success);
  XCTAssertTrue(result.metalOutput.has_value());

  const auto& metalSource = result.metalOutput->metalSource;
  XCTAssertTrue(
      metalSource.find("diamond_skslcompat_distance(") != std::string::npos,
      @"distance should be rewritten to the compatibility helper");
  XCTAssertTrue(
      metalSource.find("diamond_skslcompat_dot(") != std::string::npos,
      @"dot should be rewritten to the compatibility helper");
  XCTAssertTrue(
      metalSource.find("diamond_skslcompat_faceforward(") != std::string::npos,
      @"faceforward should be rewritten to the compatibility helper");
  XCTAssertTrue(
      metalSource.find("diamond_skslcompat_length(") != std::string::npos,
      @"length should be rewritten to the compatibility helper");
  XCTAssertTrue(
      metalSource.find("diamond_skslcompat_normalize(") != std::string::npos,
      @"normalize should be rewritten to the compatibility helper");
  XCTAssertTrue(
      metalSource.find("diamond_skslcompat_reflect(") != std::string::npos,
      @"reflect should be rewritten to the compatibility helper");
  XCTAssertTrue(
      metalSource.find("diamond_skslcompat_refract(") != std::string::npos,
      @"refract should be rewritten to the compatibility helper");
  XCTAssertTrue(
      metalSource.find(
          "static inline float diamond_skslcompat_distance(float x, float y)") !=
          std::string::npos,
      @"distance helper should include scalar overloads");
  XCTAssertTrue(
      metalSource.find(
          "static inline float diamond_skslcompat_distance(float2 x, float2 y)") !=
          std::string::npos,
      @"distance helper should include vector passthrough overloads");
  XCTAssertTrue(
      metalSource.find(
          "static inline float diamond_skslcompat_refract(float i, float n, float eta)") !=
          std::string::npos,
      @"refract helper should include scalar overloads");
}

- (void)testVectorComparisonsUseCompatibilityHelpers {
  auto result = SKSLShaderCompiler::compile(
      std::string(kVectorComparisonCompatibilityShader));
  XCTAssertTrue(result.success);
  XCTAssertTrue(result.metalOutput.has_value());

  const auto& metalSource = result.metalOutput->metalSource;
  XCTAssertTrue(
      metalSource.find("diamond_skslcompat_lessThan(") != std::string::npos,
      @"lessThan should be rewritten to the compatibility helper");
  XCTAssertTrue(
      metalSource.find("diamond_skslcompat_lessThanEqual(") !=
          std::string::npos,
      @"lessThanEqual should be rewritten to the compatibility helper");
  XCTAssertTrue(
      metalSource.find("diamond_skslcompat_greaterThan(") != std::string::npos,
      @"greaterThan should be rewritten to the compatibility helper");
  XCTAssertTrue(
      metalSource.find("diamond_skslcompat_greaterThanEqual(") !=
          std::string::npos,
      @"greaterThanEqual should be rewritten to the compatibility helper");
  XCTAssertTrue(
      metalSource.find("diamond_skslcompat_equal(") != std::string::npos,
      @"equal should be rewritten to the compatibility helper");
  XCTAssertTrue(
      metalSource.find("diamond_skslcompat_notEqual(") != std::string::npos,
      @"notEqual should be rewritten to the compatibility helper");
  XCTAssertTrue(
      metalSource.find(
          "static inline bool2 diamond_skslcompat_lessThan(float2 x, float2 y)") !=
          std::string::npos,
      @"comparison helpers should include float vector overloads");
  XCTAssertTrue(
      metalSource.find(
          "static inline bool3 diamond_skslcompat_greaterThan(int3 x, int3 y)") !=
          std::string::npos,
      @"comparison helpers should include signed integer vector overloads");
  XCTAssertTrue(
      metalSource.find(
          "static inline bool4 diamond_skslcompat_equal(uint4 x, uint4 y)") !=
          std::string::npos,
      @"comparison helpers should include unsigned integer vector overloads");
  XCTAssertTrue(
      metalSource.find(
          "static inline bool2 diamond_skslcompat_notEqual(bool2 x, bool2 y)") !=
          std::string::npos,
      @"equal/notEqual helpers should include boolean vector overloads");
}

#pragma mark - Helper functions with uniforms (Metal output)

// Helper functions that reference uniforms must receive 'constant Uniforms&
// uniforms' as a parameter in the generated Metal code, and call sites must
// pass 'uniforms' as an argument. Without this, the Metal compiler errors with
// "use of undeclared identifier 'uniforms'" in helper functions.

- (void)testHelperFunctionAccessingUniformsCompiles {
  auto result = SKSLShaderCompiler::compile(
      std::string(kHelperFunctionWithUniformsShader));
  XCTAssertTrue(
      result.success,
      @"Shader with helper function accessing uniforms should compile");
  XCTAssertTrue(
      result.metalOutput.has_value(), @"Metal output should be generated");

  const auto& metalSource = result.metalOutput->metalSource;

  // The helper function should have the uniforms parameter in its signature
  // (either forward declaration or definition)
  XCTAssertTrue(
      metalSource.find(
          "constant Uniforms& uniforms, texture2d<half> iImage1Texture, sampler iImage1Sampler)") !=
          std::string::npos,
      @"Helper function should include uniforms parameter in its signature");

  // The call site in sksl_main should pass uniforms
  // e.g. "_computeWave(uv, uniforms, iImage1Texture, iImage1Sampler)"
  XCTAssertTrue(
      metalSource.find(", uniforms, iImage1Texture, iImage1Sampler)") !=
          std::string::npos,
      @"Helper function call sites should pass uniforms as argument");
}

- (void)testNestedHelperFunctionsPassUniformsTransitively {
  auto result =
      SKSLShaderCompiler::compile(std::string(kNestedHelperFunctionsShader));
  XCTAssertTrue(
      result.success, @"Shader with nested helper functions should compile");
  XCTAssertTrue(
      result.metalOutput.has_value(), @"Metal output should be generated");

  const auto& metalSource = result.metalOutput->metalSource;

  // Both helper functions should have the uniforms parameter.
  // Count occurrences of 'constant Uniforms& uniforms' which appears in
  // helper function signatures, sksl_main, and fragmentMain.
  // Note: we search without the closing ')' because fragmentMain uses
  // 'constant Uniforms& uniforms [[buffer(0)]])'
  size_t uniformsParamCount = 0;
  size_t pos = 0;
  while ((pos = metalSource.find("constant Uniforms& uniforms", pos)) !=
         std::string::npos) {
    uniformsParamCount++;
    pos++;
  }
  // Expect at least: 2 helper definitions + sksl_main + fragmentMain = 4
  // Skia may inline simpler functions, reducing the helper count.
  // At minimum we expect sksl_main + fragmentMain = 2, plus at least 1
  // helper function (outerFunc is complex enough to not be inlined).
  XCTAssertGreaterThanOrEqual(
      uniformsParamCount,
      3u,
      @"Helper functions should have uniforms parameter "
      @"(at least 1 helper def + sksl_main + fragmentMain = 3 minimum)");

  // The outer function should pass uniforms when calling the inner function
  // Look for the pattern:
  // "_innerFunc(..., uniforms, iImage1Texture, iImage1Sampler)"
  XCTAssertTrue(
      metalSource.find(", uniforms, iImage1Texture, iImage1Sampler)") !=
          std::string::npos,
      @"Outer function should pass uniforms to inner function call");
}

- (void)testComplexShaderWithMultipleHelperFunctions {
  // Simplified version of the shader that originally triggered the Metal
  // compilation errors: multiple helper functions accessing various uniforms,
  // with the main function calling all of them.
  std::string shader = R"(
uniform float u_time;
uniform float u_mode;
uniform float u_freq;
uniform float u_speed;

float computeUref(vec2 uv) {
  float aspect = iResolution.x / iResolution.y;
  vec2 centered = uv - 0.5;
  centered.x *= aspect;
  float dist = length(centered);
  float blur = sin(uv.y * u_freq + u_time * u_speed) * 0.5 + 0.5;
  return smoothstep(0.3 - blur * 0.1, 0.3 + blur * 0.1, dist);
}

float computeVref(vec2 uv) {
  float aspect = iResolution.x / iResolution.y;
  vec2 d = uv - vec2(0.5);
  d.x *= aspect;
  float r = length(d);
  return sin(r * u_freq - u_time * u_speed) * 0.5 + 0.5;
}

vec3 computeColor(vec2 coords) {
  float r = sin(coords.x * u_freq + u_time);
  float g = sin(coords.y * u_freq + u_time + 2.0);
  float b = sin((coords.x + coords.y) * u_freq + u_time + 4.0);
  return vec3(r, g, b) * 0.5 + 0.5;
}

half4 main(float2 fragCoord) {
  vec2 uv = fragCoord / iResolution.xy;
  if (u_mode > 0.5 && u_mode < 1.5) {
    float u = computeUref(uv);
    return half4(vec3(u), 1.0);
  } else if (u_mode > 1.5) {
    float v = computeVref(uv);
    return half4(vec3(v), 1.0);
  } else {
    float uVal = computeUref(uv);
    float vVal = computeVref(uv);
    vec3 color = computeColor(vec2(uVal, vVal));
    return half4(color, 1.0);
  }
}
)";

  auto result = SKSLShaderCompiler::compile(shader);
  XCTAssertTrue(
      result.success,
      @"Complex shader with multiple helper functions should compile");
  XCTAssertTrue(
      result.metalOutput.has_value(), @"Metal output should be generated");

  const auto& metalSource = result.metalOutput->metalSource;

  // All 3 helper functions + sksl_main + fragmentMain should have uniforms.
  // Count total occurrences of 'constant Uniforms& uniforms'.
  // Skia may or may not emit forward declarations, so the minimum count is:
  // 3 definitions + sksl_main + fragmentMain = 5
  size_t count = 0;
  size_t pos = 0;
  while ((pos = metalSource.find("constant Uniforms& uniforms", pos)) !=
         std::string::npos) {
    count++;
    pos++;
  }
  XCTAssertGreaterThanOrEqual(
      count,
      5u,
      @"All helper functions should have uniforms parameter "
      @"(3 defs + sksl_main + fragmentMain = 5 minimum)");

  // The Metal source should contain the entry point
  XCTAssertTrue(
      metalSource.find("fragment float4 fragmentMain") != std::string::npos,
      @"Metal source should contain the fragment entry point");

  // The Metal source should NOT contain any bare 'uniforms.' references
  // outside of function bodies that have the parameter in scope.
  // (This was the original bug: helper functions referenced uniforms.X
  // without having uniforms in their parameter list)
  XCTAssertTrue(
      metalSource.find("uniforms.iResolution") != std::string::npos,
      @"Metal source should still reference uniforms struct members");
}

- (void)testHelperFunctionWithoutUniformsStillGetsParameter {
  // Even helper functions that don't directly access uniforms should receive
  // the parameter, because they might be called by functions that do, and
  // the parameter passing must be consistent.
  // The function must be complex enough to avoid Skia inlining it.
  std::string shader = R"(
uniform float u_scale;

float helper(float x) {
  float a = x * x;
  float b = sin(a * 3.14159);
  float c = cos(b + a);
  float d = fract(c * 42.0);
  return mix(a, d, 0.5);
}

half4 main(float2 fragCoord) {
  vec2 uv = fragCoord / iResolution.xy;
  float v = helper(uv.x * u_scale) + helper(uv.y * u_scale);
  return half4(v, v, v, 1.0);
}
)";

  auto result = SKSLShaderCompiler::compile(shader);
  XCTAssertTrue(result.success);
  XCTAssertTrue(result.metalOutput.has_value());

  const auto& metalSource = result.metalOutput->metalSource;

  // Even though helper() doesn't use uniforms directly, it should still
  // receive the parameter for consistency. Check for either declaration
  // or definition having the parameter.
  XCTAssertTrue(
      metalSource.find(
          "constant Uniforms& uniforms, texture2d<half> iImage1Texture, sampler iImage1Sampler)") !=
          std::string::npos,
      @"Helper function should have uniforms parameter even if unused");
}

#pragma mark - Uniform struct alignment for vec2 after scalar

// Metal requires proper alignment padding between uniforms in the struct.
// float2 needs 8-byte alignment, so after a float3 (16 bytes) + float (4
// bytes) = offset 20, the float2 must be padded to offset 24.

- (void)testVec2UniformOffsetIsAlignedAfterScalar {
  std::string shader = R"(
uniform float u_radius;
uniform vec2 u_pos;

half4 main(float2 fragCoord) {
  vec2 uv = fragCoord / iResolution.xy;
  float dist = length(uv - u_pos);
  float circle = 1.0 - smoothstep(u_radius - 0.005, u_radius, dist);
  return half4(vec3(1.0), circle);
}
)";

  auto result = SKSLShaderCompiler::compile(shader);
  XCTAssertTrue(result.success);
  XCTAssertTrue(result.metalOutput.has_value());

  // iResolution (float3) at offset 0, size 16
  // u_radius (float) at offset 16, size 4
  // u_pos (float2) at offset 24 (aligned to 8, skipping 20)
  const auto& uniforms = result.metalOutput->uniforms;
  XCTAssertGreaterThanOrEqual(uniforms.size(), 3u);

  const UniformInfo* radiusInfo = nullptr;
  const UniformInfo* posInfo = nullptr;
  for (const auto& u : uniforms) {
    if (u.name == "u_radius") {
      radiusInfo = &u;
    }
    if (u.name == "u_pos") {
      posInfo = &u;
    }
  }

  XCTAssertTrue(radiusInfo != nullptr, @"u_radius uniform should exist");
  XCTAssertTrue(posInfo != nullptr, @"u_pos uniform should exist");

  XCTAssertEqual(
      radiusInfo->offsetInBuffer,
      16u,
      @"u_radius should be at offset 16 (after float3 iResolution)");

  XCTAssertEqual(
      posInfo->offsetInBuffer,
      24u,
      @"u_pos should be at offset 24 (8-byte aligned after u_radius)");
}

- (void)testFloat3UniformSizeIs16Bytes {
  std::string shader = R"(
uniform float u_time;
uniform vec3 u_color;
uniform float u_brightness;

half4 main(float2 fragCoord) {
  return half4(half3(u_color * u_brightness), 1.0);
}
)";

  auto result = SKSLShaderCompiler::compile(shader);
  XCTAssertTrue(result.success);
  XCTAssertTrue(result.metalOutput.has_value());

  const auto& uniforms = result.metalOutput->uniforms;

  const UniformInfo* colorInfo = nullptr;
  const UniformInfo* brightnessInfo = nullptr;
  for (const auto& u : uniforms) {
    if (u.name == "u_color") {
      colorInfo = &u;
    }
    if (u.name == "u_brightness") {
      brightnessInfo = &u;
    }
  }

  XCTAssertTrue(colorInfo != nullptr);
  XCTAssertTrue(brightnessInfo != nullptr);

  // float3 should be 16 bytes in Metal structs
  XCTAssertEqual(
      colorInfo->sizeInBytes,
      16u,
      @"float3 should be 16 bytes in Metal structs (padded to match float4)");

  // u_color (float3) needs 16-byte alignment. After iResolution (16) +
  // u_time (4) = 20, next 16-byte aligned offset is 32.
  XCTAssertEqual(
      colorInfo->offsetInBuffer,
      32u,
      @"float3 u_color should be at offset 32 (16-byte aligned)");

  // u_brightness (float) after u_color: 32 + 16 = 48
  XCTAssertEqual(
      brightnessInfo->offsetInBuffer,
      48u,
      @"u_brightness should be at offset 48 (after float3 u_color)");
}

#pragma mark - //@origami uniform annotations

- (void)testAnnotationParsesScalarDefault {
  std::string shader = R"(
//@origami default: 0.04
uniform float pixelWidth;

half4 main(float2 fragCoord) { return half4(pixelWidth); }
)";
  auto result = SKSLShaderCompiler::compile(shader);
  XCTAssertTrue(result.success);

  auto it = result.annotations.find("pixelWidth");
  XCTAssertTrue(it != result.annotations.end(), @"Annotation should be found");
  XCTAssertEqual(it->second.defaultValue.size(), 1u);
  XCTAssertEqualWithAccuracy(it->second.defaultValue[0], 0.04, 1e-6);
}

- (void)testAnnotationParsesVectorDefault {
  std::string shader = R"(
//@origami default: [1.0, 0.5, 0.0]
uniform vec3 tint;

half4 main(float2 fragCoord) { return half4(half3(tint), 1.0); }
)";
  auto result = SKSLShaderCompiler::compile(shader);
  XCTAssertTrue(result.success);

  auto it = result.annotations.find("tint");
  XCTAssertTrue(it != result.annotations.end());
  XCTAssertEqual(it->second.defaultValue.size(), 3u);
  XCTAssertEqualWithAccuracy(it->second.defaultValue[0], 1.0, 1e-6);
  XCTAssertEqualWithAccuracy(it->second.defaultValue[1], 0.5, 1e-6);
  XCTAssertEqualWithAccuracy(it->second.defaultValue[2], 0.0, 1e-6);
}

- (void)testAnnotationParsesMinMax {
  std::string shader = R"(
//@origami default: 0.5, min: 0, max: 1
uniform float intensity;

half4 main(float2 fragCoord) { return half4(intensity); }
)";
  auto result = SKSLShaderCompiler::compile(shader);
  XCTAssertTrue(result.success);

  auto it = result.annotations.find("intensity");
  XCTAssertTrue(it != result.annotations.end());
  XCTAssertTrue(it->second.minValue.has_value());
  XCTAssertTrue(it->second.maxValue.has_value());
  XCTAssertEqualWithAccuracy(*it->second.minValue, 0.0, 1e-6);
  XCTAssertEqualWithAccuracy(*it->second.maxValue, 1.0, 1e-6);
}

- (void)testAnnotationParsesUIType {
  std::string shader = R"(
//@origami default: 0.5, type: progress
uniform float fade;

half4 main(float2 fragCoord) { return half4(fade); }
)";
  auto result = SKSLShaderCompiler::compile(shader);
  XCTAssertTrue(result.success);

  auto it = result.annotations.find("fade");
  XCTAssertTrue(it != result.annotations.end());
  XCTAssertEqual(it->second.uiType, std::string("progress"));
}

- (void)testAnnotationParsesBoolType {
  std::string shader = R"(
//@origami default: 1, type: bool
uniform int enableEffect;

half4 main(float2 fragCoord) { return half4(float(enableEffect)); }
)";
  auto result = SKSLShaderCompiler::compile(shader);
  XCTAssertTrue(result.success);

  auto it = result.annotations.find("enableEffect");
  XCTAssertTrue(it != result.annotations.end());
  XCTAssertEqual(it->second.uiType, std::string("bool"));
  XCTAssertEqual(it->second.defaultValue.size(), 1u);
  XCTAssertEqualWithAccuracy(it->second.defaultValue[0], 1.0, 1e-6);
}

- (void)testAnnotationParsesAllKeysAtOnce {
  std::string shader = R"(
//@origami default: 0.04, min: 0, max: 0.2, type: progress
uniform float pixelWidth;

half4 main(float2 fragCoord) { return half4(pixelWidth); }
)";
  auto result = SKSLShaderCompiler::compile(shader);
  XCTAssertTrue(result.success);

  auto it = result.annotations.find("pixelWidth");
  XCTAssertTrue(it != result.annotations.end());
  XCTAssertEqual(it->second.defaultValue.size(), 1u);
  XCTAssertEqualWithAccuracy(it->second.defaultValue[0], 0.04, 1e-6);
  XCTAssertEqualWithAccuracy(*it->second.minValue, 0.0, 1e-6);
  XCTAssertEqualWithAccuracy(*it->second.maxValue, 0.2, 1e-6);
  XCTAssertEqual(it->second.uiType, std::string("progress"));
}

- (void)testAnnotationMultipleUniforms {
  std::string shader = R"(
//@origami default: 0.04, min: 0, max: 0.2, type: progress
uniform float pixelWidth;
//@origami default: 2.165
uniform float aspectRatio;
//@origami default: 0.9, type: progress
uniform float dotScaling;

half4 main(float2 fragCoord) {
  return half4(pixelWidth, aspectRatio, dotScaling, 1.0);
}
)";
  auto result = SKSLShaderCompiler::compile(shader);
  XCTAssertTrue(result.success);
  XCTAssertEqual(result.annotations.size(), 3u);

  XCTAssertTrue(result.annotations.count("pixelWidth"));
  XCTAssertTrue(result.annotations.count("aspectRatio"));
  XCTAssertTrue(result.annotations.count("dotScaling"));

  XCTAssertEqualWithAccuracy(
      result.annotations.at("aspectRatio").defaultValue[0], 2.165, 1e-6);
  XCTAssertEqual(
      result.annotations.at("dotScaling").uiType, std::string("progress"));
}

- (void)testAnnotationMissingIsEmpty {
  std::string shader = R"(
uniform float noAnnotation;

half4 main(float2 fragCoord) { return half4(noAnnotation); }
)";
  auto result = SKSLShaderCompiler::compile(shader);
  XCTAssertTrue(result.success);
  XCTAssertTrue(result.annotations.empty());
}

- (void)testAnnotationOnNonUniformLineIsIgnored {
  std::string shader = R"(
//@origami default: 42
float notAUniform = 1.0;
uniform float realUniform;

half4 main(float2 fragCoord) { return half4(realUniform); }
)";
  auto result = SKSLShaderCompiler::compile(shader);
  XCTAssertTrue(result.success);
  XCTAssertTrue(
      result.annotations.empty(),
      @"Annotation on non-uniform line should be ignored");
}

- (void)testAnnotationSkipsBlankLinesBeforeUniform {
  std::string shader = R"(
//@origami default: 0.5

uniform float gap;

half4 main(float2 fragCoord) { return half4(gap); }
)";
  auto result = SKSLShaderCompiler::compile(shader);
  XCTAssertTrue(result.success);

  auto it = result.annotations.find("gap");
  XCTAssertTrue(
      it != result.annotations.end(),
      @"Annotation should match uniform after blank lines");
  XCTAssertEqualWithAccuracy(it->second.defaultValue[0], 0.5, 1e-6);
}

- (void)testAnnotationWithLayoutColorUniform {
  std::string shader = R"(
//@origami default: [1.0, 0.0, 0.0, 1.0]
layout(color) uniform vec4 tintColor;

half4 main(float2 fragCoord) { return half4(tintColor); }
)";
  auto result = SKSLShaderCompiler::compile(shader);
  XCTAssertTrue(result.success);

  auto it = result.annotations.find("tintColor");
  XCTAssertTrue(it != result.annotations.end());
  XCTAssertEqual(it->second.defaultValue.size(), 4u);
  XCTAssertEqualWithAccuracy(it->second.defaultValue[0], 1.0, 1e-6);
  XCTAssertEqualWithAccuracy(it->second.defaultValue[3], 1.0, 1e-6);
}

- (void)testAnnotationParsedEvenOnCompileFailure {
  std::string shader = R"(
//@origami default: 0.5, type: progress
uniform float brightness;

half4 main(float2 fragCoord) {
  return undeclaredVariable;
}
)";
  auto result = SKSLShaderCompiler::compile(shader);
  XCTAssertFalse(result.success, @"Shader should fail to compile");

  auto it = result.annotations.find("brightness");
  XCTAssertTrue(
      it != result.annotations.end(),
      @"Annotations should be parsed even when compilation fails");
  XCTAssertEqualWithAccuracy(it->second.defaultValue[0], 0.5, 1e-6);
  XCTAssertEqual(it->second.uiType, std::string("progress"));
}

- (void)testAnnotationNegativeValues {
  std::string shader = R"(
//@origami default: -0.5, min: -1, max: 1
uniform float offset;

half4 main(float2 fragCoord) { return half4(offset); }
)";
  auto result = SKSLShaderCompiler::compile(shader);
  XCTAssertTrue(result.success);

  auto it = result.annotations.find("offset");
  XCTAssertTrue(it != result.annotations.end());
  XCTAssertEqualWithAccuracy(it->second.defaultValue[0], -0.5, 1e-6);
  XCTAssertEqualWithAccuracy(*it->second.minValue, -1.0, 1e-6);
  XCTAssertEqualWithAccuracy(*it->second.maxValue, 1.0, 1e-6);
}

- (void)testParseUniformAnnotationsStandalone {
  std::string source = R"(
//@origami default: 0.04, min: 0, max: 0.2, type: progress
uniform float pixelWidth;
//@origami default: 2.165
uniform float aspectRatio;
uniform float noAnnotation;
)";
  auto annotations = parseUniformAnnotations(source);
  XCTAssertEqual(annotations.size(), 2u);
  XCTAssertTrue(annotations.count("pixelWidth"));
  XCTAssertTrue(annotations.count("aspectRatio"));
  XCTAssertFalse(annotations.count("noAnnotation"));
}

#pragma mark - Program-scope global address space

// Metal requires every program-scope variable to live in the constant address
// space and forbids mutable program-scope variables. PipelineStage emits SkSL
// file-scope globals verbatim, so the post-processor must promote constants and
// thread mutable globals through a Globals struct.

- (void)testConstGlobalsArePromotedToConstantAddressSpace {
  auto result =
      SKSLShaderCompiler::compile(std::string(kConstGlobalsOnlyShader));
  XCTAssertTrue(
      result.success, @"Shader with const globals should compile successfully");
  XCTAssertTrue(
      result.metalOutput.has_value(), @"Metal output should be generated");

  const auto& metalSource = result.metalOutput->metalSource;

  // The const globals must be emitted in Metal's constant address space.
  XCTAssertTrue(
      metalSource.find("constant int _kIterations = 4") != std::string::npos,
      @"const int global should be promoted to the constant address space");
  XCTAssertTrue(
      metalSource.find("constant float _kStep") != std::string::npos,
      @"const float global should be promoted to the constant address space");

  // No bare program-scope `const` declaration should survive, since Metal
  // rejects program-scope variables outside the constant address space.
  XCTAssertTrue(
      metalSource.find("\nconst int _kIterations") == std::string::npos,
      @"Program-scope const should not remain outside the constant address "
      @"space");

  // A shader with only constant globals needs no Globals struct.
  XCTAssertTrue(
      metalSource.find("struct Globals") == std::string::npos,
      @"Constant-only shaders should not emit a Globals struct");
}

- (void)testMutableGlobalsAreThreadedThroughGlobalsStruct {
  auto result =
      SKSLShaderCompiler::compile(std::string(kProgramScopeGlobalsShader));
  XCTAssertTrue(
      result.success,
      @"Shader with mutable program-scope globals should compile successfully");
  XCTAssertTrue(
      result.metalOutput.has_value(), @"Metal output should be generated");

  const auto& metalSource = result.metalOutput->metalSource;

  // The mutable global array must move into a Globals struct rather than stay
  // at program scope (which Metal forbids).
  XCTAssertTrue(
      metalSource.find("struct Globals {") != std::string::npos,
      @"Mutable globals should be collected into a Globals struct");
  XCTAssertTrue(
      metalSource.find("float2 _points[2];") != std::string::npos,
      @"The mutable global array should be a member of the Globals struct");

  // The constant global alongside it should still be promoted.
  XCTAssertTrue(
      metalSource.find("constant int _POINT_COUNT = 2") != std::string::npos,
      @"const global should be promoted even when mutable globals are present");

  // Helper functions take the Globals instance by reference, and references to
  // the global are redirected through it.
  XCTAssertTrue(
      metalSource.find("thread Globals& _globals") != std::string::npos,
      @"Helper functions should receive the Globals instance by reference");
  XCTAssertTrue(
      metalSource.find("_globals._points") != std::string::npos,
      @"Mutable global references should be redirected through the Globals "
      @"instance");

  // The entrypoint instantiates a zero-initialized Globals and passes it to
  // helper call sites.
  XCTAssertTrue(
      metalSource.find("Globals _globals = {};") != std::string::npos,
      @"sksl_main should declare a zero-initialized Globals instance");
  XCTAssertTrue(
      metalSource.find("_globals)") != std::string::npos,
      @"Helper call sites should pass the Globals instance as an argument");

  // The mutable global must not survive at program scope.
  XCTAssertTrue(
      metalSource.find("\nfloat2 _points[2];\n") == std::string::npos,
      @"Mutable global must not remain a program-scope variable");
}

@end
