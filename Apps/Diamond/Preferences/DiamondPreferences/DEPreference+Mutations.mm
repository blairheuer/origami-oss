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

#import "DEPreference+Mutations.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Log/DLog.h>
#import <DiamondPreferences/DEPreferences.h>

NS_INLINE NSInvocation *preferenceInvocation(SEL selector)
{
  NSObject *target = (id)[DEPreferences class];
  NSMethodSignature *signature = [target methodSignatureForSelector:selector];
  NSInvocation *inv = [NSInvocation invocationWithMethodSignature:signature];
  inv.target = target;
  inv.selector = selector;
  return inv;
}

@implementation DEPreference (Mutations)

- (void)resetToDefault
{
  if (self.resetter) {
    NSInvocation *inv = preferenceInvocation(self.resetter);
    [inv invoke];
  }
}

- (BOOL)boolValue
{
  // Invoke the getter
  NSInvocation *inv = preferenceInvocation(self.getter);
  [inv invoke];

  // Get the result
  BOOL retVal;
  [inv getReturnValue:&retVal];
  return retVal;
}

- (void)setBoolValue:(BOOL)boolValue
{
  if (self.setter) {
    // Invoke the setter with BOOL as argument
    NSInvocation *inv = preferenceInvocation(self.setter);
    [inv setArgument:&boolValue atIndex:2];
    [inv invoke];
  }
}

#if TARGET_OS_OSX
- (NSColor *)colorValue
{
  // Invoke the getter
  NSInvocation *inv = preferenceInvocation(self.getter);
  [inv invoke];

  // Get the result
  void *retVal;
  [inv getReturnValue:&retVal];
  return (__bridge NSColor *)retVal;
}

- (void)setColorValue:(NSColor *)colorValue
{
  if (self.setter) {
    // Invoke the setter with NSColor * as argument
    NSInvocation *inv = preferenceInvocation(self.setter);
    [inv setArgument:&colorValue atIndex:2];
    [inv invoke];
  }
}

#endif

- (NSUInteger)unsignedIntegerValue
{
  // Invoke the getter
  NSInvocation *inv = preferenceInvocation(self.getter);
  [inv invoke];

  // Get the result
  NSUInteger retVal;
  [inv getReturnValue:&retVal];
  return retVal;
}

- (void)setUnsignedIntegerValue:(NSUInteger)unsignedIntegerValue
{
  if (self.setter) {
    // Invoke the setter with NSUInteger as argument
    NSInvocation *inv = preferenceInvocation(self.setter);
    [inv setArgument:&unsignedIntegerValue atIndex:2];
    [inv invoke];
  }
}

- (NSString *)stringValue
{
  // Invoke the getter
  NSInvocation *inv = preferenceInvocation(self.getter);
  [inv invoke];

  // Get the result
  NSString *retVal = nil;
  [inv getReturnValue:&retVal];
  return retVal;
}

- (void)setStringValue:(NSString *)stringValue
{
  if (self.setter) {
    // Invoke the setter with NSString as argument
    NSInvocation *inv = preferenceInvocation(self.setter);
    [inv setArgument:&stringValue atIndex:2];
    [inv invoke];
  }
}

#pragma mark - Helper

- (id)currentValue
{
  switch (self.type) {
    case DEPreferenceTypeBool:
      return @(self.boolValue);

#if TARGET_OS_OSX
    case DEPreferenceTypeColor:
      return self.colorValue;
#endif

    case DEPreferenceTypeUnsignedInteger:
      return @(self.unsignedIntegerValue);

    case DEPreferenceTypeString:
      return self.stringValue;

    case DEPreferenceTypeInteger:
    case DEPreferenceTypeFloat:
    case DEPreferenceTypeNumber:
    case DEPreferenceTypeOther:
      DEReportMustFix(@"Unable to get currentValue for preference of type: %lu.", (unsigned long)self.type);
      return nil;

    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEPreferenceType, self.type);
  }
}

- (NSString *)printableValue
{
  switch (self.type) {
    case DEPreferenceTypeBool:
      return self.boolValue ? @"true" : @"false";

#if TARGET_OS_OSX
    case DEPreferenceTypeColor: {
      auto color = self.colorValue;
      return [NSString stringWithFormat:@"%#02X%02X%02X",
                                        (int)(color.redComponent * 0xFF),
                                        (int)(color.greenComponent * 0xFF),
                                        (int)(color.blueComponent * 0xFF)];
    }
#endif

    case DEPreferenceTypeUnsignedInteger:
      return [NSString stringWithFormat:@"%@", @(self.unsignedIntegerValue)];

    case DEPreferenceTypeString:
      return self.stringValue;

    case DEPreferenceTypeInteger: {
      NSInvocation *inv = preferenceInvocation(self.getter);
      [inv invoke];

      // Get the result
      NSInteger retVal;
      [inv getReturnValue:&retVal];
      return [NSString stringWithFormat:@"%@", @(retVal)];
    }
    case DEPreferenceTypeFloat: {
      NSInvocation *inv = preferenceInvocation(self.getter);
      [inv invoke];

      // Get the result
      CGFloat retVal;
      [inv getReturnValue:&retVal];
      return [NSString stringWithFormat:@"%@", @(retVal)];
    }
    case DEPreferenceTypeNumber: {
      NSInvocation *inv = preferenceInvocation(self.getter);
      [inv invoke];

      // Get the result
      NSNumber *retVal = nil;
      [inv getReturnValue:&retVal];
      return [NSString stringWithFormat:@"%@", retVal];
    }
    case DEPreferenceTypeOther:
      return @"unknown";

    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEPreferenceType, self.type);
  }
}

- (void (^)(id _Nullable))valueSetterBlock
{
  switch (self.type) {
    case DEPreferenceTypeBool:
      return ^(NSNumber *number) {
        self.boolValue = number.boolValue;
      };

#if TARGET_OS_OSX
    case DEPreferenceTypeColor:
      return ^(NSColor *color) {
        self.colorValue = color;
      };
#endif

    case DEPreferenceTypeUnsignedInteger:
      return ^(NSNumber *number) {
        self.unsignedIntegerValue = number.unsignedIntegerValue;
      };

    case DEPreferenceTypeString:
      return ^(NSString *string) {
        self.stringValue = string;
      };

    case DEPreferenceTypeFloat:
    case DEPreferenceTypeInteger:
    case DEPreferenceTypeNumber:
    case DEPreferenceTypeOther:
      DEReportMustFix(@"Unable to get valueSetterBlock for preference of type: %lu.", (unsigned long)self.type);
      return ^(id value) {
        // No-op
      };

    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEPreferenceType, self.type);
  }
}

@end
