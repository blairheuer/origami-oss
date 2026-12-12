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

#import <Model/DEColorKitModel.h>
#import <Model/DEColorStyleModel.h>
#import <Model/DEColorUsageStyle.h>
#import <Model/DEStyledSystemInfo.h>
#import <Model/DETextStyleCategory.h>
#import <Model/DETextStyleConfigModel.h>
#import <Model/DETextStyleModel.h>
#import <Model/DETypeKitModel.h>
#import <ModelSupportTestSupport/DEModelContractTestSupport.h>

@interface DEStyleModelContractTests : XCTestCase
@end

@implementation DEStyleModelContractTests

- (DEColorStyleModel *)colorStyleWithPrefix:(NSString *)prefix
{
  return [[DEColorStyleModel alloc] initWithIdentifier:[prefix stringByAppendingString:@"-color"]
                                                 title:[prefix stringByAppendingString:@" color"]
                                                   hex:@"#123456"
                                              redColor:0.1
                                            greenColor:0.2
                                             blueColor:0.3
                                                 alpha:0.4];
}

- (DEColorUsageStyle *)colorUsageWithPrefix:(NSString *)prefix
{
  return [[DEColorUsageStyle alloc] initWithIdentifier:[prefix stringByAppendingString:@"-usage"]
                                                  name:[prefix stringByAppendingString:@" usage"]
                                       colorIdentifier:[prefix stringByAppendingString:@"-color"]];
}

- (DEColorKitModel *)colorKitWithPrefix:(NSString *)prefix
{
  DEColorStyleModel *color = [self colorStyleWithPrefix:prefix];
  DEColorUsageStyle *usage = [self colorUsageWithPrefix:prefix];
  return [[DEColorKitModel alloc] initWithVersion:1
                                           colors:@{color.identifier : color}
                                      colorUsages:@{usage.identifier : usage}
                                          palette:nil];
}

- (DETextStyleConfigModel *)textStyleConfigWithPrefix:(NSString *)prefix
{
  return [[DETextStyleConfigModel alloc] initWithIdentifier:[prefix stringByAppendingString:@"-config"]
                                                   platform:@"macOS"
                                                      title:[prefix stringByAppendingString:@" config"]
                                                   fontName:@"Helvetica"
                                                     weight:@"Regular"
                                                   fontSize:12
                                                lineSpacing:1
                                           characterSpacing:2
                                    overrideSupportedColors:@[ @"primary" ]];
}

- (DETextStyleModel *)textStyleWithPrefix:(NSString *)prefix
{
  DETextStyleConfigModel *config = [self textStyleConfigWithPrefix:prefix];
  return [[DETextStyleModel alloc] initWithIdentifier:[prefix stringByAppendingString:@"-style"]
                                                title:[prefix stringByAppendingString:@" style"]
                                      supportedColors:@[ @"primary" ]
                                       platformStyles:@{config.platform : config}];
}

- (DETextStyleCategory *)textStyleCategoryWithPrefix:(NSString *)prefix
{
  return [[DETextStyleCategory alloc] initWithName:[prefix stringByAppendingString:@" category"]
                                        textStyles:@[ [self textStyleWithPrefix:prefix] ]];
}

- (DETypeKitModel *)typeKitWithPrefix:(NSString *)prefix
{
  DETextStyleCategory *category = [self textStyleCategoryWithPrefix:prefix];
  DETextStyleModel *style = category.textStyles.firstObject;
  return [[DETypeKitModel alloc] initWithVersion:1
                             textStyleCategories:@[ category ]
                                      textStyles:@{style.identifier : style}
                              supportedPlatforms:[NSSet setWithObject:@"macOS"]];
}

- (void)testColorKitContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [self colorKitWithPrefix:@"baseline"];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"version" : @2,
    @"colors" : @ {},
    @"colorUsages" : @ {},
    @"palette" : @[ @{@"name" : @"palette"} ],
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEColorKitModel.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testColorStyleContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [self colorStyleWithPrefix:@"baseline"];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"identifier" : @"other-identifier",
    @"title" : @"other-title",
    @"hex" : @"#abcdef",
    @"redColor" : @0.5,
    @"greenColor" : @0.6,
    @"blueColor" : @0.7,
    @"alpha" : @0.8,
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEColorStyleModel.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testColorUsageContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [self colorUsageWithPrefix:@"baseline"];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"identifier" : @"other-identifier",
    @"name" : @"other-name",
    @"colorIdentifier" : @"other-color",
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEColorUsageStyle.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testStyledSystemInfoContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEStyledSystemInfo alloc] initWithIdentifier:@"identifier"
                                                     name:@"name"
                                            colorKitModel:[self colorKitWithPrefix:@"baseline"]
                                             typeKitModel:[self typeKitWithPrefix:@"baseline"]];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"identifier" : @"other-identifier",
    @"name" : @"other-name",
    @"colorKitModel" : [[DEColorKitModel alloc] initWithVersion:2 colors:@ {} colorUsages:@ {} palette:nil],
    @"typeKitModel" : [[DETypeKitModel alloc] initWithVersion:2
                                          textStyleCategories:@[]
                                                   textStyles:@ {}
                                           supportedPlatforms:[NSSet set]],
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEStyledSystemInfo.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testTextStyleCategoryContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [self textStyleCategoryWithPrefix:@"baseline"];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"name" : @"other-name",
    @"textStyles" : @[],
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DETextStyleCategory.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testTextStyleConfigContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [self textStyleConfigWithPrefix:@"baseline"];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"identifier" : @"other-identifier",
    @"platform" : @"iOS",
    @"title" : @"other-title",
    @"fontName" : @"Arial",
    @"weight" : @"Bold",
    @"fontSize" : @13,
    @"lineSpacing" : @3,
    @"characterSpacing" : @4,
    @"overrideSupportedColors" : @[],
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DETextStyleConfigModel.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testTextStyleContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [self textStyleWithPrefix:@"baseline"];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"identifier" : @"other-identifier",
    @"title" : @"other-title",
    @"supportedColors" : @[],
    @"platformStyles" : @ {},
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DETextStyleModel.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testTypeKitContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [self typeKitWithPrefix:@"baseline"];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"version" : @2,
    @"textStyleCategories" : @[],
    @"textStyles" : @ {},
    @"supportedPlatforms" : [NSSet set],
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DETypeKitModel.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

@end
