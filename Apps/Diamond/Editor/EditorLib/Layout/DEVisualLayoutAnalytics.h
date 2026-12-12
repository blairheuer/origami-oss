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

typedef NS_ENUM(NSUInteger, DEVisualLayoutAnalyticsOperation) {
  DEVisualLayoutAnalyticsOperationNone = 0,
  DEVisualLayoutAnalyticsOperationAdd,
  DEVisualLayoutAnalyticsOperationReorder,
};

NS_ASSUME_NONNULL_BEGIN

@interface DEVisualLayoutAnalytics : NSObject

+ (void)trackSetValue:(DEVisualLayoutAnalyticsOperation)operation
           onPortName:(NSString *)port
      numberOfPatches:(NSUInteger)numOfPatches;
+ (void)trackReorder:(DEVisualLayoutAnalyticsOperation)operation numberOfPatches:(NSUInteger)numOfPatches;
+ (void)trackCommit:(DEVisualLayoutAnalyticsOperation)operation numberOfPatches:(NSUInteger)numOfPatches;
+ (void)trackCancel:(DEVisualLayoutAnalyticsOperation)operation;

@end

NS_ASSUME_NONNULL_END
