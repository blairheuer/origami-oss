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
#import <DYDesktop/DYViewController.h>
#import <Utils/DDefines.h>

@class DEWelcomeWindowCollectionContentVC;
@class DEWelcomeWindowFilteredContentVM;

NS_ASSUME_NONNULL_BEGIN

@protocol DEWelcomeWindowCollectionContentVCSearchDelegate <NSObject>

/**
 * Called when users change search field in the collection view controller. This is used to sync the search text with other view controllers.
 * @param controller The collection view controller that performed the search.
 * @param searchText The text to search for.
 */
- (void)collectionViewController:(DEWelcomeWindowCollectionContentVC *)controller syncSearchText:(NSString *)searchText;

@end

D_FINAL_CLASS
@interface DEWelcomeWindowCollectionContentVC : NSViewController

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

- (instancetype)initWithVM:(__kindof DEWelcomeWindowFilteredContentVM *)vm;
- (void)updateSearchText:(NSString *)searchText;

@property (nonatomic, strong) DEWelcomeWindowFilteredContentVM *viewModel;
@property (nonatomic, weak) id<DEWelcomeWindowCollectionContentVCSearchDelegate> syncSearchDelegate;

/**
 * Handle search with the given text.
 * @param searchText The text to search for.
 */
- (void)updateSearchTextWithoutSync:(NSString *)searchText;

- (void)showComponentLibraryWithIdentifier:(NSString *)libraryIdentifier;

@end

NS_ASSUME_NONNULL_END
