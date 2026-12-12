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

#import <Cocoa/Cocoa.h>
#import <DEReportObjC/DEReportObjC.h>

#define DESemaphoreAddWarning(warning)                                                                                 \
  ({                                                                                                                   \
    if (state.warnings) {                                                                                              \
      DECReportWarning(@"DESemaphoreWarning: %@", warning);                                                            \
      [state.warnings addObject:warning];                                                                              \
    }                                                                                                                  \
  })

typedef NS_ENUM(NSInteger, DESemaphoreWarningCode) {
  DESemaphoreWarningCodeUnsupportedLayerType = 1,
  DESemaphoreWarningCodeUnsupportedTextAlignment,
  DESemaphoreWarningCodeUnsupportedValueForKeyPath,
  DESemaphoreWarningCodeUnsupportedBorderForLayerType,
  DESemaphoreWarningCodeUnsupportedBorderGradient,
  DESemaphoreWarningCodeUnsupportedBorderPosition,
  DESemaphoreWarningCodeUnsupportedBorderType,
  DESemaphoreWarningCodeUnspecifiedBorderType,
  DESemaphoreWarningCodeInnerShadows,
  DESemaphoreWarningCodeMultipleShadows,
  DESemaphoreWarningCodeInvalidMask,
  DESemaphoreWarningCodeUnusedProperties,
  DESemaphoreWarningCodeExcessiveLayerCount,
  DESemaphoreWarningCodeLineHeightWithoutOtherFontInfo,
  DESemaphoreWarningCodeTextHasMultipleAttributeRuns,
  DESemaphoreWarningCodeShapeHasNoPath,
  DESemaphoreWarningCodeGroupHasTextWithDifferentVerticalTrim,
  DESemaphoreWarningCodeMissingFont,
};

static NSString *const kDESemaphoreWarningUserInfoFontName = @"semaphoreFontName";

@interface NSError (DESemaphoreWarning)

#pragma mark - Warnings

+ (instancetype)semaphoreWarningForUnsupportedLayerType:(NSString *)layerType;

+ (instancetype)semaphoreWarningForUnsupportedTextAlignment:(NSString *)textAlignment;

+ (instancetype)semaphoreWarningForUnsupportedBorderForLayerType:(NSString *)layerType;
+ (instancetype)semaphoreWarningForUnsupportedBorderGradient;
+ (instancetype)semaphoreWarningForUnsupportedBorderType:(NSString *)type;
+ (instancetype)semaphoreWarningForUnspecifiedBorderType;

+ (instancetype)semaphoreWarningForInnerShadowsOnLayerType:(NSString *)layerType;
+ (instancetype)semaphoreWarningForMultipleShadowsOnLayerType:(NSString *)layerType;

+ (instancetype)semaphoreWarningForInvalidMask;

+ (instancetype)semaphoreWarningForUnusedProperties:(NSArray *)properties
                                        onLayerName:(NSString *)layerName
                                          layerType:(NSString *)layerType;

+ (instancetype)semaphoreWarningForExcessiveLayerCount:(NSUInteger)layerCount;

+ (instancetype)semaphoreWarningForLineHeightWithoutOtherFontInfo;
+ (instancetype)semaphoreWarningForTextHasMultipleAttributeRuns;
+ (instancetype)semaphoreWarningForShapeHasNoPath;
+ (instancetype)semaphoreWarningForGroupHasTextWithDifferentVerticalTrim;

+ (instancetype)semaphoreWarningForMissingFont:(NSString *)fontName;

#pragma mark - Helpers

+ (NSAlert *)alertWithSemaphoreWarnings:(NSArray<NSError *> *)warnings;

@end
