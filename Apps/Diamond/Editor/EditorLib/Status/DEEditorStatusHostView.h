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

#import <DYDesktop/DYView.h>
#import <Utils/DDefines.h>

@interface DEEditorStatusHostView : DYView <DYAutoSizableView>

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE

+ (instancetype)newWithMessage:(NSString *)message;

+ (instancetype)newProgressWithMessage:(NSString *)message;

+ (instancetype)newActionWithMessage:(NSString *)message actionLabel:(NSString *)actionLabel;

// Updates the frame of the status view to fit within the the parent frame (of the editor).
- (void)setFrameBasedOnParentFrame:(CGRect)parentFrame;

// An object that can be used in reference to reference this status.
@property (nonatomic, copy) id identifiableObject;

/// Whether to dismiss this on click on empty space. True for all non-progress toasts.
@property (nonatomic, readonly, assign) BOOL dismissOnClick;

@end

@protocol DEEditorStatusResponder <NSObject>

- (void)editorStatusDidClickEmptySpace:(DEEditorStatusHostView *)editorStatus;
- (void)editorStatusDidClickButton:(DEEditorStatusHostView *)editorStatus;

@end
