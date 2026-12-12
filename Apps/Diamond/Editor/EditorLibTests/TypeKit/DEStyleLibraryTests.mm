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

#import <OCMock/OCMock.h>
#import <XCTest/XCTest.h>

#import <ComponentLibraryModel/DESystemInfoModel.h>
#import <ComponentLibraryModel/DESystemSemanticVersionModel.h>
#import <EditorLib/DEColorKitModel+Mutation.h>
#import <EditorLib/DESharedStyledSystems.h>
#import <EditorLib/DEStyleLibrary.h>
#import <EditorLib/DETypeKitModel+Mutation.h>
#import <EditorUtils/DEUndoManager.h>
#import <EngineBridge/DEEngineBridge.h>
#import <Model/DEColorStyleModel+JSON.h>
#import <Model/DEIdentifier.h>
#import <Model/DEStyledSystemInfo.h>
#import <Model/DETextStyleConfigModel.h>
#import <Model/DETextStyleModel.h>

#import "DEColorKitTestUtils.h"
#import "DETypeKitTestUtils.h"

static DESystemSemanticVersionModel *semanticVersion(NSUInteger major, NSUInteger minor = 0, NSUInteger revision = 0)
{
  return [[DESystemSemanticVersionModel alloc] initWithMajor:major minor:minor revision:revision];
}

@interface DEStyleLibraryTests : XCTestCase
@end

@implementation DEStyleLibraryTests

- (void)testFilteringOfTextStyledSystems
{
  NSArray<DESystemInfoModel *> *systems = @[
    [DESystemInfoModel newWithName:@"Alpha"
               detailedDescription:@"Alpha"
                            author:nil
                   semanticVersion:semanticVersion(1)
                          systemID:@"com.alpha"
                    legacySystemID:nil
                       packageName:@""
                            colors:nil
                        textStyles:[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestAlphaFile]
                 iconImagesByScale:nil
            thumbnailImagesByScale:nil],
    [DESystemInfoModel newWithName:@"Beta"
               detailedDescription:@"Beta"
                            author:nil
                   semanticVersion:semanticVersion(1)
                          systemID:@"com.beta"
                    legacySystemID:nil
                       packageName:@""
                            colors:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestBetaFile]
                        textStyles:[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestBetaFile]
                 iconImagesByScale:nil
            thumbnailImagesByScale:nil],
    [DESystemInfoModel newWithName:@"Delta"
               detailedDescription:@"Delta"
                            author:nil
                   semanticVersion:semanticVersion(1)
                          systemID:@"com.alpha.delta"
                    legacySystemID:nil
                       packageName:@""
                            colors:nil
                        textStyles:[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestEmptyFile]
                 iconImagesByScale:nil
            thumbnailImagesByScale:nil],
    [DESystemInfoModel newWithName:@"Gamma"
               detailedDescription:@"Gamma"
                            author:nil
                   semanticVersion:semanticVersion(1)
                          systemID:@"com.gamma"
                    legacySystemID:nil
                       packageName:@""
                            colors:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestGammaFile]
                        textStyles:[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestGammaFile]
                 iconImagesByScale:nil
            thumbnailImagesByScale:nil],
  ];

  DESharedStyledSystems *sharedSystem = [DESharedStyledSystems new];
  for (DESystemInfoModel *system in systems) {
    [sharedSystem registerSystem:system];
  }

  id engineBridge = OCMClassMock([DEEngineBridge class]);
  id undoManager = OCMClassMock([NSUndoManager class]);
  DEStyleLibrary *styleLibrary = [[DEStyleLibrary alloc] initWithEngineBridge:engineBridge undoManager:undoManager];
  [styleLibrary setSharedStyleSystems:sharedSystem];

  {
    NSArray<DEStyledSystemInfo *> *expected = @[];
    XCTAssertTrue(expected.count == 0);
  }

  {
    NSArray<DEStyledSystemInfo *> *expected = @[
      [[DEStyledSystemInfo alloc]
        initWithIdentifier:@"com.beta"
                      name:@"Beta"
             colorKitModel:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestBetaFile]
              typeKitModel:[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestBetaFile]],
      [[DEStyledSystemInfo alloc]
        initWithIdentifier:@"com.gamma"
                      name:@"Gamma"
             colorKitModel:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestGammaFile]
              typeKitModel:[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestGammaFile]]
    ];
    XCTAssertEqualObjects(expected, [styleLibrary textStyledSystemsforPlatform:@"Android"]);
  }

  OCMVerifyAll(engineBridge);
  OCMVerifyAll(undoManager);
}

