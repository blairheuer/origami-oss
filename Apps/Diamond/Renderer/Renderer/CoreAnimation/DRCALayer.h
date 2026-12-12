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

#import <QuartzCore/QuartzCore.h>

#import <RendererBase/DRCALayerStorageProtocol.h>
#import <RendererBase/DRDefines.h>
#import <diamond/foundation/types.h>

@class DRGradientLayer;

// Make sure our derived classes conform to DRCALayerStorageProtocol to have access to the
// our defined properties like dr_identifier or dr_reuseKey.
@interface DRCAShapeLayer : CAShapeLayer <DRCALayerStorageProtocol>
@property (nonatomic, strong) DRGradientLayer *dr_gradientLayer;
@property (nonatomic, strong) DRGradientLayer *dr_strokeGradientLayer;
@end

@interface DRCALayer : CALayer <DRCALayerStorageProtocol>
@property (nonatomic, strong) DRGradientLayer *dr_gradientLayer;
@end

/// A CATransformLayer-based layer for Perspective Groups.
/// CATransformLayer preserves 3D transforms through the sublayer hierarchy,
/// unlike regular CALayer which flattens sublayers into 2D.
@interface DRCATransformLayer : CATransformLayer <DRCALayerStorageProtocol>
@end

@interface DRCAEmitterLayer : CAEmitterLayer <DRCALayerStorageProtocol>
@end
