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

#import <AppKit/AppKit.h>
#import <DYDesktop/DYContainerView.h>
#import <EditorLib/DESystemPublishingWizardHeaderViewModel.h>

NS_ASSUME_NONNULL_BEGIN

@class DESystemPublishingWizardHeaderView;

@protocol DESystemPublishingWizardHeaderViewDelegate <NSObject>

- (void)headerView:(DESystemPublishingWizardHeaderView *)headerView didPressStepAtIndex:(NSUInteger)index;

@end

/**
 * @abstract Displays metadata for steps in the Component Publishing flow
 *
 * @abstract Shows title, subtitle and a completion indicator for each
 * individual step in the Component Publishing wizard. Each step is meant to be visible
 * at all times, regardless of completion status.
 */
@interface DESystemPublishingWizardHeaderView : DYContainerView <DYAutoSizableView>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithDelegate:(id<DESystemPublishingWizardHeaderViewDelegate>)delegate
                       viewModel:(DESystemPublishingWizardHeaderViewModel *)viewModel NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE

- (void)setSelectedStep:(NSUInteger)index;

- (void)updateModelAtIndex:(NSUInteger)index withModel:(DESystemPublishingWizardHeaderStepModel *)model;

@end

NS_ASSUME_NONNULL_END