- (void)testTextStyledSystemsSorting
{
  id engineBridge = OCMClassMock([DEEngineBridge class]);
  id undoManager = OCMClassMock([NSUndoManager class]);
  DEStyleLibrary *styleLibrary = [[DEStyleLibrary alloc] initWithEngineBridge:engineBridge undoManager:undoManager];

  NSArray<DESystemInfoModel *> *systems = @[
    [DESystemInfoModel newWithName:@"Alpha"
               detailedDescription:@"Alpha"
                            author:nil
                   semanticVersion:semanticVersion(1)
                          systemID:@"com.alpha"
                    legacySystemID:nil
                       packageName:@""
                            colors:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestAlphaFile]
                        textStyles:[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestAlphaFile]
                 iconImagesByScale:nil
            thumbnailImagesByScale:nil],
    [DESystemInfoModel newWithName:@"alpha"
               detailedDescription:@"Alpha Lowercase"
                            author:nil
                   semanticVersion:semanticVersion(1)
                          systemID:@"com.alpha.lowercase"
                    legacySystemID:nil
                       packageName:@""
                            colors:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestAlphaFile]
                        textStyles:[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestAlphaFile]
                 iconImagesByScale:nil
            thumbnailImagesByScale:nil],
    [DESystemInfoModel newWithName:@"Gamma"
               detailedDescription:@"Gamma"
                            author:nil
                   semanticVersion:semanticVersion(1)
                          systemID:@"com.gamma"
                    legacySystemID:nil
                       packageName:@""
                            colors:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestAlphaFile]
                        textStyles:[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestAlphaFile]
                 iconImagesByScale:nil
            thumbnailImagesByScale:nil],
    [DESystemInfoModel newWithName:@"Delta"
               detailedDescription:@"Delta"
                            author:nil
                   semanticVersion:semanticVersion(1)
                          systemID:@"com.alpha.delta"
                    legacySystemID:nil
                       packageName:@""
                            colors:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestAlphaFile]
                        textStyles:[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestAlphaFile]
                 iconImagesByScale:nil
            thumbnailImagesByScale:nil],
  ];

  DESharedStyledSystems *sharedSystem = [DESharedStyledSystems new];
  for (DESystemInfoModel *system in systems) {
    [sharedSystem registerSystem:system];
  }

  [styleLibrary setSharedStyleSystems:sharedSystem];

  NSArray<DEStyledSystemInfo *> *expected = @[
    [[DEStyledSystemInfo alloc]
      initWithIdentifier:@"com.alpha"
                    name:@"Alpha"
           colorKitModel:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestAlphaFile]
            typeKitModel:[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestAlphaFile]],
    [[DEStyledSystemInfo alloc]
      initWithIdentifier:@"com.alpha.lowercase"
                    name:@"alpha"
           colorKitModel:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestAlphaFile]
            typeKitModel:[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestAlphaFile]],
    [[DEStyledSystemInfo alloc]
      initWithIdentifier:@"com.alpha.delta"
                    name:@"Delta"
           colorKitModel:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestAlphaFile]
            typeKitModel:[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestAlphaFile]],
    [[DEStyledSystemInfo alloc]
      initWithIdentifier:@"com.gamma"
                    name:@"Gamma"
           colorKitModel:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestAlphaFile]
            typeKitModel:[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestAlphaFile]],
  ];
  XCTAssertEqualObjects(expected, [styleLibrary textStyledSystemsforPlatform:@"iOS"]);
  OCMVerifyAll(engineBridge);
  OCMVerifyAll(undoManager);
}

