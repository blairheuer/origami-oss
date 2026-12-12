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

#import "DETypeKitAnalyticsUserInfoBuilder.h"

@interface DETypeKitAnalyticsUserInfoBuilder ()

@property (nonatomic, assign) DETypeKitEventTriggerType triggerType;

@end

@implementation DETypeKitAnalyticsUserInfoBuilder
- (instancetype)initWithEventTriggerType:(DETypeKitEventTriggerType)eventTriggerType
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _triggerType = eventTriggerType;
  _designSystem = @"";
  _textStyle = @"(default)";
  _colorStyle = @"(default)";
  return self;
}

- (NSString *)triggerName
{
  switch (_triggerType) {
    case DETypeKitEventTriggerByDesignSystemChange:
      return @"onDesignSystemChange";
    case DETypeKitEventTriggerByTextStyleChange:
      return @"onTextStyleChange";
    case DETypeKitEventTriggerByColorStyleChange:
      return @"onColorStyleChange";
    default:
      return @"unknown";
  }
}

- (NSString *)designSystem
{
  return _designSystem.length == 0 ? @"(custom)" : _designSystem;
}

- (NSDictionary<NSString *, NSString *> *)build
{
  NSMutableDictionary<NSString *, NSString *> *result = [NSMutableDictionary new];
  result[@"text_style"] = self.textStyle;
  result[@"color_style"] = self.colorStyle;
  result[@"design_system"] = [self designSystem];
  result[@"typekit_trigger"] = [self triggerName];
  return result;
}

@end
