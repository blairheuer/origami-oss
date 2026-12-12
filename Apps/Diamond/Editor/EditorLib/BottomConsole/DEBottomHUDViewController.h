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
#import <Renderer/DREvaluator.h>
#import <Utils/DDefines.h>

@class DEBottomHUDStatusBarView;

NS_ASSUME_NONNULL_BEGIN

/**
 Defines the view controller for the Bottom HUD with status bar and expandable drawer
 */
@interface DEBottomHUDViewController : NSViewController <DREvaluatorObserver>
D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

- (instancetype)initWithSurfaces:(NSArray<NSViewController<DEBottomHUDSurface> *> *)surfaces NS_DESIGNATED_INITIALIZER;
- (nullable NSViewController<DEBottomHUDSurface> *)selectedSurface;
- (void)selectTabAtIndex:(NSUInteger)index;

/**
 * Used by the Bottom HUD Container to connect statusBarViewDelegate
 */
@property (nonatomic, readonly) DEBottomHUDStatusBarView *statusBarView;

@end

NS_ASSUME_NONNULL_END
