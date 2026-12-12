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

#import <DEView/DEView.h>
#import <DYLayout/DYLayout.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/// Creates a standard NSButton (Push Button Style) that works with DYLayout
@interface DYPushButton : NSButton <DYAutoSizableView>

D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_FRAME_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

- (instancetype)init NS_DESIGNATED_INITIALIZER;

@end

// Push buttons come with some weird invisible spacing by kDYPushButtonAdjustmentMarginValue
// In order to get rid of this, use kDYPushButtonAdjustmentMarginValue to update node margins
static const CGFloat kDYPushButtonAdjustmentMarginValue = -6;
/// Perform a common adjustment of the node for DYPushButton. See comments in implementation.
DYNode *DYPushButtonAdjustNode(DYNode *const node);

NS_ASSUME_NONNULL_END
