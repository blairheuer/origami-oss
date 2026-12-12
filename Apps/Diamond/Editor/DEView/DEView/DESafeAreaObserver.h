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

extern NSString *const DEViewSafeAreaInsetsDidChangeNotification;
extern NSString *const DEViewSafeAreaInsetsDidChangeInsetsKey;

/**
 This object observes notifications about safe area insets
 changing which we expect a view controller to send us on certain
 macOS versions.
 */
@interface DESafeAreaObserver : NSObject
D_INIT_AND_NEW_UNAVAILABLE

/// Defaults to NO, must be set to YES to start getting notifications
@property (nonatomic, assign) BOOL enabled;

- (instancetype)initWithChangedCallback:(void (^)(NSEdgeInsets newSafeAreaInsets))onChanged NS_DESIGNATED_INITIALIZER;

@end

NS_ASSUME_NONNULL_END
