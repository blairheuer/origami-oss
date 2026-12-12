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
#import <Utils/DDefines.h>

typedef NS_ENUM(NSUInteger, DEFixedSplitViewOrientation) {
  DEFixedSplitViewOrientationHorizontalLeftAccessory,
  DEFixedSplitViewOrientationHorizontalRightAccessory,
  DEFixedSplitViewOrientationVerticalTopAccessory,
  DEFixedSplitViewOrientationVerticalBottomAccessory,
};

D_FINAL_CLASS
@interface DEFixedSplitView : DEView

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE

@property (nonatomic, assign) DEFixedSplitViewOrientation orientation;
@property (nonatomic, weak) NSView *primaryView;
@property (nonatomic, weak) NSView *accessoryView;
@property (nonatomic, assign) BOOL accessoryViewVisible;
@property (nonatomic, assign) CGFloat accessoryViewSize;
@property (nonatomic, weak) NSView *headerView;
@property (nonatomic, assign) BOOL headerViewVisible;
@property (nonatomic, assign) CGFloat headerViewHeight;

@end
