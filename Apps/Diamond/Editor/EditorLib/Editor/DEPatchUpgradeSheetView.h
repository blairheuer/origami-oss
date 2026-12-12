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
#import <DYDesktop/DYContainerView.h>
#import <EditorLib/DEPatchUpgradeCollectionView.h>
#import <EditorLib/DEPatchUpgradeComparisonView.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@protocol DEPatchUpgradeSheetViewDelegate;

@interface DEPatchUpgradeSheetView : DYContainerView <NSGestureRecognizerDelegate>

D_INIT_AND_NEW_UNAVAILABLE

@property DEPatchUpgradeCollectionView *upgradesView;
@property DEPatchUpgradeComparisonView *comparisonView;

- (instancetype)initWithDelegate:(id<DEPatchUpgradeSheetViewDelegate>)delegate NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE

- (void)setUpdateButtonEnabled:(BOOL)enabled;

@end

@protocol DEPatchUpgradeSheetViewDelegate <NSObject>

- (void)pressedUpdate:(id)sender;

- (void)pressedCancel:(id)sender;

@end

NS_ASSUME_NONNULL_END
