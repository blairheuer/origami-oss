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

#import <ComponentLibraryModel/DESystemInfoModel.h>
#import <ComponentLibraryModel/DESystemSemanticVersionModel.h>
#import <EditorLib/DEColorKitModel+Mutation.h>
#import <EditorLib/DEColorUsageStyleAndModel.h>
#import <EditorLib/DESharedStyledSystems.h>
#import <EditorLib/DEStyledSystemInfo+Search.h>
#import <EditorLib/DETypeKitModel+Mutation.h>
#import <Model/DEColorStyleModel+JSON.h>
#import <Model/DEColorUsageStyle.h>

#import "DEColorKitTestUtils.h"
#import "DETypeKitTestUtils.h"

static DESystemSemanticVersionModel *semanticVersion(NSUInteger major, NSUInteger minor = 0, NSUInteger revision = 0)
{
  return [[DESystemSemanticVersionModel alloc] initWithMajor:major minor:minor revision:revision];
}

@interface DESharedStyledSystemsTests : XCTestCase

@end

@implementation DESharedStyledSystemsTests

- (void)testColorStyleForUsageStyle
{
  DESharedStyledSystems *styledSystems = [DESharedStyledSystems new];
  DESystemInfoModel *systemModel =
    [DESystemInfoModel newWithName:@"Alpha"
               detailedDescription:@"Alpha"
                            author:@"Alpha"
                   semanticVersion:semanticVersion(1)
                          systemID:@"com.alpha.fds"
                    legacySystemID:nil
                       packageName:@""
                            colors:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestAlphaFile]
                        textStyles:[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestAlphaFile]
                 iconImagesByScale:nil
            thumbnailImagesByScale:nil];
  [styledSystems registerSystem:systemModel];
  DEStyledSystemInfo *system = [styledSystems styledSystemWithIdentifier:@"com.alpha.fds"];

  {
    DEColorUsageStyleAndModel *primaryColor = [DEColorKitTestUtils
      usageModelWithIdentifier:@"com.alpha.color.text.primary"
                          name:@"Primary"
                         color:[DEColorStyleModel colorStyleWithIdentifier:@"fds.color.core.ui.fbBlue.100"
                                                                     title:@"FB Blue 100"
                                                                       hex:@"#4267b2"
                                                                     alpha:1]];
    DEColorUsageStyleAndModel *colorStyle = [system colorFromColorUsageIdentifier:@"com.alpha.color.text.primary"];
    XCTAssertEqualObjects(colorStyle, primaryColor);
  }

  {
    DEColorUsageStyleAndModel *secondaryColor = [DEColorKitTestUtils
      usageModelWithIdentifier:@"com.alpha.color.text.secondary"
                          name:@"Secondary"
                         color:[DEColorStyleModel colorStyleWithIdentifier:@"fds.color.core.ui.fbYellow.100"
                                                                     title:@"FB Yellow 100"
                                                                       hex:@"#ffba00"
                                                                     alpha:1]];
    DEColorUsageStyleAndModel *colorStyle = [system colorFromColorUsageIdentifier:@"com.alpha.color.text.secondary"];

    XCTAssertTrue([colorStyle isEqual:secondaryColor]);
  }
}

