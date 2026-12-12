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

#import <XCTest/XCTest.h>

#import <ModelSupportTestSupport/DEModelContractTestSupport.h>
#import <PreferencesCore/DEPreference.h>
#import <PreferencesCore/DEPreferenceOption.h>

@interface DEPreferenceModelTests : XCTestCase
@end

@implementation DEPreferenceModelTests

- (DEPreference *)preference
{
  DEPreferenceOption *option = [[DEPreferenceOption alloc] initWithName:@"Enabled" value:@YES];
  return [[DEPreference alloc] initWithName:@"Preference"
                                       desc:@"Description"
                                        key:@"key"
                                       kind:DEPreferenceKindSetting
                                     getter:@selector(description)
                                     setter:@selector(setValue:forKey:)
                                   resetter:@selector(setNilValueForKey:)
                                       type:DEPreferenceTypeBool
                            restartRequired:NO
                                     engine:YES
                                    options:@[ option ]
                             windowCategory:@"General"
                              windowSection:nil
                            windowDebugOnly:NO
                         windowInternalOnly:NO
                                snapshotKey:@"snapshot"
                               defaultValue:@YES];
}

- (void)testPreferenceContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [self preference];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"name" : @"Other Preference",
    @"desc" : @"Other Description",
    @"key" : @"other-key",
    @"kind" : @(DEPreferenceKindExperiment),
    @"getter" : [NSValue valueWithPointer:@selector(debugDescription)],
    @"setter" : [NSValue valueWithPointer:@selector(setValue:forKeyPath:)],
    @"resetter" : [NSValue valueWithPointer:@selector(setValue:forKey:)],
    @"type" : @(DEPreferenceTypeString),
    @"restartRequired" : @YES,
    @"engine" : @NO,
    @"options" : @[],
    @"windowCategory" : @"Advanced",
    @"windowSection" : @"Section",
    @"windowDebugOnly" : @YES,
    @"windowInternalOnly" : @YES,
    @"snapshotKey" : @"other-snapshot",
    @"defaultValue" : @NO,
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEPreference.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testPreferenceOptionContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEPreferenceOption alloc] initWithName:@"Option" value:@"Value"];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"name" : @"Other Option",
    @"value" : @"Other Value",
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEPreferenceOption.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testPreferenceOptionCopiesMutableInputs
{
  NSMutableString *name = [@"Option" mutableCopy];
  NSMutableString *value = [@"Value" mutableCopy];
  DEPreferenceOption *option = [[DEPreferenceOption alloc] initWithName:name value:value];
  [name appendString:@" changed"];
  [value appendString:@" changed"];

  XCTAssertEqualObjects(option.name, @"Option");
  XCTAssertEqualObjects(option.value, @"Value");
}

@end
