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

#import "DECodeEditorSKSLLanguageService.h"

#import <ViewUtils/DECodeEditorRegexSyntaxTokenGenerator.h>

@implementation DECodeEditorSKSLLanguageService

#pragma mark - SKSL Keywords

NS_INLINE NSArray<NSString *> *DESKSLKeywords()
{
  static NSArray<NSString *> *keywords = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    keywords = @[
      // Control flow
      @"if",
      @"else",
      @"for",
      @"while",
      @"do",
      @"switch",
      @"case",
      @"default",
      @"break",
      @"continue",
      @"return",
      @"discard",

      // Type qualifiers and modifiers
      @"const",
      @"uniform",
      @"in",
      @"out",
      @"inout",
      @"flat",
      @"noperspective",
      @"inline",
      @"noinline",
      @"pure",
      @"readonly",
      @"writeonly",
      @"buffer",
      @"struct",
      @"layout",
      @"highp",
      @"mediump",
      @"lowp",
      @"export",
      @"workgroup",
      @"pixellocal",

      // Boolean literals
      @"true",
      @"false",
    ];
  });
  return keywords;
}

#pragma mark - SKSL Types

NS_INLINE NSArray<NSString *> *DESKSLTypes()
{
  static NSArray<NSString *> *types = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    types = @[
      // Scalar types
      @"void",
      @"bool",
      @"float",
      @"half",
      @"int",
      @"uint",
      @"short",
      @"ushort",

      // Float vectors
      @"vec2",
      @"vec3",
      @"vec4",
      @"float2",
      @"float3",
      @"float4",

      // Half vectors
      @"half2",
      @"half3",
      @"half4",

      // Integer vectors
      @"ivec2",
      @"ivec3",
      @"ivec4",
      @"int2",
      @"int3",
      @"int4",

      // Unsigned integer vectors
      @"uvec2",
      @"uvec3",
      @"uvec4",
      @"uint2",
      @"uint3",
      @"uint4",

      // Boolean vectors
      @"bvec2",
      @"bvec3",
      @"bvec4",

      // Short vectors
      @"short2",
      @"short3",
      @"short4",
      @"ushort2",
      @"ushort3",
      @"ushort4",

      // Float matrices
      @"mat2",
      @"mat3",
      @"mat4",
      @"float2x2",
      @"float2x3",
      @"float2x4",
      @"float3x2",
      @"float3x3",
      @"float3x4",
      @"float4x2",
      @"float4x3",
      @"float4x4",

      // Half matrices
      @"half2x2",
      @"half2x3",
      @"half2x4",
      @"half3x2",
      @"half3x3",
      @"half3x4",
      @"half4x2",
      @"half4x3",
      @"half4x4",

      // Texture and sampler types
      @"sampler2D",
      @"samplerExternalOES",
      @"sampler2DRect",
      @"texture2D",
      @"readOnlyTexture2D",
      @"writeOnlyTexture2D",
      @"subpassInput",
      @"subpassInputMS",

      // Effect child types (runtime effects)
      @"shader",
      @"colorFilter",
      @"blender",
    ];
  });
  return types;
}

#pragma mark - SKSL Built-in Functions

