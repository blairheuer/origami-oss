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

#import <Foundation/Foundation.h>

#import <Model/DEPatchModel.h>

NS_ASSUME_NONNULL_BEGIN

/**
 * Category on DEPatchInstance for extracting uniform ports from SKSL shader code.
 *
 * This follows the same pattern as DEPatchInstance+JS for JavaScript patches,
 * allowing dynamic port creation based on uniform declarations in the shader.
 */
@interface DEPatchInstance (Shader)

/**
 * Creates a new patch model with input ports generated from SKSL uniform declarations.
 *
 * @param uniformsJSON JSON string containing uniform metadata from shader compilation.
 *                     Expected format: [{"name": "...", "type": "...", ...}, ...]
 * @param error Optional pointer to receive error message on failure.
 * @return A new DEPatchInstance with updated input ports, or nil on error.
 *
 * Type mapping from SKSL to Origami:
 *   - float, half → Float
 *   - int → Integer
 *   - float2, half2, int2 → FloatVec2
 *   - float3, half3, int3 → FloatVec3
 *   - float4, half4, int4 → FloatVec4
 *   - layout(color) float4 → GradientColor (Color type)
 *
 * Port identifiers are preserved for existing ports when the count matches,
 * preventing cable disconnection when re-editing the shader.
 */
- (nullable instancetype)modelWithPortsFromUniformsJSON:(NSString *)uniformsJSON
                                                  error:(NSString *_Nullable *_Nullable)error;

@end

NS_ASSUME_NONNULL_END
