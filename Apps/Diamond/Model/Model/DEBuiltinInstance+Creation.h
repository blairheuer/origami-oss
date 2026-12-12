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

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

#import <Model/DEIdentifier.h>
#import <Model/DEPatchModel.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEBuiltinInstance (Creation)

+ (instancetype)publishedInputPatchForPort:(DEPortModel *)model position:(CGPoint)position;

+ (instancetype)publishedOutputPatchForPort:(DEPortModel *)model position:(CGPoint)position;

+ (instancetype)publishedPatchForPort:(DEPortModel *)model isInput:(BOOL)isInput position:(CGPoint)position;

+ (instancetype)layerOutputPatchForPort:(DEPortModel *)layerPort
                           onLayerPatch:(DEPatchInstance *)layerPatch
                               position:(CGPoint)position;

// This version generally shouldn't be used, but sometimes we need to insert
// a binding patch with an identifier (e.g. when inserting OrigamiJS)
+ (instancetype)layerOutputPatchForPort:(DEPortModel *)layerPort
                           onLayerPatch:(DEPatchInstance *)layerPatch
                         withIdentifier:(DEIdentifier)identifier
                               position:(CGPoint)position;

+ (instancetype)bindingPatchModelBasedOffPort:(DEPortModel *)layerPort
                                   vectorPort:(nullable DEPortModel *)vectorPort
                                 onLayerPatch:(DEPatchInstance *)layerPatch
                                    component:(NSUInteger)component
                                     position:(CGPoint)position;

@end

NS_ASSUME_NONNULL_END
