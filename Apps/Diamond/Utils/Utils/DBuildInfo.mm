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

#import "DBuildInfo.h"

#if TARGET_OS_OSX
#import <AppKit/AppKit.h>
#else
#import <UIKit/UIKit.h>
#endif

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *_Nullable DBuildInfoPlistString(NSString *key)
{
  const id value = [NSBundle mainBundle].infoDictionary[key];
  if (NSNumber *number = DESafeCastToClass(value, NSNumber)) {
    return number.stringValue;
  }
  NSString *string = DESafeCastToClass(value, NSString);
  return string.length > 0 ? string : nil;
}

static NSDate *_Nullable DBuildInfoPlistDate(NSString *key)
{
  const NSTimeInterval seconds = DBuildInfoPlistString(key).doubleValue;
  return seconds != 0 ? [NSDate dateWithTimeIntervalSince1970:seconds] : nil;
}

@implementation DBuildInfo

+ (DBuildFlavor)flavor
{
  // This is based on information in the main bundle, so it will not change during a run.
  static DBuildFlavor flavorForBuildInfo = DBuildFlavorUnknown;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSString *const buildVariant = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"DEBuildVariant"];
    // Build variants set in Info.plist (DEBuildVariant).
    if ([buildVariant isEqualToString:@"OrigamiBuildTypeExternalRelease"]) {
      flavorForBuildInfo = DBuildFlavorExternalRelease;
    } else if ([buildVariant isEqualToString:@"OrigamiBuildTypeExternalBeta"]) {
      flavorForBuildInfo = DBuildFlavorExternalBeta;
    } else if ([buildVariant isEqualToString:@"OrigamiBuildTypeInternalProduction"]) {
      flavorForBuildInfo = DBuildFlavorRelease;
    } else if ([buildVariant isEqualToString:@"OrigamiBuildTypeInternalBeta"]) {
      flavorForBuildInfo = DBuildFlavorBeta;
    } else if ([buildVariant isEqualToString:@"OrigamiBuildTypeInternalAlpha"]) {
      flavorForBuildInfo = DBuildFlavorAlpha;
    } else if ([buildVariant isEqualToString:@"OrigamiBuildTypeInternalLocal"]) {
      flavorForBuildInfo = DBuildFlavorDev;
    }
  });
  return flavorForBuildInfo;
}

+ (BOOL)flavorIsBetaOrNewer
{
  // This is based on information in the main bundle, so it will not change during a run.
  static BOOL isBetaOrNewer = NO;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    switch (self.flavor) {
      case DBuildFlavorDev:
      case DBuildFlavorAlpha:
      case DBuildFlavorBeta:
      case DBuildFlavorExternalBeta:
        isBetaOrNewer = YES;
        break;

      case DBuildFlavorUnknown:
      case DBuildFlavorRelease:
      case DBuildFlavorExternalRelease:
        isBetaOrNewer = NO;
        break;
      default:
        DE_SWITCH_UNEXPECTED_VALUE_REPORT(DBuildFlavor, self.flavor);
        break;
    }
  });
  return isBetaOrNewer;
}

+ (NSString *)appVersionString
{
  static NSString *appVersionString;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    // Major build version
    NSString *result = DBuildInfoPlistString(@"CFBundleShortVersionString") ?: @"";

    // Internal marker

    // Flavor
    NSString *flavorString = nil;
    switch (DBuildInfo.flavor) {
      case DBuildFlavorAlpha:
        flavorString = @"\u237A"; // greek alpha
        break;

      case DBuildFlavorBeta:
      case DBuildFlavorExternalBeta:
        flavorString = @"\u03B2"; // greek beta
        break;

      case DBuildFlavorDev:
      case DBuildFlavorUnknown:
      case DBuildFlavorRelease:
      case DBuildFlavorExternalRelease:
        // Nothing
        break;
      default:
        DE_SWITCH_UNEXPECTED_VALUE_REPORT(DBuildFlavor, DBuildInfo.flavor);
        break;
    }
    if (flavorString.length) {
      result = [result stringByAppendingFormat:@" %@", flavorString];
    }

    // Build number
    NSString *buildNumber = DBuildInfoPlistString(@"FBBuildNumber");
    if (buildNumber.length) {
      result = [result stringByAppendingFormat:@" (%@)", buildNumber];
    } else {
      result = [result stringByAppendingString:@" (dev)"];
    }

    appVersionString = result;
  });
  return appVersionString;
}

