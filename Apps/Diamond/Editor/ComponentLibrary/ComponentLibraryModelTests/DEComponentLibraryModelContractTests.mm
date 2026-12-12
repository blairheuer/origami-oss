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

#import <ComponentLibraryModel/DESystemSemanticVersionModel.h>
#import <ComponentLibraryModel/DESystemSemanticVersionModelBuilder.h>
#import <ComponentLibraryPublishingModel/DEComponentLibraryDiskWriterResult.h>
#import <ComponentLibraryPublishingModel/DEComponentLibraryPublisherProgressModel.h>
#import <ComponentLibraryPublishingModel/DEComponentPublishingSystemInfoModel.h>
#import <ComponentLibraryPublishingModel/DEComponentPublishingSystemInfoModelBuilder.h>
#import <ComponentLibraryPublishingModel/DESystemInfoDetailsModel.h>
#import <ComponentLibraryPublishingModel/DESystemInfoDetailsModelBuilder.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingDestinationModel.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingDestinationModelBuilder.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingStoreDestinationDetailsModel.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingStoreDestinationDetailsModelBuilder.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingWizardHeaderStepModel.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingWizardHeaderStepModelBuilder.h>
#import <ComponentStoreModel/DEComponentStoreCategoryModel.h>
#import <ModelSupportTestSupport/DEModelContractTestSupport.h>

@interface DEComponentLibraryModelContractTests : XCTestCase
@end

@implementation DEComponentLibraryModelContractTests

- (DESystemSemanticVersionModel *)version
{
  return [[DESystemSemanticVersionModel alloc] initWithMajor:1 minor:2 revision:3];
}

- (DEComponentStoreCategoryModel *)category
{
  return [[DEComponentStoreCategoryModel alloc] initWithName:@"category" identifier:@"category-id"];
}

- (DESystemPublishingStoreDestinationDetailsModel *)storeDetails
{
  return [[DESystemPublishingStoreDestinationDetailsModel alloc] initWithTagline:@"tagline"
                                                                        category:[self category]
                                                                  bannerImageURL:[NSURL fileURLWithPath:@"/banner"]
                                                              creatingNewLibrary:YES];
}

- (DESystemPublishingDestinationModel *)destination
{
  return [[DESystemPublishingDestinationModel alloc] initWithLocalExportDirectoryURL:[NSURL fileURLWithPath:@"/export"]
                                                                   storeDetailsModel:[self storeDetails]
                                                                      publishToStore:YES];
}

- (DESystemInfoDetailsModel *)details
{
  return [[DESystemInfoDetailsModel alloc] initWithSystemID:@"system-id"
                                             legacySystemID:@"legacy-id"
                                                       name:@"name"
                                                     author:@"author"
                                          systemDescription:@"description"
                                                    version:[self version]
                                               releaseNotes:@"release notes"
                                                   keywords:@[ @"keyword" ]
                                                    iconURL:[NSURL fileURLWithPath:@"/icon"]
                                               thumbnailURL:[NSURL fileURLWithPath:@"/thumbnail"]];
}

- (DEComponentPublishingSystemInfoModel *)publishingSystemInfo
{
  return [[DEComponentPublishingSystemInfoModel alloc] initWithDetailsModel:[self details]
                                                              textStylesURL:[NSURL fileURLWithPath:@"/text-styles"]
                                                                  colorsURL:[NSURL fileURLWithPath:@"/colors"]
                                                                 components:@[]
                                                           destinationModel:[self destination]];
}

