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

#import <RendererBase/DRIdentifier.h>
#import <diamond/foundation/types.h>

#pragma mark - DRShapePathKey

// Used to uniquely identify various paths that can be set on a layer from the information used to create it
// so we can know when we have to recreate it and when we can reuse it.
@interface DRShapePathKey : NSObject

// Create methods for various types of paths.
+ (instancetype)newWithRenderPathIdentifier:(DRIdentifier)renderPathIdentifier;
+ (instancetype)newWithEllipseForRect:(const CGRect &)rect adjustment:(CGFloat)adjustment;
+ (instancetype)newWithRectangleForRect:(const CGRect &)rect
                                 radius:(const diamond::engine::FloatVec4 &)radius
                          smoothCorners:(BOOL)smoothCorners
                             adjustment:(CGFloat)adjustment;

// Equality checkers for varius types of paths.
- (BOOL)isEqualToRenderPathIdentifier:(DRIdentifier)renderPathIdentifier;
- (BOOL)isEqualToEllipseForRect:(const CGRect &)rect adjustment:(CGFloat)adjustment;
- (BOOL)isEqualToRectangleForRect:(const CGRect &)rect
                           radius:(const diamond::engine::FloatVec4 &)radius
                    smoothCorners:(BOOL)smoothCorners
                       adjustment:(CGFloat)adjustment;

@end
