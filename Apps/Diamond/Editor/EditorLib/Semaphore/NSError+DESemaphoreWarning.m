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

#import "NSError+DESemaphoreWarning.h"

#import <Utils/NSArray+DAdditions.h>

NSString *const kDESemaphoreWarningDomain = @"com.facebook.origami.semaphore.warnings";

@implementation NSError (DESemaphoreWarning)

#pragma mark - Warnings

+ (instancetype)semaphoreWarningForUnsupportedLayerType:(NSString *)layerType
{
  NSString *format = NSLocalizedString(@"Unknown layer type: %1$@.", @"");
  return [self _semaphoreWarningWithCode:DESemaphoreWarningCodeUnsupportedLayerType
                                 failure:[NSString stringWithFormat:format, layerType]];
}

+ (instancetype)semaphoreWarningForUnsupportedTextAlignment:(NSString *)textAlignment
{
  NSString *format = NSLocalizedString(@"Text alignment does not support \"%1$@\"; using \"left\" instead.", @"");
  return [self _semaphoreWarningWithCode:DESemaphoreWarningCodeUnsupportedTextAlignment
                                 failure:[NSString stringWithFormat:format, textAlignment]];
}

+ (instancetype)semaphoreWarningForUnsupportedValue:(NSString *)value forKeyPath:(NSString *)keyPath
{
  NSString *format = NSLocalizedString(@"Property \"%1$@\" does not support \"%2$@\" value.", @"");
  return [self _semaphoreWarningWithCode:DESemaphoreWarningCodeUnsupportedValueForKeyPath
                                 failure:[NSString stringWithFormat:format, keyPath, value]];
}

+ (instancetype)semaphoreWarningForUnsupportedBorderForLayerType:(NSString *)layerType
{
  NSString *format = NSLocalizedString(@"Borders are not supported on layer type \"%1$@\"; ignored.", @"");
  return [self _semaphoreWarningWithCode:DESemaphoreWarningCodeUnsupportedBorderForLayerType
                                 failure:[NSString stringWithFormat:format, layerType]];
}

+ (instancetype)semaphoreWarningForUnsupportedBorderGradient
{
  NSString *failure =
    NSLocalizedString(@"Borders with gradients are not supported; using gradient start color as fill instead.", @"");
  return [self _semaphoreWarningWithCode:DESemaphoreWarningCodeUnsupportedBorderGradient failure:failure];
}

+ (instancetype)semaphoreWarningForUnsupportedBorderType:(NSString *)type
{
  NSString *format = NSLocalizedString(@"Border does not support type \"%1$@\"; border ignored.", @"");
  return [self _semaphoreWarningWithCode:DESemaphoreWarningCodeUnsupportedBorderType
                                 failure:[NSString stringWithFormat:format, type]];
}

+ (instancetype)semaphoreWarningForUnspecifiedBorderType
{
  NSString *failure = NSLocalizedString(@"Border does not specify type; border ignored.", @"");
  return [self _semaphoreWarningWithCode:DESemaphoreWarningCodeUnspecifiedBorderType failure:failure];
}

+ (instancetype)semaphoreWarningForInnerShadowsOnLayerType:(NSString *)layerType
{
  NSString *format = NSLocalizedString(@"Inner shadows on layer of type \"%1$@\" not supported; ignored.", @"");
  return [self _semaphoreWarningWithCode:DESemaphoreWarningCodeInnerShadows
                                 failure:[NSString stringWithFormat:format, layerType]];
}

+ (instancetype)semaphoreWarningForMultipleShadowsOnLayerType:(NSString *)layerType
{
  NSString *format =
    NSLocalizedString(@"Multiple shadows on layer of type \"%1$@\" not supported; using first only.", @"");
  return [self _semaphoreWarningWithCode:DESemaphoreWarningCodeMultipleShadows
                                 failure:[NSString stringWithFormat:format, layerType]];
}

+ (instancetype)semaphoreWarningForInvalidMask
{
  NSString *failure = NSLocalizedString(@"Invalid or incomplete masking information was encountered and ignored.", @"");
  return [self _semaphoreWarningWithCode:DESemaphoreWarningCodeInvalidMask failure:failure];
}

+ (instancetype)semaphoreWarningForUnusedProperties:(NSArray *)properties
                                        onLayerName:(NSString *)layerName
                                          layerType:(NSString *)layerType
{
  NSString *format = NSLocalizedString(@"Layer \"%1$@\" of type \"%2$@\" had ignored properties: %3$@.", @"");
  return [self _semaphoreWarningWithCode:DESemaphoreWarningCodeUnusedProperties
                                 failure:[NSString stringWithFormat:format,
                                                                    layerName,
                                                                    layerType,
                                                                    [properties componentsJoinedByString:@", "]]];
}

