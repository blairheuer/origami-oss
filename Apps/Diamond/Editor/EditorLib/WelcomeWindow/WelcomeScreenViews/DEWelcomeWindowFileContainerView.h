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

#import <DYDesktop/DYContainerView.h>
#import <Model/DEWelcomeWindowSection.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEWelcomeWindowFileContainerView;
@class DEWelcomeWindowSidebarItem;
@class DEWelcomeWindowSidebarSectionItem;

@protocol DEWelcomeWindowFileContainerViewDelegate <NSObject>

- (void)welcomeWindowFileContainerView:(DEWelcomeWindowFileContainerView *)view
                      didSelectSection:(DEWelcomeWindowSidebarSectionItem *)sectionItem
                                  item:(DEWelcomeWindowSidebarItem *)item;

@end

@interface DEWelcomeWindowFileContainerView : DYContainerView

D_INIT_WITH_FRAME_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE

@property (nonatomic, copy) NSArray<DEWelcomeWindowSidebarSectionItem *> *items;

@property (nonatomic, weak) id<DEWelcomeWindowFileContainerViewDelegate> delegate;

- (void)updateGettingStartedSection:(DEWelcomeWindowSidebarSectionItem *)newGettingStarted
                           oldIndex:(NSInteger)oldIndex
                           newIndex:(NSInteger)newIndex;

- (void)selectGettingStartedSectionItem:(NSUInteger)tabIndex;

@end

NS_ASSUME_NONNULL_END
