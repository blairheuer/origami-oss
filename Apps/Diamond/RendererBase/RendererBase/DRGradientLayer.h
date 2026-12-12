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
#import <QuartzCore/QuartzCore.h>

#if TARGET_OS_IPHONE
#import <UIKit/UIKit.h>
#endif

#import <Common/DPlatformDefines.h>
#import <RendererBase/DRCALayerStorageProtocol.h>
#import <diamond/foundation/render_layer.h>

@interface DRGradientLayer : CALayer <DRCALayerStorageProtocol>

@property (nonatomic, readwrite, assign) diamond::engine::GradientType type;

@property (nonatomic, readwrite, copy) NSArray<DRColor *> *colors;
@property (nonatomic, readwrite, copy) NSArray<NSNumber *> *locations;

@property (nonatomic, readwrite, assign) CGPoint startPoint;
@property (nonatomic, readwrite, assign) CGPoint endPoint;

/// Configures gradient layer from a GradientColor value - populates its type, start and end positions, and stops
- (void)configureWithGradientColor:(const diamond::engine::GradientColor &)gradientColor;

/// Configures gradient layer from a GradientColor value with a mask path for custom shapes (e.g., circular).
- (void)configureWithGradientColor:(const diamond::engine::GradientColor &)gradientColor maskPath:(CGPathRef)maskPath;

@end
