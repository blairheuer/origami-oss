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

#import <Cocoa/Cocoa.h>
#import <EditorLib/DEBottomHUDSurface.h>
#import <Utils/DDefines.h>

@class DEBottomHUDStatusBarView;
@class DEBottomHUDViewController;

NS_ASSUME_NONNULL_BEGIN

/**
 Defines the root container view controller that contains the bottom HUD and primary view controller.
 */
@interface DEBottomHUDContainerViewController : NSViewController
D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

@property (nonatomic, readonly) BOOL isDrawerExpanded;
@property (nonatomic, readonly) DEBottomHUDViewController *bottomHUDViewController;

- (instancetype)initWithPrimaryViewController:(NSViewController *)primaryViewController
                                     surfaces:(NSArray<NSViewController<DEBottomHUDSurface> *> *)surfaces;
- (void)toggleDrawerForStatusBarView:(DEBottomHUDStatusBarView *)view;
- (void)showSurfaceAtIndex:(NSUInteger)index;
- (nullable NSViewController<DEBottomHUDSurface> *)selectedSurface;

@end

NS_ASSUME_NONNULL_END
