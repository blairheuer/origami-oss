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
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/**
 * @abstract Abstraction around NSPageController
 *
 * @discussion Subclass for NSPageController with convenience
 * properties.
 * While not limited to this purpose, this can be used for wizards that
 * involve multiple "steps" where the user enters information in
 * sequential order.
 * For example, with the Component System Publishing Wizard
 * See Apple docs: https://developer.apple.com/documentation/appkit/nspagecontroller?language=objc
 */
@interface DEWizardPageController : NSPageController
D_INIT_AND_NEW_UNAVAILABLE

/**
 * @abstract Toggles scrolling
 *
 * @discussion By default, users can swipe on NSPageControllers to navigate
 * between pages.
 * Setting this to no will disable the default scrolling behavior
 */
@property (nonatomic) BOOL isScrollEnabled;

- (instancetype)initWithScrollEnabled:(BOOL)isScrollEnabled NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_NIB_NAME_UNAVAILABLE

@end

NS_ASSUME_NONNULL_END