+ (NSString *)buildInfoString
{
  // Text
  NSMutableArray<NSString *> *parts = [NSMutableArray new];

  // Version information
  [parts addObject:DBuildInfo.appVersionString];

  // Add the age of the build in days, if desired
  NSInteger showBuildAgeIfMoreThanDaysOld = NSNotFound; // After how long to show the age of the build
  switch ([DBuildInfo flavor]) {
    case DBuildFlavorDev:
    case DBuildFlavorRelease:
    case DBuildFlavorExternalRelease:
      // Do not show build age ever
      break;
    case DBuildFlavorBeta:
    case DBuildFlavorExternalBeta:
      showBuildAgeIfMoreThanDaysOld = 7; // Show after a week
      break;
    case DBuildFlavorAlpha:
      showBuildAgeIfMoreThanDaysOld = 3; // Show after a few days
      break;
    case DBuildFlavorUnknown:
      showBuildAgeIfMoreThanDaysOld = 3; // Show after a few days
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DBuildFlavor, [DBuildInfo flavor]);
      break;
  }
  if (showBuildAgeIfMoreThanDaysOld != NSNotFound) {
    NSDate *then = DBuildInfoPlistDate(@"FBBuildTime");
    if (then) {
      NSDate *now = [NSDate date];
      NSCalendar *calendar = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
      NSDateComponents *components = [calendar components:NSCalendarUnitDay fromDate:then toDate:now options:0];
      const NSInteger buildAgeInDays = components.day;
      if (buildAgeInDays >= showBuildAgeIfMoreThanDaysOld) {
        NSString *buildAgeFormat = NSLocalizedString(@"%1$ld days old", @"Build info build age in days.");
        [parts addObject:[NSString stringWithFormat:buildAgeFormat, buildAgeInDays]];
      }
    }
  }
  // separator should be dot in new toolbar
  NSString *versionSeparator = NSLocalizedString(@" \u00B7 ", @"Separator for components in build info string.");
  NSString *versionString = [parts componentsJoinedByString:versionSeparator];
  return versionString;
}

+ (NSString *)buildInfoTooltipStringWithSandbox:(BOOL)hasSandbox
{
  switch (DBuildInfo.flavor) {
    case DBuildFlavorUnknown:
      return nil; // Unclear what build this is, so just skip.
    case DBuildFlavorDev:
      return nil; // We wont have any information in dev builds.
    case DBuildFlavorExternalBeta:
    case DBuildFlavorExternalRelease:
      return nil; // Never show this information in external builds.
    case DBuildFlavorAlpha:
    case DBuildFlavorBeta:
    case DBuildFlavorRelease:
      break; // Keep going in any internal build
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DBuildFlavor, DBuildInfo.flavor);
  }

  NSMutableString *tooltip = [NSMutableString new];
  [tooltip appendFormat:@"Branch:\n  %@\n", DBuildInfoPlistString(@"FBBuildBranchName") ?: @"dev"];
  NSString *const buildNumber = DBuildInfoPlistString(@"FBBuildNumber");
  if (buildNumber) {
    [tooltip appendFormat:@"Build:\n  %@\n", buildNumber];
  }
  [tooltip appendFormat:@"Build Time:\n  %@\n", DBuildInfoPlistDate(@"FBBuildTime")];
  if (NSString *revision = DBuildInfoPlistString(@"FBBuildRevision")) {
    // Shorten revision for readability
    if (revision.length > 8) {
      revision = [revision substringToIndex:8];
    }
    [tooltip appendFormat:@"Revision:\n  %@\n", revision];
  }
  [tooltip appendFormat:@"Revision Time:\n  %@\n", DBuildInfoPlistDate(@"FBBuildRevisionTime")];
  return [tooltip stringByTrimmingCharactersInSet:[NSCharacterSet newlineCharacterSet]];
}

+ (NSAttributedString *)buildInfoWithSandboxModeAttributedString
{
  return [[NSAttributedString alloc] initWithString:DBuildInfo.buildInfoString];
}

@end

NS_ASSUME_NONNULL_END
