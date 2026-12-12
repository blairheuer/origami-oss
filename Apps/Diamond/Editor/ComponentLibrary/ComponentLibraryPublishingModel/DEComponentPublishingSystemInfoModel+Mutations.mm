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

#import "DEComponentPublishingSystemInfoModel+Mutations.h"

#import <Common/DDocumentSystemInfoModel.h>
#import <ComponentLibraryModel/DESystemSemanticVersionModel+Mutations.h>
#import <ComponentLibraryPublishingModel/DEComponentPublishingSystemInfoModelBuilder.h>
#import <ComponentLibraryPublishingModel/DESystemInfoDetailsModel+Mutations.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingDestinationModel.h>
#import <ComponentLibraryPublishingModel/DESystemPublishingStoreDestinationDetailsModel.h>
#import <ComponentStoreModel/DEComponentStoreCategoryModel.h>
#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEPatchModel.h>

static NSString *const kDEIconDefaultImageName = @"icon_component_bordered";
static NSString *const kDEThumbnailDefaultImageName = @"welcome_window_component_placeholder";
static NSString *const kDEFilePNGExtension = @"png";

NS_ASSUME_NONNULL_BEGIN

@implementation DEComponentPublishingSystemInfoModel (Mutations)

- (DEComponentPublishingSystemInfoModel *)withDetails:(DESystemInfoDetailsModel *)details
{
  return [[[DEComponentPublishingSystemInfoModelBuilder
    componentPublishingSystemInfoModelFromExistingComponentPublishingSystemInfoModel:self] withDetailsModel:details]
    build];
}

- (DEComponentPublishingSystemInfoModel *)withComponents:(NSArray<DEComponent *> *)components
{
  return [[[DEComponentPublishingSystemInfoModelBuilder
    componentPublishingSystemInfoModelFromExistingComponentPublishingSystemInfoModel:self] withComponents:components]
    build];
}

- (DEComponentPublishingSystemInfoModel *)withTextStylesURL:(nullable NSURL *)textStylesURL
{
  return [[[DEComponentPublishingSystemInfoModelBuilder
    componentPublishingSystemInfoModelFromExistingComponentPublishingSystemInfoModel:self]
    withTextStylesURL:textStylesURL] build];
}

- (DEComponentPublishingSystemInfoModel *)withColorsURL:(nullable NSURL *)colorsURL
{
  return [[[DEComponentPublishingSystemInfoModelBuilder
    componentPublishingSystemInfoModelFromExistingComponentPublishingSystemInfoModel:self] withColorsURL:colorsURL]
    build];
}

- (DEComponentPublishingSystemInfoModel *)withDestinationModel:(DESystemPublishingDestinationModel *)destinationModel
{
  return [[[DEComponentPublishingSystemInfoModelBuilder
    componentPublishingSystemInfoModelFromExistingComponentPublishingSystemInfoModel:self]
    withDestinationModel:destinationModel] build];
}

