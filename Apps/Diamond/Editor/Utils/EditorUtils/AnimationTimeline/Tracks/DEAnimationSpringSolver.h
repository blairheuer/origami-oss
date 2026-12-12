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

#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/**
 This is a reusable helper class to do 2D spring solving with the usual params of mass, tension, friction and velocity.
 This always animates from 0-1 with the intention it should be interpolated with a real value for animations.
 */
@interface DEAnimationSpringSolver : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithInitialVelocity:(CGSize)initialVelocity;

/**
 More complex initializer if you want custom params. Using -initWithInitialVelocity will
 use the default settings and is generally what you want for UI consistency.
 */
- (instancetype)initWithMass:(CGFloat)mass
                     tension:(CGFloat)tension
                    friction:(CGFloat)friction
                         fps:(CGFloat)fps // Usually just pass 60 for 60fps simulation
             initialVelocity:(CGSize)initialVelocity NS_DESIGNATED_INITIALIZER;

/// Call this to step the spring simulation and get the current value
- (CGPoint)stepSimulation;

/// Call this to determine if the spring is stable (i.e. the animation has finished)
- (BOOL)isSpringStable;

@end

NS_ASSUME_NONNULL_END
