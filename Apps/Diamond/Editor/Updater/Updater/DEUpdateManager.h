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

#import <AppKit/AppKit.h>

NS_ASSUME_NONNULL_BEGIN

/// Notification sent whenever an update has been downloaded and can be installed.
extern NSString *const DEUpdateManagerDidReceiveUpdate;
/// Key in notification containing the update invocation.
extern NSString *const DEUpdateManagerDidReceiveUpdateInvocation;

@interface DEUpdateManager : NSObject

+ (instancetype)sharedInstance;

// Call this to inform the update manager the application is launched. It may trigger
// the latest release notes to show, if appropriate
- (void)applicationFinishedLaunching;

/// Passes validation to Sparkle and updates title based on what we want to show.
- (BOOL)validateMenuItem:(NSMenuItem *)menuItem;

/// Passes a check for updates to Sparkle.
- (IBAction)checkForUpdates:(id)sender;

/// Whether an update will be installed on quit, meaning we have downloaded an update.
@property (nonatomic, readonly, assign) BOOL willInstallUpdateOnQuit;

@end

NS_ASSUME_NONNULL_END
