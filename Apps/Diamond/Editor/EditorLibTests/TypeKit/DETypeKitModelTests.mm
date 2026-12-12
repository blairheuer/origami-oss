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

#import <Model/DEColorUsageStyle.h>
#import <Model/DETextStyleCategory.h>
#import <Model/DETextStyleConfigModel+JSON.h>
#import <Model/DETextStyleModel+JSON.h>
#import <Model/DETypeKitModel+JSON.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>

#import "DETypeKitTestUtils.h"

@interface DETypeKitModelTests : XCTestCase

@end

@implementation DETypeKitModelTests

- (void)testEmptyFile
{
  NSDictionary<NSString *, id> *dict = [DETypeKitTestUtils typeKitTestFileToDictionary:DETypeKitTestEmptyFile];
  DETypeKitModel *result = [DETypeKitModel fromDictionaryRepresentation:dict];
  DETypeKitModel *expected = [[DETypeKitModel alloc] initWithVersion:1
                                                 textStyleCategories:@[]
                                                          textStyles:@{}
                                                  supportedPlatforms:[NSSet set]];
  XCTAssertEqualObjects(result, expected);
}

- (void)testAlphaFile
{
  NSDictionary<NSString *, id> *dict = [DETypeKitTestUtils typeKitTestFileToDictionary:DETypeKitTestAlphaFile];
  DETypeKitModel *result = [DETypeKitModel fromDictionaryRepresentation:dict];
  XCTAssertEqualObjects(result.dictionaryRepresentation, dict);
  XCTAssertEqual(result.textStyleCategories.count, 1);
  XCTAssertEqualObjects(result.textStyleCategories.firstObject.name, @"Heading");
  XCTAssertEqual(result.textStyles.count, 3);
}

- (void)testBetaFile
{
  NSDictionary<NSString *, id> *dict = [DETypeKitTestUtils typeKitTestFileToDictionary:DETypeKitTestBetaFile];
  DETypeKitModel *result = [DETypeKitModel fromDictionaryRepresentation:dict];
  XCTAssertEqualObjects(result.dictionaryRepresentation, dict);
  XCTAssertEqual(result.textStyleCategories.count, 1);
  XCTAssertEqualObjects(result.textStyleCategories.firstObject.name, @"Heading");
  XCTAssertEqual(result.textStyles.count, 3);
}

- (void)testWhatappsFile
{
  NSDictionary<NSString *, id> *dict = [DETypeKitTestUtils typeKitTestFileToDictionary:DETypeKitTestGammaFile];
  DETypeKitModel *result = [DETypeKitModel fromDictionaryRepresentation:dict];
  XCTAssertEqualObjects(result.dictionaryRepresentation, dict);
  XCTAssertEqual(result.textStyleCategories.count, 2);
  XCTAssertEqualObjects(result.textStyleCategories.firstObject.name, @"Heading Large");
  XCTAssertEqualObjects(result.textStyleCategories[1].name, @"Heading Other");
  XCTAssertEqual(result.textStyles.count, 3);
}

- (void)testSupportedPlatforms
{
  DETypeKitModel *whatspp = [DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestGammaFile];
  XCTAssertEqualObjects(whatspp.supportedPlatforms, [NSSet setWithArray:@[ @"Android" ]]);

  DETypeKitModel *alpha = [DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestAlphaFile];

  NSSet<NSString *> *mobilePlatforms = [NSSet setWithArray:@[ @"Android", @"iOS" ]];
  XCTAssertEqualObjects(alpha.supportedPlatforms, mobilePlatforms);

  DETypeKitModel *empty = [DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestEmptyFile];
  XCTAssertEqualObjects(empty.supportedPlatforms, [NSSet setWithArray:@[]]);
}

- (void)testTextStyleConfigDictionaryRepresentation
{
  NSDictionary<NSString *, id> *dict = @{
    @"font" : @"Arial",
    @"size" : @26.0f,
    @"lineSpacing" : @28.0f,
    @"weight" : @"Bold",
    @"characterSpacing" : @0.364f,
  };

  DETextStyleConfigModel *result = [DETextStyleConfigModel fromDictionaryRepresentation:dict
                                                                         withIdentifier:@"com.alpha.headline.xxlarge"
                                                                              withTitle:@"Headline"
                                                                           withPlatform:@"ios"];

  DETextStyleConfigModel *expected = [[DETextStyleConfigModel alloc] initWithIdentifier:@"com.alpha.headline.xxlarge"
                                                                               platform:@"ios"
                                                                                  title:@"Headline"
                                                                               fontName:@"Arial"
                                                                                 weight:@"Bold"
                                                                               fontSize:26.0f
                                                                            lineSpacing:28.0f
                                                                       characterSpacing:0.364f
                                                                overrideSupportedColors:@[]];

  XCTAssertEqualObjects(result, expected);
  XCTAssertEqualObjects(result.dictionaryRepresentation, dict);
}

@end
