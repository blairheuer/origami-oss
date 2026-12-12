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

#import <Model/DEValueType.h>

@class DEDeviceInfo;
@class DETypeInfo;
@class DEValue;

FOUNDATION_EXPORT NSString *const DEValueFormatterErrorDomain;

@interface DEValueFormatter : NSObject

+ (NSArray *)labelTextsForTypeInfo:(DETypeInfo *)typeInfo;
+ (NSUInteger)labelLengthForTypeInfo:(DETypeInfo *)typeInfo;

+ (NSString *)stringFromNumber:(DEFloat)number;

+ (NSString *)stringFromNumber:(DEFloat)number typeInfo:(DETypeInfo *)typeInfo;

+ (NSString *)stringFromValue:(DEValue *)value typeInfo:(DETypeInfo *)typeInfo;

+ (NSString *)stringFromValue:(DEValue *)value typeInfo:(DETypeInfo *)typeInfo includeUnits:(BOOL)includeUnits;

- (DEValue *)valueFromString:(NSString *)string typeInfo:(DETypeInfo *)typeInfo;

- (void)updateDeviceConstants:(DEDeviceInfo *)device;

@end
