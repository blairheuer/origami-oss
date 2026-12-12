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

#import <Foundation/Foundation.h>

#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEWelcomeWindowFilteredContentVM;
@class DEWelcomeWindowItem;

@protocol DEWelcomeWindowComponentsDelegate <NSObject>

- (void)openLayerPickerForItem:(DEWelcomeWindowItem *)item;

@end

/**
 Creates the content of the Welcome Window Components tab.
 */
@protocol DEWelcomeWindowComponentStoreProvider <NSObject>

- (DEWelcomeWindowFilteredContentVM *)componentsViewModelWithDelegate:(id<DEWelcomeWindowComponentsDelegate>)delegate;

@end

/**
 Holds the Component Store provider for the Welcome Window. The provider is set at startup only when
 the Component Store UI is linked; otherwise it is nil and the Components tab is not shown.
 */
@interface DEWelcomeWindowComponentStoreRegistry : NSObject

D_INIT_AND_NEW_UNAVAILABLE

@property (class, nullable, nonatomic, strong) id<DEWelcomeWindowComponentStoreProvider> provider;

@end

NS_ASSUME_NONNULL_END
