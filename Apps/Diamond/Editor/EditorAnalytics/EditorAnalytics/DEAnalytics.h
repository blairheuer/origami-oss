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

#import <EditorAnalytics/DEAnalyticsEvents.h>
#import <EditorAnalytics/DEFalcoAnalyticsTypes.h>
#import <Utils/DDefines.h>

@protocol DEAnalyticsDestination;

// Wrapper around PFAnalytics so we can more easily replace or disable.
@interface DEAnalytics : NSObject

@property (class, nonatomic, readonly, strong) DEAnalytics *sharedAnalytics;

- (void)registerDestination:(id<DEAnalyticsDestination>)destination;
- (void)unregisterDestination:(id<DEAnalyticsDestination>)destination;

// Used to track custom events. Additional information about the user will automatically be filled
// shorthand for calling -trackEventWithName:event userInfo:nil
- (void)trackEventWithName:(NSString *)event;

// Used to track custom events. Additional information about the user will automatically be filled and
// user info should only contain information about the specific event (e.g. which patch was inserted)
- (void)trackEventWithName:(NSString *)event userInfo:(NSDictionary *)userInfo;

// If one of the convenience methods is uses module will default to "Origami" or "Origami External"
- (void)trackEventWithName:(NSString *)event module:(NSString *)module userInfo:(NSDictionary *)userInfo;

@end