- (void)testGetColorStyleForTextStyle
{
  DESharedStyledSystems *styledSystems = [DESharedStyledSystems new];
  DESystemInfoModel *systemModel =
    [DESystemInfoModel newWithName:@"Alpha"
               detailedDescription:@"Alpha"
                            author:@"Alpha"
                   semanticVersion:semanticVersion(1)
                          systemID:@"com.alpha.fds"
                    legacySystemID:nil
                       packageName:@""
                            colors:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestAlphaFile]
                        textStyles:[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestAlphaFile]
                 iconImagesByScale:nil
            thumbnailImagesByScale:nil];
  [styledSystems registerSystem:systemModel];

  DEColorUsageStyleAndModel *primaryColor = [DEColorKitTestUtils
    usageModelWithIdentifier:@"com.alpha.color.text.primary"
                        name:@"Primary"
                       color:[DEColorStyleModel colorStyleWithIdentifier:@"fds.color.core.ui.fbBlue.100"
                                                                   title:@"FB Blue 100"
                                                                     hex:@"#4267b2"
                                                                   alpha:1]];

  DEColorUsageStyleAndModel *secondaryColor = [DEColorKitTestUtils
    usageModelWithIdentifier:@"com.alpha.color.text.secondary"
                        name:@"Secondary"
                       color:[DEColorStyleModel colorStyleWithIdentifier:@"fds.color.core.ui.fbYellow.100"
                                                                   title:@"FB Yellow 100"
                                                                     hex:@"#ffba00"
                                                                   alpha:1]];
  DEStyledSystemInfo *system = [styledSystems styledSystemWithIdentifier:@"com.alpha.fds"];
  {
    NSArray<DEColorUsageStyleAndModel *> *colors = [system colorsForTextStyle:@"com.alpha.headline.xxmedium"
                                                                  forPlatform:@"iOS"];
    XCTAssertEqualObjects(@[ primaryColor ], colors);
  }

  {
    NSArray<DEColorUsageStyleAndModel *> *colors = [system colorsForTextStyle:@"com.alpha.headline.xxsmall"
                                                                  forPlatform:@"iOS"];
    NSArray<DEColorUsageStyleAndModel *> *expected = @[ primaryColor, secondaryColor ];
    XCTAssertEqualObjects(expected, colors);
  }

  {
    // Testing platform that doesn't exist
    NSArray<DEColorUsageStyleAndModel *> *colors = [system colorsForTextStyle:@"com.alpha.headline.xxsmall"
                                                                  forPlatform:@"No platform"];
    XCTAssertTrue(colors.count == 0);
  }
}

- (void)testTextStyleOverridingSupportedColorForPlatform
{
  DESharedStyledSystems *styledSystems = [DESharedStyledSystems new];
  DESystemInfoModel *systemModel =
    [DESystemInfoModel newWithName:@"Beta"
               detailedDescription:@"Beta"
                            author:@"Beta"
                   semanticVersion:semanticVersion(1)
                          systemID:@"com.beta"
                    legacySystemID:nil
                       packageName:@""
                            colors:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestBetaFile]
                        textStyles:[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestBetaFile]
                 iconImagesByScale:nil
            thumbnailImagesByScale:nil];
  [styledSystems registerSystem:systemModel];

  DEStyledSystemInfo *system = [styledSystems styledSystemWithIdentifier:@"com.beta"];

  // heading large should have its color style overridden with secondary color for android
  NSArray<DEColorUsageStyleAndModel *> *results = [system colorsForTextStyle:@"com.beta.text"
                                                                 forPlatform:@"Android"];

  DEColorUsageStyleAndModel *secondaryColor = [DEColorKitTestUtils
    usageModelWithIdentifier:@"com.beta.color.text.secondary"
                        name:@"Secondary"
                       color:[DEColorStyleModel colorStyleWithIdentifier:@"beta.color.core.ui.green.80"
                                                                   title:@"Beta Green"
                                                                     hex:@"#00ff00"
                                                                   alpha:1]];
  XCTAssertEqualObjects(results, @[ secondaryColor ]);

  DEColorUsageStyleAndModel *primaryColor = [DEColorKitTestUtils
    usageModelWithIdentifier:@"com.beta.color.text.primary"
                        name:@"Primary"
                       color:[DEColorStyleModel colorStyleWithIdentifier:@"beta.color.core.ui.purple.100"
                                                                   title:@"Beta Purple 100"
                                                                     hex:@"#ee82ee"
                                                                   alpha:1]];

  results = [system colorsForTextStyle:@"com.beta.text" forPlatform:@"iOS"];

  // Ensure that the same style for another platform is not overridden
  XCTAssertEqualObjects(results, (@[ primaryColor, secondaryColor ]));
}