+ (instancetype)semaphoreWarningForExcessiveLayerCount:(NSUInteger)layerCount
{
  NSString *format = NSLocalizedString(
    @"Inserting an excessive number of layers (%1$lu) which could lead to degraded performance.", @"");
  return [self _semaphoreWarningWithCode:DESemaphoreWarningCodeExcessiveLayerCount
                                 failure:[NSString stringWithFormat:format, layerCount]];
}

+ (instancetype)semaphoreWarningForLineHeightWithoutOtherFontInfo
{
  NSString *failure = NSLocalizedString(
    @"Text may be incorrectly positioned due to specifying line height without other necessary information for properly positioning, such as font size and baseline.",
    @"");
  return [self _semaphoreWarningWithCode:DESemaphoreWarningCodeLineHeightWithoutOtherFontInfo failure:failure];
}

+ (instancetype)semaphoreWarningForTextHasMultipleAttributeRuns
{
  NSString *failure = NSLocalizedString(
    @"Text may be styled incorrectly because it contains multiple attribute runs, but we can only apply one for the entire run.",
    @"");
  return [self _semaphoreWarningWithCode:DESemaphoreWarningCodeTextHasMultipleAttributeRuns failure:failure];
}

+ (instancetype)semaphoreWarningForShapeHasNoPath
{
  NSString *failure = NSLocalizedString(@"Shape layer may not render properly because it had no specified path.", nil);
  return [self _semaphoreWarningWithCode:DESemaphoreWarningCodeShapeHasNoPath failure:failure];
}

+ (instancetype)semaphoreWarningForGroupHasTextWithDifferentVerticalTrim
{
  NSString *failure = NSLocalizedString(
    @"Group layer has multiple text layers with different vertical trim values, but we can only support the same for the whole group.",
    nil);
  return [self _semaphoreWarningWithCode:DESemaphoreWarningCodeGroupHasTextWithDifferentVerticalTrim failure:failure];
}

+ (instancetype)semaphoreWarningForMissingFont:(NSString *)fontName
{
  NSString *format =
    NSLocalizedString(@"Text layer referenced font that may not be installed on your computer: %1$@", nil);
  return [self _semaphoreWarningWithCode:DESemaphoreWarningCodeMissingFont
                                 failure:[NSString stringWithFormat:format, fontName]
                                userInfo:@{
                                  kDESemaphoreWarningUserInfoFontName : fontName,
                                }];
}

#pragma mark - Helpers

+ (NSString *)_semaphoreWarningLocalizedDescription
{
  return NSLocalizedString(@"Semaphore Correctness Warning", @"");
}

+ (instancetype)_semaphoreWarningWithCode:(DESemaphoreWarningCode)warningCode failure:(NSString *)failure
{
  return [self _semaphoreWarningWithCode:warningCode failure:failure userInfo:nil];
}

+ (instancetype)_semaphoreWarningWithCode:(DESemaphoreWarningCode)warningCode
                                  failure:(NSString *)failure
                                 userInfo:(nullable NSDictionary<NSErrorUserInfoKey, id> *)userInfo
{
  NSMutableDictionary<NSErrorUserInfoKey, id> *mutableUserInfo = [(userInfo ?: @{}) mutableCopy];
  [mutableUserInfo addEntriesFromDictionary:@{
    NSLocalizedDescriptionKey : [self _semaphoreWarningLocalizedDescription] ?: @"",
    NSLocalizedFailureReasonErrorKey : failure,
  }];

  return [NSError errorWithDomain:kDESemaphoreWarningDomain code:warningCode userInfo:[mutableUserInfo copy]];
}

+ (NSAlert *)alertWithSemaphoreWarnings:(NSArray<NSError *> *)warnings
{
  NSString *informativeText =
    [NSString stringWithFormat:@"The following issues may affect the accuracy of layers imported via semaphore:\n\n%@",
                               [self _semaphoreWarningsToListString:warnings]];

  NSAlert *warning = [NSAlert new];
  warning.messageText = [self _semaphoreWarningLocalizedDescription];
  warning.informativeText = informativeText;
  [warning addButtonWithTitle:NSLocalizedString(@"OK", @"")];
  [warning addButtonWithTitle:NSLocalizedString(@"Paste as Image Instead", @"")];
  return warning;
}

+ (NSString *)_semaphoreWarningsToListString:(NSArray<NSError *> *)warnings
{
  // Group by the string so we can show only unique ones with counts.
  NSDictionary *uniqueWarnings = [warnings groupBy:^id(NSError *warning) {
    return warning.localizedFailureReason;
  }];

  NSMutableString *text = [NSMutableString new];
  [uniqueWarnings enumerateKeysAndObjectsUsingBlock:^(id key, NSArray *group, BOOL *stop) {
    NSString *countString = group.count > 1 ? [NSString stringWithFormat:@" (%lu)", group.count] : @"";
    [text appendFormat:@"\u2022 %@%@\n", key, countString];
  }];

  return [text copy];
}

@end
