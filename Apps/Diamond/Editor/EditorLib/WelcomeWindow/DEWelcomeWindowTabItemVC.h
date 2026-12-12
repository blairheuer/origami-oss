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
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEWelcomeWindowCollectionContentVC;

@protocol DEWelcomeWindowTabItemPreferencesDelegate <NSObject>

- (void)openComponentsPreferences;

@end

D_FINAL_CLASS
@interface DEWelcomeWindowTabItemVC : NSViewController

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

- (instancetype)initWithCollectionVC:(DEWelcomeWindowCollectionContentVC *)controller
                               title:(NSString *)title
                            iconName:(NSString *)iconName
               withPreferencesButton:(BOOL)withPreferencesButton NS_DESIGNATED_INITIALIZER;

@property (nonatomic, readonly) NSImage *icon;

@property (nonatomic, weak) id<DEWelcomeWindowTabItemPreferencesDelegate> delegate;

@property (nonatomic) NSSearchField *searchField;

- (void)showToastWithMessage:(NSString *)message;

@end

NS_ASSUME_NONNULL_END