- (void)testSemanticVersionContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [self version];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DESystemSemanticVersionModel.class, factory, @{
    @"major" : @4,
    @"minor" : @5,
    @"revision" : @6,
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testPublisherProgressContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEComponentLibraryPublisherProgressModel alloc] initWithProgress:0.25
                                                        humanReadableProgress:@"25"
                                                                  titleString:@"Publishing"];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEComponentLibraryPublisherProgressModel.class, factory, @{
    @"progress" : @0.75,
    @"humanReadableProgress" : @"75",
    @"titleString" : @"Uploading",
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testPublishingSystemInfoContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [self publishingSystemInfo];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEComponentPublishingSystemInfoModel.class, factory, @{
    @"detailsModel" : [[DESystemInfoDetailsModel alloc] initWithSystemID:@"other-id"
                                                          legacySystemID:nil
                                                                    name:@"other"
                                                                  author:@"other"
                                                       systemDescription:nil
                                                                 version:[self version]
                                                            releaseNotes:nil
                                                                keywords:nil
                                                                 iconURL:nil
                                                            thumbnailURL:nil],
    @"textStylesURL" : [NSURL fileURLWithPath:@"/other-text-styles"],
    @"colorsURL" : [NSURL fileURLWithPath:@"/other-colors"],
    @"components" : @[ [NSNull null] ],
    @"destinationModel" : [[DESystemPublishingDestinationModel alloc] initWithLocalExportDirectoryURL:nil
                                                                                    storeDetailsModel:nil
                                                                                       publishToStore:NO],
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testDiskWriterDestinationResultContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEComponentLibraryDiskWriterResult alloc]
      initWithParentDirectoryURL:[NSURL fileURLWithPath:@"/parent"]
            origamiSystemFileURL:[NSURL fileURLWithPath:@"/parent/system.origami-system"]];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEComponentLibraryDiskWriterResult.class, factory, @{
    @"parentDirectoryURL" : [NSURL fileURLWithPath:@"/other-parent"],
    @"origamiSystemFileURL" : [NSURL fileURLWithPath:@"/other-parent/other.origami-system"],
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testSystemInfoDetailsContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [self details];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DESystemInfoDetailsModel.class, factory, @{
    @"systemID" : @"other-system-id",
    @"legacySystemID" : NSNull.null,
    @"name" : @"other-name",
    @"author" : @"other-author",
    @"systemDescription" : @"other-description",
    @"version" : [[DESystemSemanticVersionModel alloc] initWithMajor:4 minor:5 revision:6],
    @"releaseNotes" : @"other-release-notes",
    @"keywords" : @[ @"keyword", @"other-keyword" ],
    @"iconURL" : [NSURL fileURLWithPath:@"/other-icon"],
    @"thumbnailURL" : [NSURL fileURLWithPath:@"/other-thumbnail"],
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testPublishingDestinationContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [self destination];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DESystemPublishingDestinationModel.class, factory, @{
    @"localExportDirectoryURL" : [NSURL fileURLWithPath:@"/other-export"],
    @"storeDetailsModel" : NSNull.null,
    @"publishToStore" : @NO,
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testStoreDestinationDetailsContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [self storeDetails];
  };
  NSArray<NSString *> *failures =
    DEModelContractFailures(DESystemPublishingStoreDestinationDetailsModel.class, factory, @{
      @"tagline" : @"other-tagline",
      @"category" : [[DEComponentStoreCategoryModel alloc] initWithName:@"other-category"
                                                             identifier:@"other-category-id"],
      @"bannerImageURL" : [NSURL fileURLWithPath:@"/other-banner"],
      @"creatingNewLibrary" : @NO,
    });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testWizardHeaderStepContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DESystemPublishingWizardHeaderStepModel alloc] initWithTitle:@"title"
                                                                 subtitle:@"subtitle"
                                                               stepStatus:DEPublishingStepStatusComplete];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DESystemPublishingWizardHeaderStepModel.class, factory, @{
    @"title" : @"other-title",
    @"subtitle" : @"other-subtitle",
    @"stepStatus" : @(DEPublishingStepStatusIncomplete),
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testSemanticVersionBuilderPreservesEveryPropertyAndDefaults
{
  DESystemSemanticVersionModel *model =
    [[[[DESystemSemanticVersionModelBuilder systemSemanticVersionModel] withMajor:1] withMinor:2] withRevision:3].build;
  XCTAssertEqualObjects(model, [self version]);
  XCTAssertEqualObjects([[DESystemSemanticVersionModelBuilder
                          systemSemanticVersionModelFromExistingSystemSemanticVersionModel:model] build],
                        model);

  DESystemSemanticVersionModel *defaults = [[DESystemSemanticVersionModelBuilder systemSemanticVersionModel] build];
  XCTAssertEqualObjects(defaults, [[DESystemSemanticVersionModel alloc] initWithMajor:0 minor:0 revision:0]);
}

- (void)testPublishingSystemInfoBuilderPreservesEveryProperty
{
  DESystemInfoDetailsModel *details = [self details];
  DESystemPublishingDestinationModel *destination = [self destination];
  NSURL *textStylesURL = [NSURL fileURLWithPath:@"/text-styles"];
  NSURL *colorsURL = [NSURL fileURLWithPath:@"/colors"];

  DEComponentPublishingSystemInfoModelBuilder *builder =
    [[DEComponentPublishingSystemInfoModelBuilder alloc] initWithDetailsModel:details
                                                                   components:@[]
                                                             destinationModel:destination];
  [builder withDetailsModel:details];
  [builder withTextStylesURL:textStylesURL];
  [builder withColorsURL:colorsURL];
  [builder withComponents:@[]];
  [builder withDestinationModel:destination];
  DEComponentPublishingSystemInfoModel *model = [builder build];

  XCTAssertEqualObjects(model, [self publishingSystemInfo]);
  XCTAssertEqualObjects(
    [[DEComponentPublishingSystemInfoModelBuilder
      componentPublishingSystemInfoModelFromExistingComponentPublishingSystemInfoModel:model] build],
    model);
}

- (void)testSystemInfoDetailsBuilderPreservesEveryProperty
{
  DESystemSemanticVersionModel *version = [self version];
  DESystemInfoDetailsModelBuilder *builder = [[DESystemInfoDetailsModelBuilder alloc] initWithSystemID:@"system-id"
                                                                                                  name:@"name"
                                                                                                author:@"author"
                                                                                               version:version];
  [builder withSystemID:@"system-id"];
  [builder withLegacySystemID:@"legacy-id"];
  [builder withName:@"name"];
  [builder withAuthor:@"author"];
  [builder withSystemDescription:@"description"];
  [builder withVersion:version];
  [builder withReleaseNotes:@"release notes"];
  [builder withKeywords:@[ @"keyword" ]];
  [builder withIconURL:[NSURL fileURLWithPath:@"/icon"]];
  [builder withThumbnailURL:[NSURL fileURLWithPath:@"/thumbnail"]];
  DESystemInfoDetailsModel *model = [builder build];

  XCTAssertEqualObjects(model, [self details]);
  XCTAssertEqualObjects(
    [[DESystemInfoDetailsModelBuilder systemInfoDetailsModelFromExistingSystemInfoDetailsModel:model] build], model);
}

- (void)testPublishingDestinationBuilderPreservesEveryPropertyAndDefaults
{
  DESystemPublishingDestinationModelBuilder *builder =
    [DESystemPublishingDestinationModelBuilder systemPublishingDestinationModel];
  [builder withLocalExportDirectoryURL:[NSURL fileURLWithPath:@"/export"]];
  [builder withStoreDetailsModel:[self storeDetails]];
  [builder withPublishToStore:YES];
  DESystemPublishingDestinationModel *model = [builder build];

  XCTAssertEqualObjects(model, [self destination]);
  XCTAssertEqualObjects([[DESystemPublishingDestinationModelBuilder
                          systemPublishingDestinationModelFromExistingSystemPublishingDestinationModel:model] build],
                        model);

  DESystemPublishingDestinationModel *defaults =
    [[DESystemPublishingDestinationModelBuilder systemPublishingDestinationModel] build];
  XCTAssertEqualObjects(defaults,
                        [[DESystemPublishingDestinationModel alloc] initWithLocalExportDirectoryURL:nil
                                                                                  storeDetailsModel:nil
                                                                                     publishToStore:NO]);
}

- (void)testStoreDestinationDetailsBuilderPreservesEveryProperty
{
  DESystemPublishingStoreDestinationDetailsModelBuilder *builder =
    [[DESystemPublishingStoreDestinationDetailsModelBuilder alloc] initWithTagline:@"tagline"];
  [builder withTagline:@"tagline"];
  [builder withCategory:[self category]];
  [builder withBannerImageURL:[NSURL fileURLWithPath:@"/banner"]];
  [builder withCreatingNewLibrary:YES];
  DESystemPublishingStoreDestinationDetailsModel *model = [builder build];

  XCTAssertEqualObjects(model, [self storeDetails]);
  XCTAssertEqualObjects(
    [[DESystemPublishingStoreDestinationDetailsModelBuilder
      systemPublishingStoreDestinationDetailsModelFromExistingSystemPublishingStoreDestinationDetailsModel:model]
      build],
    model);
}

- (void)testWizardHeaderStepBuilderPreservesEveryProperty
{
  DESystemPublishingWizardHeaderStepModelBuilder *builder =
    [[DESystemPublishingWizardHeaderStepModelBuilder alloc] initWithTitle:@"title" subtitle:@"subtitle"];
  [builder withTitle:@"title"];
  [builder withSubtitle:@"subtitle"];
  [builder withStepStatus:DEPublishingStepStatusComplete];
  DESystemPublishingWizardHeaderStepModel *model = [builder build];
  DESystemPublishingWizardHeaderStepModel *expected =
    [[DESystemPublishingWizardHeaderStepModel alloc] initWithTitle:@"title"
                                                          subtitle:@"subtitle"
                                                        stepStatus:DEPublishingStepStatusComplete];

  XCTAssertEqualObjects(model, expected);
  XCTAssertEqualObjects(
    [[DESystemPublishingWizardHeaderStepModelBuilder
      systemPublishingWizardHeaderStepModelFromExistingSystemPublishingWizardHeaderStepModel:model] build],
    model);
}

@end