NS_INLINE NSArray<NSString *> *DESKSLBuiltinFunctions()
{
  static NSArray<NSString *> *functions = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    functions = @[
      // Math - Basic
      @"abs",
      @"sign",
      @"floor",
      @"ceil",
      @"round",
      @"roundEven",
      @"trunc",
      @"fract",
      @"mod",
      @"modf",
      @"min",
      @"max",

      // Math - Power & Exponential
      @"sqrt",
      @"inversesqrt",
      @"pow",
      @"exp",
      @"exp2",
      @"log",
      @"log2",

      // Math - Trigonometric
      @"sin",
      @"cos",
      @"tan",
      @"asin",
      @"acos",
      @"atan",
      @"sinh",
      @"cosh",
      @"tanh",
      @"asinh",
      @"acosh",
      @"atanh",
      @"radians",
      @"degrees",

      // Math - Clamping & Interpolation
      @"clamp",
      @"mix",
      @"step",
      @"smoothstep",
      @"saturate",

      // Vector functions
      @"length",
      @"distance",
      @"dot",
      @"cross",
      @"normalize",
      @"reflect",
      @"refract",
      @"faceforward",

      // Matrix functions
      @"matrixCompMult",
      @"outerProduct",
      @"transpose",
      @"determinant",
      @"inverse",
      @"matrixInverse",

      // Vector comparison
      @"lessThan",
      @"lessThanEqual",
      @"greaterThan",
      @"greaterThanEqual",
      @"equal",
      @"notEqual",

      // Logical functions
      @"any",
      @"all",
      @"not",

      // Bit functions
      @"bitCount",
      @"findLSB",
      @"findMSB",

      // Floating point functions
      @"isnan",
      @"isinf",
      @"floatBitsToInt",
      @"floatBitsToUint",
      @"intBitsToFloat",
      @"uintBitsToFloat",
      @"fma",
      @"frexp",
      @"ldexp",

      // Packing functions
      @"packHalf2x16",
      @"packSnorm2x16",
      @"packSnorm4x8",
      @"packUnorm2x16",
      @"packUnorm4x8",
      @"unpackHalf2x16",
      @"unpackSnorm2x16",
      @"unpackSnorm4x8",
      @"unpackUnorm2x16",
      @"unpackUnorm4x8",

      // sRGB conversion
      @"toLinearSrgb",
      @"fromLinearSrgb",

      // Derivative functions (fragment shader)
      @"dFdx",
      @"dFdy",
      @"fwidth",

      // Texture sampling
      @"sample",
      @"sampleGrad",
      @"sampleLod",
      @"textureRead",
      @"textureWrite",
      @"textureWidth",
      @"textureHeight",

      // Atomic functions
      @"atomicLoad",
      @"atomicStore",
      @"atomicAdd",

      // Barrier functions
      @"storageBarrier",
      @"workgroupBarrier",

      // Subpass functions
      @"subpassLoad",

      // Special
      @"eval",
    ];
  });
  return functions;
}

#pragma mark - DECodeEditorLanguageService

- (NSArray<id<DECodeEditorSyntaxTokenGenerator>> *)syntaxTokenGenerators
{
  // Keywords regex
  NSString *const keywordRegex =
    [NSString stringWithFormat:@"\\b(%@)\\b", [DESKSLKeywords() componentsJoinedByString:@"|"]];

  // Types regex
  NSString *const typeRegex = [NSString stringWithFormat:@"\\b(%@)\\b", [DESKSLTypes() componentsJoinedByString:@"|"]];

  // Built-in functions regex
  NSString *const builtinFunctionRegex =
    [NSString stringWithFormat:@R"(\b(%@)(?=\s*\())", [DESKSLBuiltinFunctions() componentsJoinedByString:@"|"]];

  return @[
    // Keywords (control flow, qualifiers)
    [[DECodeEditorRegexSyntaxTokenGenerator alloc] initWithRegex:keywordRegex
                                                   semanticTypes:{DECodeEditorSyntaxTokenSemanticTypeKeyword}],

    // Types (scalar, vector, matrix, sampler)
    [[DECodeEditorRegexSyntaxTokenGenerator alloc] initWithRegex:typeRegex
                                                   semanticTypes:{DECodeEditorSyntaxTokenSemanticTypeKeyword}],

    // Built-in functions
    [[DECodeEditorRegexSyntaxTokenGenerator alloc] initWithRegex:builtinFunctionRegex
                                                   semanticTypes:{DECodeEditorSyntaxTokenSemanticTypeFunction}],

    // User-defined function names (before parenthesis, not a builtin)
    [[DECodeEditorRegexSyntaxTokenGenerator alloc] initWithRegex:@R"(\b[a-zA-Z_][a-zA-Z0-9_]*(?=\s*\())"
                                                   semanticTypes:{DECodeEditorSyntaxTokenSemanticTypeFunction}],

    // Numeric literals (float, int, hex)
    [[DECodeEditorRegexSyntaxTokenGenerator alloc]
      initWithRegex:
        @R"(\b(0x[0-9a-fA-F]+|\d+\.\d*([eE][+-]?\d+)?[fFhH]?|\d*\.\d+([eE][+-]?\d+)?[fFhH]?|\d+[fFhH]?|\d+[uU]?)\b)"
      semanticTypes:{DECodeEditorSyntaxTokenSemanticTypeValue}],

    // Built-in variables (sk_FragColor, sk_FragCoord, etc.)
    [[DECodeEditorRegexSyntaxTokenGenerator alloc] initWithRegex:@"\\bsk_[a-zA-Z_][a-zA-Z0-9_]*\\b"
                                                   semanticTypes:{DECodeEditorSyntaxTokenSemanticTypeKeyword}],

    // Comments (single-line and multi-line) - must be last to override other matches
    [[DECodeEditorRegexSyntaxTokenGenerator alloc] initWithRegex:@R"(//.*|/\*[\s\S]*?\*/)"
                                                   semanticTypes:{DECodeEditorSyntaxTokenSemanticTypeComment}],
  ];
}

@end
