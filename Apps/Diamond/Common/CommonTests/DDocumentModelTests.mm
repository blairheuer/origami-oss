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

#import <Common/DDocumentColors.h>
#import <Common/DDocumentSystemInfoModel.h>
#import <Common/DEGradientColor.h>
#import <Common/DEGradientStop.h>
#import <ModelSupportTestSupport/DEModelContractTestSupport.h>

@interface DDocumentModelTests : XCTestCase
@end

@implementation DDocumentModelTests

- (void)testGradientStopContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEGradientStop alloc] initWithPosition:0.1 red:0.2 green:0.3 blue:0.4 alpha:0.5];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"position" : @1.1,
    @"red" : @1.2,
    @"green" : @1.3,
    @"blue" : @1.4,
    @"alpha" : @1.5,
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEGradientStop.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testGradientColorContractCoversEveryProperty
{
  DEGradientStop *stop = [[DEGradientStop alloc] initWithPosition:0.1 red:0.2 green:0.3 blue:0.4 alpha:0.5];
  DEModelFactory factory = ^{
    return [[DEGradientColor alloc] initWithType:@"linear"
                                           stops:@[ stop ]
                                  startPositionX:0.1
                                  startPositionY:0.2
                                    endPositionX:0.3
                                    endPositionY:0.4
                                           ratio:0.5];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"type" : @"radial",
    @"stops" : @[],
    @"startPositionX" : @1.1,
    @"startPositionY" : @1.2,
    @"endPositionX" : @1.3,
    @"endPositionY" : @1.4,
    @"ratio" : @1.5,
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEGradientColor.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testDocumentColorsContractCoversEveryProperty
{
  DEGradientColor *color = [[DEGradientColor alloc] initWithType:@"linear"
                                                           stops:@[]
                                                  startPositionX:0
                                                  startPositionY:0
                                                    endPositionX:1
                                                    endPositionY:1
                                                           ratio:1];
  DEModelFactory factory = ^{
    return [[DDocumentColors alloc] initWithSolidColors:@[ color ] gradientColors:@[] fileVersion:1];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"solidColors" : @[],
    @"gradientColors" : @[ color ],
    @"fileVersion" : @2,
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DDocumentColors.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testDocumentSystemInfoContractCoversEveryProperty
{
  NSData *const componentsData = [@"components" dataUsingEncoding:NSUTF8StringEncoding];
  NSData *const otherComponentsData = [@"other-components" dataUsingEncoding:NSUTF8StringEncoding];
  NSURL *const iconURL = [NSURL URLWithString:@"https://example.com/icon"];
  NSURL *const thumbnailURL = [NSURL URLWithString:@"https://example.com/thumbnail"];
  NSURL *const textStylesURL = [NSURL URLWithString:@"https://example.com/text-styles"];
  NSURL *const colorsURL = [NSURL URLWithString:@"https://example.com/colors"];
  NSURL *const bannerImageURL = [NSURL URLWithString:@"https://example.com/banner"];
  if (componentsData == nil || otherComponentsData == nil || iconURL == nil || thumbnailURL == nil ||
      textStylesURL == nil || colorsURL == nil || bannerImageURL == nil) {
    XCTFail(@"Could not build the test data and URLs");
    return;
  }

  DEModelFactory factory = ^{
    return [[DDocumentSystemInfoModel alloc] initWithName:@"System"
                                                 systemID:@"system-id"
                                           legacySystemID:nil
                                        systemDescription:@"description"
                                                   author:@"author"
                                                  version:@"1.0"
                                             releaseNotes:nil
                                                 keywords:nil
                                                  iconURL:nil
                                             thumbnailURL:nil
                                            textStylesURL:nil
                                                colorsURL:nil
                                           componentsData:componentsData
                                  localExportDirectoryURL:nil
                                                  tagline:nil
                                       categoryIdentifier:nil
                                            categoryTitle:nil
                                           bannerImageURL:nil
                                           publishToStore:YES];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"name" : @"Other System",
    @"systemID" : @"other-system-id",
    @"legacySystemID" : @"legacy-id",
    @"systemDescription" : @"other description",
    @"author" : @"other author",
    @"version" : @"2.0",
    @"releaseNotes" : @"notes",
    @"keywords" : @[ @"keyword" ],
    @"iconURL" : iconURL,
    @"thumbnailURL" : thumbnailURL,
    @"textStylesURL" : textStylesURL,
    @"colorsURL" : colorsURL,
    @"componentsData" : otherComponentsData,
    @"localExportDirectoryURL" : [NSURL fileURLWithPath:@"/tmp/export"],
    @"tagline" : @"tagline",
    @"categoryIdentifier" : @"category-id",
    @"categoryTitle" : @"Category",
    @"bannerImageURL" : bannerImageURL,
    @"publishToStore" : @NO,
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DDocumentSystemInfoModel.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testCollectionInputsAreCopied
{
  DEGradientStop *stop = [[DEGradientStop alloc] initWithPosition:0 red:1 green:0 blue:0 alpha:1];
  NSMutableArray<DEGradientStop *> *mutableStops = [NSMutableArray arrayWithObject:stop];
  DEGradientColor *color = [[DEGradientColor alloc] initWithType:@"linear"
                                                           stops:mutableStops
                                                  startPositionX:0
                                                  startPositionY:0
                                                    endPositionX:1
                                                    endPositionY:1
                                                           ratio:1];
  [mutableStops removeAllObjects];
  XCTAssertEqual(color.stops.count, 1u);

  NSMutableArray<DEGradientColor *> *mutableColors = [NSMutableArray arrayWithObject:color];
  DDocumentColors *colors = [[DDocumentColors alloc] initWithSolidColors:mutableColors
                                                          gradientColors:@[]
                                                             fileVersion:1];
  [mutableColors removeAllObjects];
  XCTAssertEqual(colors.solidColors.count, 1u);
}

@end
