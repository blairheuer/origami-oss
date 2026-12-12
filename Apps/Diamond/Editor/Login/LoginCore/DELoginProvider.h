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

@protocol DELoginNotification;
@protocol DELoginNotificationDelegate;
@protocol DELoginObserver;
@protocol DELoginToolbarButton;

NS_ASSUME_NONNULL_BEGIN

/// What the editor may ask the login implementation. Observers are held weakly.
@protocol DELoginProvider <NSObject>

@property (nonatomic, readonly, getter=isLoggedIn) BOOL loggedIn;
@property (nullable, nonatomic, readonly, copy) NSString *graphAccessToken;

- (void)addObserver:(id<DELoginObserver>)observer;
- (void)removeObserver:(id<DELoginObserver>)observer;

/// The login item for the application menu.
- (NSMenuItem *)newApplicationMenuItem;
/// The login item for the debug menu.
- (NSMenuItem *)newDebugMenuItem;

- (id<DELoginToolbarButton>)newToolbarButton;

/// Also checks the certificate and presents the notification when it needs renewing.
- (id<DELoginNotification>)newCertificateNotificationWithDelegate:(id<DELoginNotificationDelegate>)delegate;

@end

NS_ASSUME_NONNULL_END