+ (nullable DEComponentPublishingSystemInfoModel *)fromDocumentModel:(DDocumentSystemInfoModel *)documentSystemInfoModel
                                                           withError:(NSError *_Nullable *_Nonnull)error
{
  DESystemSemanticVersionModel *const versionModel =
    [DESystemSemanticVersionModel fromVersionString:documentSystemInfoModel.version withError:error];

  if ((error && *error) || !versionModel) {
    // The error double-pointer was filled by the version convenience init, return nil
    return nil;
  }

  NSURL *const iconURL = documentSystemInfoModel.iconURL ?: [self.class componentSystemDefaultIconImageURL];

  NSURL *const thumbnailURL =
    documentSystemInfoModel.thumbnailURL ?: [self.class componentSystemDefaultThumbnailImageURL];

  DESystemInfoDetailsModel *const details =
    [[DESystemInfoDetailsModel alloc] initWithSystemID:documentSystemInfoModel.systemID
                                        legacySystemID:documentSystemInfoModel.legacySystemID
                                                  name:documentSystemInfoModel.name
                                                author:documentSystemInfoModel.author
                                     systemDescription:documentSystemInfoModel.systemDescription
                                               version:versionModel
                                          releaseNotes:documentSystemInfoModel.releaseNotes
                                              keywords:documentSystemInfoModel.keywords
                                               iconURL:iconURL
                                          thumbnailURL:thumbnailURL];

  DESystemPublishingStoreDestinationDetailsModel *storeDetailsModel = nil;
  if (NSString *const tagline = documentSystemInfoModel.tagline) {
    // The tagline is a required/nonnull field on the destinationDetailsModel.
    // If this has been persisted on the documentSystemInfoModel, it means the user previously uploaded to store.

    DEComponentStoreCategoryModel *categoryModel = nil;
    NSString *const categoryIdentifier = documentSystemInfoModel.categoryIdentifier;
    NSString *const categoryTitle = documentSystemInfoModel.categoryTitle;
    if (categoryIdentifier.length > 0 && categoryTitle.length > 0) {
      categoryModel = [[DEComponentStoreCategoryModel alloc] initWithName:categoryTitle identifier:categoryIdentifier];
    }

    storeDetailsModel =
      [[DESystemPublishingStoreDestinationDetailsModel alloc] initWithTagline:tagline
                                                                     category:categoryModel
                                                               bannerImageURL:documentSystemInfoModel.bannerImageURL
                                                           creatingNewLibrary:categoryModel == nil ? YES : NO];
  }

  DESystemPublishingDestinationModel *const destinationModel = [[DESystemPublishingDestinationModel alloc]
    initWithLocalExportDirectoryURL:documentSystemInfoModel.localExportDirectoryURL
                  storeDetailsModel:storeDetailsModel
                     publishToStore:documentSystemInfoModel.publishToStore];

  return [[DEComponentPublishingSystemInfoModel alloc] initWithDetailsModel:details
                                                              textStylesURL:documentSystemInfoModel.textStylesURL
                                                                  colorsURL:documentSystemInfoModel.colorsURL
                                                                 components:@[]
                                                           destinationModel:destinationModel];
}

+ (nullable DEComponentPublishingSystemInfoModel *)newWithIdentifier:(NSString *)libraryIdentifier
{
  NSURL *const defaultIconURL = [self componentSystemDefaultIconImageURL];
  NSURL *const defaultThumbnailURL = [self componentSystemDefaultThumbnailImageURL];
  if (!defaultIconURL || !defaultThumbnailURL) {
    DECReportMustFix(
      @"Unexpectedly found null for either the default Icon or Thumbnail image URLs, which must are bundled images and shoud be nonnull");
    return nil;
  }

  DESystemSemanticVersionModel *const initialVersionModel = [[DESystemSemanticVersionModel alloc] initWithMajor:1
                                                                                                          minor:0
                                                                                                       revision:0];

  DESystemInfoDetailsModel *const details = [[DESystemInfoDetailsModel alloc] initWithSystemID:libraryIdentifier
                                                                                legacySystemID:nil
                                                                                          name:@""
                                                                                        author:@""
                                                                             systemDescription:@""
                                                                                       version:initialVersionModel
                                                                                  releaseNotes:@""
                                                                                      keywords:@[]
                                                                                       iconURL:defaultIconURL
                                                                                  thumbnailURL:defaultThumbnailURL];

  DESystemPublishingDestinationModel *destinationModel =
    [[DESystemPublishingDestinationModel alloc] initWithLocalExportDirectoryURL:nil
                                                              storeDetailsModel:nil
                                                                 publishToStore:NO];

  return [[DEComponentPublishingSystemInfoModel alloc] initWithDetailsModel:details
                                                              textStylesURL:nil
                                                                  colorsURL:nil
                                                                 components:@[]
                                                           destinationModel:destinationModel];
}

+ (nullable NSURL *)componentSystemDefaultIconImageURL
{
  return [[NSBundle bundleForClass:self.class] URLForResource:kDEIconDefaultImageName
                                                withExtension:kDEFilePNGExtension];
}

+ (nullable NSURL *)componentSystemDefaultThumbnailImageURL
{
  return [[NSBundle bundleForClass:self.class] URLForResource:kDEThumbnailDefaultImageName
                                                withExtension:kDEFilePNGExtension];
}

@end

NS_ASSUME_NONNULL_END
