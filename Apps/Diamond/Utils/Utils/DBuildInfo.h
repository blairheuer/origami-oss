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

typedef NS_ENUM(NSUInteger, DBuildFlavor) {
  DBuildFlavorUnknown = 0,
  DBuildFlavorDev,
  DBuildFlavorAlpha,
  DBuildFlavorBeta,
  DBuildFlavorRelease,
  DBuildFlavorExternalRelease,
  DBuildFlavorExternalBeta,
};

NS_ASSUME_NONNULL_BEGIN

@interface DBuildInfo : NSObject

/// Returns the flavor of the current build based on info in the build.
@property (class, nonatomic, readonly, assign) DBuildFlavor flavor;

/// Returns whether the flavor is beta or newer, such as alpha or dev.
@property (class, nonatomic, readonly, assign) BOOL flavorIsBetaOrNewer;

/// Returns a version string to use to show what this build is.
@property (class, nonatomic, readonly, copy) NSString *appVersionString;

/// Returns a more verbose version of the appVersionString for showing info about the build.
@property (class, nonatomic, readonly, copy) NSString *buildInfoString;

/// Returns the attribute string for build info with sandbox information if sandbox is enabled
@property (class, nonatomic, readonly, copy) NSAttributedString *buildInfoWithSandboxModeAttributedString;

/// Returns more information to show in a tooltip about the build info sandbox information if enabled. Use with buildInfoString or buildInfoWithSandboxModeAttributedString.
+ (NSString *)buildInfoTooltipStringWithSandbox:(BOOL)hasSandbox;

@end

NS_ASSUME_NONNULL_END
