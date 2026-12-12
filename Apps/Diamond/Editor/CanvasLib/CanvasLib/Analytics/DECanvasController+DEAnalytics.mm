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

#import "DECanvasController+DEAnalytics.h"

#import <EditorAnalytics/DEAnalytics.h>
#import <EditorAnalytics/DEFalcoAnalytics.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DECommonPatches.h>

#import "DECanvasToolbarItem.h"

@implementation DECanvasController (DEFalcoAnalytics)

- (void)trackToolChange:(id<DECanvasToolbarItem>)tool
{
  if (!tool) {
    return;
  }

  NSString *toolName = tool.name ?: @"Unnamed Tool";
  [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.ToolSelected userInfo:@{@"tool" : toolName}];
  [[DEFalcoAnalytics sharedAnalytics] logToolSelected:toolName];
}

- (void)trackToolUsed:(id<DECanvasToolbarItem>)tool
{
  if (!tool) {
    return;
  }

  NSString *toolName = tool.name ?: @"Unnamed Tool";
  NSNumber *localComponent = @(DEPatchPrototypeLocalComponent(self.currentContainer.prototype));
  NSDictionary<NSString *, id> *userInfo = @{@"tool" : toolName, @"local_component" : localComponent};
  [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.ToolUsed userInfo:userInfo];
  [[DEFalcoAnalytics sharedAnalytics] logToolUsed:toolName localComponent:localComponent.boolValue];
}

- (void)trackArtboardCreatedForArtboardCountAfterInsertion:(NSUInteger)stateCount
{
  NSMutableDictionary *userInfo = [NSMutableDictionary dictionary];
  userInfo[@"number_of_artboards"] = @(stateCount);
  userInfo[@"cause_type"] = @"Screen State";
  [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.ArtboardCreated userInfo:userInfo];
  [[DEFalcoAnalytics sharedAnalytics] logArtboardCreated:@(stateCount) causeType:@"Screen State"];
}

@end