- (void)testCommonColorStyleForTextStyle
{
  DESystemInfoModel *systemModel =
    [DESystemInfoModel newWithName:@"Alpha"
               detailedDescription:@"Alpha"
                            author:nil
                   semanticVersion:semanticVersion(1)
                          systemID:@"com.alpha"
                    legacySystemID:nil
                       packageName:@""
                            colors:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestAlphaFile]
                        textStyles:[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestAlphaFile]
                 iconImagesByScale:nil
            thumbnailImagesByScale:nil];
  DESharedStyledSystems *sharedSystem = [DESharedStyledSystems new];
  [sharedSystem registerSystem:systemModel];

  id engineBridge = OCMClassMock([DEEngineBridge class]);
  id undoManager = OCMClassMock([NSUndoManager class]);
  DEStyleLibrary *styleLibrary = [[DEStyleLibrary alloc] initWithEngineBridge:engineBridge undoManager:undoManager];
  [styleLibrary setSharedStyleSystems:sharedSystem];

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

  {
    NSArray<DEColorUsageStyleAndModel *> *colors =
      [styleLibrary commonColorsForTextStyles:@[ @"com.alpha.headline.xxmedium", @"com.alpha.headline.xxsmall" ]
                               inDesignSystem:@"com.alpha"
                                  forPlatform:@"iOS"];
    NSArray<DEColorUsageStyleAndModel *> *expected = @[ primaryColor ];
    XCTAssertEqualObjects(colors, expected);
  }

  {
    NSArray<DEColorUsageStyleAndModel *> *colors =
      [styleLibrary commonColorsForTextStyles:@[ @"com.alpha.headline.xxsmall", @"com.alpha.headline.xxlarge" ]
                               inDesignSystem:@"com.alpha"
                                  forPlatform:@"iOS"];
    NSArray<DEColorUsageStyleAndModel *> *expected = @[ primaryColor, secondaryColor ];
    XCTAssertEqualObjects(colors, expected);
  }

  {
    NSArray<DEColorUsageStyleAndModel *> *colors = [styleLibrary
      commonColorsForTextStyles:@[ @"com.alpha.headline.xxmedium", @"com.alpha.headline.xxlarge", @"random" ]
                 inDesignSystem:@"com.alpha"
                    forPlatform:@"iOS"];
    NSArray<DEColorStyleModel *> *expected = nil;
    XCTAssertEqualObjects(colors, expected);
  }

  OCMVerifyAll(engineBridge);
  OCMVerifyAll(undoManager);
}

- (void)testCommonColorStyleForTextStyleWithOverriddenPlatformColors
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

  id engineBridge = OCMClassMock([DEEngineBridge class]);
  id undoManager = OCMClassMock([NSUndoManager class]);
  DEStyleLibrary *styleLibrary = [[DEStyleLibrary alloc] initWithEngineBridge:engineBridge undoManager:undoManager];
  [styleLibrary setSharedStyleSystems:styledSystems];

  // heading large should have its color style overridden with secondary color for android
  NSArray<DEColorUsageStyleAndModel *> *results =
    [styleLibrary commonColorsForTextStyles:@[ @"com.beta.text", @"com.beta.headline.xxsmall" ]
                             inDesignSystem:@"com.beta"
                                forPlatform:@"Android"];

  DEColorUsageStyleAndModel *secondaryColor = [DEColorKitTestUtils
    usageModelWithIdentifier:@"com.beta.color.text.secondary"
                        name:@"Secondary"
                       color:[DEColorStyleModel colorStyleWithIdentifier:@"beta.color.core.ui.green.80"
                                                                   title:@"Beta Green"
                                                                     hex:@"#00ff00"
                                                                   alpha:1]];
  XCTAssertEqualObjects(results, (@[ secondaryColor ]));
  OCMVerifyAll(engineBridge);
  OCMVerifyAll(undoManager);
}

