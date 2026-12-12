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

#import <diamond/foundation/render_layer.h>

#pragma mark - Align Items

BOOL deSemaphoreLayoutAlignItemsValid(NSString *alignItems);
CGFloat deSemaphoreLayoutAlignItemsRead(NSString *alignItems);
NSString *deSemaphoreLayoutAlignItemsWrite(CGFloat alignItems);

#pragma mark - Align Self

using diamond::engine::FlexAlignSelf;

NSString *deSemaphoreLayoutAlignSelfWrite(FlexAlignSelf alignSelf);

#pragma mark - Anchor

BOOL deSemaphoreLayoutAnchorValid(NSString *anchor);
CGFloat deSemaphoreLayoutAnchorRead(NSString *anchor);

#pragma mark - Direction

using diamond::engine::FlexDirection;

BOOL deSemaphoreLayoutDirectionValid(NSString *direction);
FlexDirection deSemaphoreLayoutDirectionRead(NSString *direction);
NSString *deSemaphoreLayoutDirectionWrite(FlexDirection direction);

#pragma mark - Justify Content

NSString *deSemaphoreLayoutJustifyContentWrite(CGFloat justifyContent);

#pragma mark - Flex Grow

#pragma mark - Position

BOOL deSemaphoreLayoutPositionValid(NSString *position);
BOOL deSemaphoreLayoutPositionRead(NSString *position);
NSString *deSemaphoreLayoutPositionWrite(BOOL absolutePosition);

#pragma mark - Wrap

NSString *deSemaphoreLayoutWrapWrite(BOOL wrap);

#pragma mark - ContentMode

diamond::engine::ContentMode deSemaphoreFillContentModeRead(NSString *fillBehavior);
NSString *deSemaphoreFillContentModeWrite(diamond::engine::ContentMode contentMode);

#pragma mark - Blend Mode

diamond::engine::BlendMode deSemaphoreBlendModeRead(NSString *blendMode);

#pragma mark - Sublayer Stacking

BOOL deSemaphoreLayoutStackValid(NSString *stack);
diamond::engine::SublayerStacking deSemaphoreLayoutStackRead(NSString *stack);
