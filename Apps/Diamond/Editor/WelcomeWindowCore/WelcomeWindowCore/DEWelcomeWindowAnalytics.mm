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

#import "DEWelcomeWindowAnalytics.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorAnalytics/DEAnalytics.h>
#import <EditorAnalytics/DEFalcoAnalytics.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEWelcomeWindowAnalytics

+ (void)trackWelcomeWindowSelect:(NSString *)title
                       libraryID:(nullable NSString *)libraryID
                             url:(nullable NSString *)url
                       onSection:(DEWelcomeWindowAnalyticsSection)section
{
  [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.WelcomeWindowSelected
                                           userInfo:[self infoWithSection:section title:title url:url]];
  [[DEFalcoAnalytics sharedAnalytics] logWelcomeWindowSelected:[self _strFromAnalyticsSection:section]
                                            welcomeWindowTitle:title
                                                           url:url
                                                     libraryID:libraryID];
}

+ (void)trackWelcomeWindowFilter:(NSString *)filter onSection:(DEWelcomeWindowAnalyticsSection)section
{
  [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.WelcomeWindowFilter
                                           userInfo:[self infoWithSection:section title:filter url:nil]];
  [[DEFalcoAnalytics sharedAnalytics] logWelcomeWindowFilter:[self _strFromAnalyticsSection:section]
                                          welcomeWindowTitle:filter
                                                         url:nil];
}

+ (NSString *)_strFromAnalyticsSection:(DEWelcomeWindowAnalyticsSection)section
{
  switch (section) {
    case DEWelcomeWindowAnalyticsSectionPatterns:
      return @"Patterns";
    case DEWelcomeWindowAnalyticsSectionExamples:
      return @"Examples";
    case DEWelcomeWindowAnalyticsSectionTutorials:
      return @"Tutorials";
    case DEWelcomeWindowAnalyticsSectionComponentMarketplace:
      return @"Components";
    case DEWelcomeWindowAnalyticsSectionNone:
      return @"None";
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEWelcomeWindowAnalyticsSection, section);
  }
}

+ (NSDictionary<NSString *, id> *)infoWithSection:(DEWelcomeWindowAnalyticsSection)section
                                            title:(NSString *)title
                                              url:(nullable NSString *)url
{
  NSMutableDictionary<NSString *, id> *info =
    [@{@"welcome_window_section" : [self.class _strFromAnalyticsSection:section], @"welcome_window_title" : title}
      mutableCopy];
  if (url) {
    info[@"url"] = url;
  }
  return info;
}

@end

NS_ASSUME_NONNULL_END