- (void)testDefaultColorStyleForTextStyle
{
  DESystemInfoModel *systemModel =
    [DESystemInfoModel newWithName:@"Alpha"
               detailedDescription:@"Alpha"
                            author:nil
                   semanticVersion:semanticVersion(1)
                          systemID:@"com.alpha"
                    legacySystemID:nil
                       packageName:@""
                            colors:[DEColorKitTestUtils colorKitModelForTestFile:DEColorKitTestAlphaFile]
                        textStyles:[DETypeKitTestUtils typeKitModelForTestFile:DETypeKitTestAlphaFile]
                 iconImagesByScale:nil
            thumbnailImagesByScale:nil];

  DESharedStyledSystems *sharedSystem = [DESharedStyledSystems new];
  [sharedSystem registerSystem:systemModel];

  id engineBridge = OCMClassMock([DEEngineBridge class]);
  id undoManager = OCMClassMock([NSUndoManager class]);
  DEStyleLibrary *styleLibrary = [[DEStyleLibrary alloc] initWithEngineBridge:engineBridge undoManager:undoManager];
  [styleLibrary setSharedStyleSystems:sharedSystem];

  DEColorUsageStyleAndModel *primaryColor = [DEColorKitTestUtils
    usageModelWithIdentifier:@"com.alpha.color.text.primary"
                        name:@"Primary"
                       color:[DEColorStyleModel colorStyleWithIdentifier:@"fds.color.core.ui.fbBlue.100"
                                                                   title:@"FB Blue 100"
                                                                     hex:@"#4267b2"
                                                                   alpha:1]];
  XCTAssertEqualObjects(primaryColor,
                        [styleLibrary defaultColorForTextStyle:@"com.alpha.headline.xxlarge"
                                               forDesignSystem:@"com.alpha"
                                                   forPlatform:@"iOS"]);

  OCMVerifyAll(engineBridge);
  OCMVerifyAll(undoManager);
}

- (void)testDefaultColorStyleForTextStyleWithPlatformOverriddenColorStyles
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

  id engineBridge = OCMClassMock([DEEngineBridge class]);
  id undoManager = OCMClassMock([NSUndoManager class]);
  DEStyleLibrary *styleLibrary = [[DEStyleLibrary alloc] initWithEngineBridge:engineBridge undoManager:undoManager];
  [styleLibrary setSharedStyleSystems:styledSystems];

  // heading large should have its color style overridden with secondary color for android
  DEColorUsageStyleAndModel *results = [styleLibrary defaultColorForTextStyle:@"com.beta.text"
                                                              forDesignSystem:@"com.beta"
                                                                  forPlatform:@"Android"];

  DEColorUsageStyleAndModel *secondaryColor = [DEColorKitTestUtils
    usageModelWithIdentifier:@"com.beta.color.text.secondary"
                        name:@"Secondary"
                       color:[DEColorStyleModel colorStyleWithIdentifier:@"beta.color.core.ui.green.80"
                                                                   title:@"Beta Green"
                                                                     hex:@"#00ff00"
                                                                   alpha:1]];
  XCTAssertEqualObjects(results, secondaryColor);
  OCMVerifyAll(engineBridge);
  OCMVerifyAll(undoManager);
}

- (void)compareStyleLibrary:(DEStyleLibrary *)library1 withLibrary:(DEStyleLibrary *)library2
{
  NSArray<NSString *> *platforms = @[ @"iOS", @"Android" ];
  for (NSString *platform in platforms) {
    NSArray<DEStyledSystemInfo *> *systems = [library1 textStyledSystemsforPlatform:platform];
    NSArray<DEStyledSystemInfo *> *systems2 = [library2 textStyledSystemsforPlatform:platform];
    XCTAssertEqualObjects(systems, systems2);
    for (DEStyledSystemInfo *system in systems) {
      XCTAssertEqualObjects([library1 defaultTextStyleForDesignSystem:system.identifier forPlatform:platform],
                            [library2 defaultTextStyleForDesignSystem:system.identifier forPlatform:platform]);

      NSArray<DETextStyleModel *> *textStyles = [library1 textStylesForDesignSystem:system.identifier
                                                                        forPlatform:platform];
      XCTAssertEqualObjects(textStyles, [library2 textStylesForDesignSystem:system.identifier forPlatform:platform]);

      for (DETextStyleModel *textModel in textStyles) {
        XCTAssertEqualObjects([library1 defaultColorForTextStyle:textModel.identifier
                                                 forDesignSystem:system.identifier
                                                     forPlatform:platform],
                              [library2 defaultColorForTextStyle:textModel.identifier
                                                 forDesignSystem:system.identifier
                                                     forPlatform:platform]);

        NSArray<DEColorUsageStyleAndModel *> *colorStyles = [library1 colorsForTextStyle:textModel.identifier
                                                                         forDesignSystem:system.identifier
                                                                             forPlatform:platform];
        XCTAssertEqualObjects(colorStyles,
                              [library2 colorsForTextStyle:textModel.identifier
                                           forDesignSystem:system.identifier
                                               forPlatform:platform]);
      }
    }
  }
}

@end
