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

#import "DRCALayer.h"

#import <RendererBase/DRCALayerReuseKey.h>

// We need to manually implement the setters and getters for the protocol properties. or at least be explicit about it.
// we're using SYNTHESIZE_LAYER_STORAGE_PROTOCOL Macro to tell the compiler explicitly to automatically generate those for us.

@implementation DRCALayer

SYNTHESIZE_LAYER_STORAGE_PROTOCOL();
@synthesize dr_gradientLayer = _dr_gradientLayer;

@end

@implementation DRCAShapeLayer

SYNTHESIZE_LAYER_STORAGE_PROTOCOL();
@synthesize dr_gradientLayer = _dr_gradientLayer;
@synthesize dr_strokeGradientLayer = _dr_strokeGradientLayer;

@end

@implementation DRCATransformLayer

SYNTHESIZE_LAYER_STORAGE_PROTOCOL();

@end

@implementation DRCAEmitterLayer

SYNTHESIZE_LAYER_STORAGE_PROTOCOL();

@end
