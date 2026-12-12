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
#import <EditorLib/DEEditorStatusHostView.h>
#import <EditorLib/DEPatchUpgradeController.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@protocol DEPatchUpgradeReviewViewControllerDelegate;

@interface DEPatchUpgradeReviewViewController : NSViewController <DEEditorStatusResponder>
D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

- (instancetype)initWithDelegate:(nullable id<DEPatchUpgradeReviewViewControllerDelegate>)delegate
  NS_DESIGNATED_INITIALIZER;

- (void)present:(NSUInteger)upgradeCount;

- (void)dismissEditorStatus;

@end

@protocol DEPatchUpgradeReviewViewControllerDelegate <NSObject>

- (void)upgradeReviewPressedRevertChanges;

- (void)showUpgradeEditorStatus:(DEEditorStatusHostView *)editorStatus;

- (void)closeUpgradeEditorStatus:(DEEditorStatusHostView *)editorStatus;

@end

NS_ASSUME_NONNULL_END
