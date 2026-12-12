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

#import <Common/DPlatformDefines.h>
#import <DYLayout/DYViewProtocol.h>
#import <Utils/DDefines.h>

@class DYEdgeInsets;
@class DYPosition;
@class DYSize;

NS_ASSUME_NONNULL_BEGIN

/// This class represents a leaf node in a layout.
/// It has the same properties as Origami for handling layout. It needs a managed view.
/// see examples of its usage in the unit tests.
@interface DYNode : NSObject
D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithView:(id<DYViewProtocol>)view NS_DESIGNATED_INITIALIZER;

+ (instancetype)newWithView:(id<DYViewProtocol>)view;

@property (nonatomic, strong) DYPosition *origin;
@property (nonatomic, strong) DYSize *size;
@property (nonatomic, strong) DYEdgeInsets *margins;

/// By default is true, use this property to determine if a managed view should be visible or not.
@property (nonatomic, assign) BOOL enable;

/// Reference to its parent. It can be nil.
@property (nullable, nonatomic, weak) __kindof DYNode *parent;

// This is the computed frame size from the last layout pass.
// Overall should not be used in any case other than tests.
@property (nonatomic, readonly) CGRect computedFrame;

/// For managed views that conform to DYAutoSizableView and have explicitly being set to Auto
/// or DYAutoSizableView that have a fixed size.
@property (nonatomic, readonly) BOOL supportsAutoSizing;

@property (nonatomic, readonly) BOOL hasFixedSize;

/// Call this method when you need to recompute the layout.
- (void)setNeedsLayout;

@end

NS_ASSUME_NONNULL_END
