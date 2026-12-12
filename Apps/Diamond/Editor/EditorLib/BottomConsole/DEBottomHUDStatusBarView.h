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
#import <DYDesktop/DYView.h>
#import <EditorLib/DEBottomHUDSurface.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEBottomHUDStatusBarView;

static const CGFloat DEStatusBarHeight = 34.0;

@protocol DEBottomHUDStatusBarViewDelegate <NSObject>
- (void)statusBarViewDidToggleDrawer:(DEBottomHUDStatusBarView *)view;
- (void)statusBarView:(DEBottomHUDStatusBarView *)view didSelectTabAtIndex:(NSUInteger)index;
- (NSUInteger)getAssetsTotalSizeOfSurfaceAtIndex:(NSUInteger)index;

@end

@interface DEBottomHUDStatusBarView : DYView
D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_FRAME_UNAVAILABLE

- (instancetype)initWithSurfaces:(NSArray<NSViewController<DEBottomHUDSurface> *> *)surfaces NS_DESIGNATED_INITIALIZER;

@property (nonatomic, weak) id<DEBottomHUDStatusBarViewDelegate> delegate;

- (void)setToggleButtonExpanded:(BOOL)expanded;
- (void)selectTabAtIndex:(NSUInteger)index;
- (void)deselectAllTabs;
- (void)updateFPSLabelUI:(NSUInteger)fpsNumber;

@end

NS_ASSUME_NONNULL_END
