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

#import <Utils/DDefines.h>
#import <ViewUtils/DEFixedSplitView.h>

/**
 A view controller that hosts 2 child view controllers and arranges them
 either horizontally or vertically with one view controller filling the rest of the space
 It's like an NSSplitViewController but the divider can't be moved
 */
D_FINAL_CLASS
@interface DEFixedSplitViewController : NSViewController

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

+ (instancetype)controllerWithOrientation:(DEFixedSplitViewOrientation)orientation
                    primaryViewController:(NSViewController *)primaryViewController
                  accessoryViewController:(NSViewController *)accessoryViewController
                        accessoryViewSize:(CGFloat)accessoryViewSize
                     headerViewController:(NSViewController *)headerViewController;

@property (nonatomic, readonly, assign) DEFixedSplitViewOrientation orientation;
@property (nonatomic, readonly, strong) NSViewController *primaryViewController;
@property (nonatomic, readonly, strong) NSViewController *accessoryViewController;
@property (nonatomic, readonly, strong) NSViewController *headerViewController;
@property (nonatomic, readonly, assign) CGFloat accessoryViewSize;

/**
 Can be used to show or hide the accessory view controller
 */
@property (nonatomic, assign) BOOL accessoryViewControllerVisible;

/**
 Can be used to show or hide the header view controller
 */
@property (nonatomic, assign) BOOL headerViewControllerVisible;

@property (nonatomic, assign) CGFloat headerViewHeight;

@end
