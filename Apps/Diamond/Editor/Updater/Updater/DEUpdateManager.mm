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

#import "DEUpdateManager.h"

#import "DEUpdateMenuValidator.h"

NS_ASSUME_NONNULL_BEGIN

NSString *const DEUpdateManagerDidReceiveUpdate = @"DEUpdateManagerDidReceiveUpdate";
NSString *const DEUpdateManagerDidReceiveUpdateInvocation = @"invocation";

/// Open-source builds have no auto-update: the menu item reads
/// "No Updates For Local Builds" and stays disabled.
@implementation DEUpdateManager

+ (instancetype)sharedInstance
{
  static DEUpdateManager *sharedInstance = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    sharedInstance = [DEUpdateManager new];
  });
  return sharedInstance;
}

- (void)applicationFinishedLaunching
{
  DEUpdateMenuValidatorEnsureLinked();
}

- (BOOL)validateMenuItem:(NSMenuItem *)menuItem
{
  menuItem.title = NSLocalizedString(@"No Updates For Local Builds", nil);
  return NO;
}

- (IBAction)checkForUpdates:(id)sender
{
}

@end

NS_ASSUME_NONNULL_END
