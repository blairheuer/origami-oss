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

#import "DEAnalyticsUser.h"

#import "DEAnalyticsKeychain.h"

@implementation DEAnalyticsUser

+ (BOOL)userIsValidForTrackingAnalytics
{
  // Ensure we were able to get a valid unique identifier for analytics
  return self.userName.length > 0;
}

+ (NSString *)userName
{
  static NSString *userName = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
      // Use generic UUID from device keychain as the effective username for privacy
      userName = [DEAnalyticsKeychain sharedKeychain].storedDeviceIdentifier;
  });
  return userName;
}

+ (NSString *)hostName
{
  static NSString *hostName = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
      // Don't log host name for external builds as this could leak usernames
      hostName = @"";
  });
  return hostName;
}

@end