- (void)testUpgradesTypeKit
{
  DESystemInfoModel *oldSystemModel =
    [DESystemInfoModel newWithName:@"Gamma"
               detailedDescription:@"Gamma"
                            author:@"Gamma"
                   semanticVersion:semanticVersion(1)
                          systemID:@"com.gamma"
                    legacySystemID:nil
                       packageName:@""
                            colors:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestGammaFile]
                        textStyles:[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestGammaFile]
                 iconImagesByScale:nil
            thumbnailImagesByScale:nil];

  DESystemInfoModel *newSystemModel = [DESystemInfoModel
               newWithName:@"Gamma"
       detailedDescription:@"Gamma"
                    author:@"Gamma"
           semanticVersion:semanticVersion(1)
                  systemID:@"com.gamma"
            legacySystemID:nil
               packageName:@""
                    colors:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestGammaFile]
                textStyles:[[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestAlphaFile] modelWithVersion:2]
         iconImagesByScale:nil
    thumbnailImagesByScale:nil];

  DESharedStyledSystems *styledSystems = [DESharedStyledSystems new];
  [styledSystems registerSystem:oldSystemModel];
  [styledSystems registerSystem:newSystemModel];

  XCTAssertEqualObjects([styledSystems styledSystemWithIdentifier:@"com.gamma"].typeKitModel,
                        newSystemModel.textStyles);
  XCTAssertEqualObjects([styledSystems styledSystemWithIdentifier:@"com.gamma"].colorKitModel,
                        newSystemModel.colors);

  // Shouldn't upgrade since it's old version
  [styledSystems registerSystem:oldSystemModel];

  XCTAssertEqualObjects([styledSystems styledSystemWithIdentifier:@"com.gamma"].typeKitModel,
                        newSystemModel.textStyles);
  XCTAssertEqualObjects([styledSystems styledSystemWithIdentifier:@"com.gamma"].colorKitModel,
                        newSystemModel.colors);
}

- (void)testUpgradesColorKit
{
  DESystemInfoModel *oldSystemModel =
    [DESystemInfoModel newWithName:@"Gamma"
               detailedDescription:@"Gamma"
                            author:@"Gamma"
                   semanticVersion:semanticVersion(1)
                          systemID:@"com.gamma"
                    legacySystemID:nil
                       packageName:@""
                            colors:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestGammaFile]
                        textStyles:[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestGammaFile]
                 iconImagesByScale:nil
            thumbnailImagesByScale:nil];

  DESystemInfoModel *newSystemModel =
    [DESystemInfoModel newWithName:@"Gamma"
               detailedDescription:@"Gamma"
                            author:@"Gamma"
                   semanticVersion:semanticVersion(1)
                          systemID:@"com.gamma"
                    legacySystemID:nil
                       packageName:@""
                            colors:[[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestAlphaFile]
                                     modelWithVersion:2]
                        textStyles:[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestGammaFile]
                 iconImagesByScale:nil
            thumbnailImagesByScale:nil];

  DESharedStyledSystems *styledSystems = [DESharedStyledSystems new];
  [styledSystems registerSystem:oldSystemModel];
  [styledSystems registerSystem:newSystemModel];

  XCTAssertEqualObjects([styledSystems styledSystemWithIdentifier:@"com.gamma"].typeKitModel,
                        newSystemModel.textStyles);
  XCTAssertEqualObjects([styledSystems styledSystemWithIdentifier:@"com.gamma"].colorKitModel,
                        newSystemModel.colors);

  // Shouldn't upgrade since it's old version
  [styledSystems registerSystem:oldSystemModel];

  XCTAssertEqualObjects([styledSystems styledSystemWithIdentifier:@"com.gamma"].typeKitModel,
                        newSystemModel.textStyles);
  XCTAssertEqualObjects([styledSystems styledSystemWithIdentifier:@"com.gamma"].colorKitModel,
                        newSystemModel.colors);
}

@end
