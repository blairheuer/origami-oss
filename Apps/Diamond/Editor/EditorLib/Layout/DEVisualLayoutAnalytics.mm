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

#import "DEVisualLayoutAnalytics.h"

#import <EditorAnalytics/DEAnalytics.h>
#import <EditorAnalytics/DEFalcoAnalytics.h>

@implementation DEVisualLayoutAnalytics

+ (void)trackSetValue:(DEVisualLayoutAnalyticsOperation)operation
           onPortName:(NSString *)port
      numberOfPatches:(NSUInteger)numOfPatches
{
  [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.VisualLayoutOperationSetValue
                                           userInfo:[self infoWithOperation:operation
                                                                       port:port
                                                            numberOfPatches:numOfPatches]];
  [[DEFalcoAnalytics sharedAnalytics] logVisualLayoutOperationSetValue:@(operation)
                                                        numberOfLayers:@(numOfPatches)
                                                                  port:port];
}

+ (void)trackReorder:(DEVisualLayoutAnalyticsOperation)operation numberOfPatches:(NSUInteger)numOfPatches
{
  [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.VisualLayoutOperationForReorder
                                           userInfo:[self infoWithOperation:operation
                                                                       port:nil
                                                            numberOfPatches:numOfPatches]];
  [[DEFalcoAnalytics sharedAnalytics] logVisualLayoutOperationForReorder:@(operation)
                                                          numberOfLayers:@(numOfPatches)
                                                                    port:nil];
}

+ (void)trackCommit:(DEVisualLayoutAnalyticsOperation)operation numberOfPatches:(NSUInteger)numOfPatches
{
  [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.VisualLayoutOperationCommit
                                           userInfo:[self infoWithOperation:operation
                                                                       port:nil
                                                            numberOfPatches:numOfPatches]];
  [[DEFalcoAnalytics sharedAnalytics] logVisualLayoutOperationCommit:@(operation)
                                                      numberOfLayers:@(numOfPatches)
                                                                port:nil];
}

+ (void)trackCancel:(DEVisualLayoutAnalyticsOperation)operation
{
  [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.VisualLayoutOperationCancel
                                           userInfo:[self infoWithOperation:operation port:nil numberOfPatches:0]];
  [[DEFalcoAnalytics sharedAnalytics] logVisualLayoutOperationCancel:@(operation) numberOfLayers:0 port:nil];
}

+ (NSDictionary<NSString *, id> *)infoWithOperation:(DEVisualLayoutAnalyticsOperation)operation
                                               port:(nullable NSString *)port
                                    numberOfPatches:(NSUInteger)numberOfPatches
{
  NSMutableDictionary<NSString *, id> *info =
    [@{@"operation" : @(operation), @"number_of_layers" : @(numberOfPatches)} mutableCopy];
  if (port) {
    info[@"port"] = port;
  }
  return info;
}

@end
