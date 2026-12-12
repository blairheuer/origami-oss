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

#import "DESystemInfoModel.h"

#import <Cocoa/Cocoa.h>
#import <ComponentLibraryCommon/DESystemFileMakerConstants.h>
#import <ComponentLibraryModel/DESystemSemanticVersionModel.h>
#import <ComponentLibraryModel/DESystemSemanticVersionModel+Mutations.h>
#import <DEReportObjC/DEReportObjC.h>
#import <Log/DLog.h>
#import <Model/DEColorKitModel+JSON.h>
#import <Model/DETypeKitModel+JSON.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSDictionary+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

NSString *const kDESystemInfoLargeIconPrefix = @"-large";

@implementation DESystemInfoModel

+ (instancetype)new
{
  return [self newWithName:@""
       detailedDescription:@""
                    author:@""
           semanticVersion:[[DESystemSemanticVersionModel alloc] initWithMajor:0 minor:0 revision:0]
                  systemID:@""
            legacySystemID:nil
               packageName:@""
                    colors:nil
                textStyles:nil
         iconImagesByScale:@{}
    thumbnailImagesByScale:@{}];
}

+ (nullable instancetype)newWithName:(NSString *)name
                 detailedDescription:(NSString *)detailedDescription
                              author:(nullable NSString *)author
                     semanticVersion:(DESystemSemanticVersionModel *)semanticVersion
                            systemID:(NSString *)systemID
                      legacySystemID:(nullable NSString *)legacySystemID
                         packageName:(NSString *)packageName
                              colors:(nullable DEColorKitModel *)colors
                          textStyles:(nullable NSDictionary<NSString *, DETextStyleModel *> *)textStyles
                   iconImagesByScale:(nullable NSDictionary<NSString *, NSImage *> *)iconImagesByScale
              thumbnailImagesByScale:(nullable NSDictionary<NSString *, NSImage *> *)thumbnailImagesByScale
{
  DESystemInfoModel *model = [[self alloc] init];
  if (!model) {
    return nil;
  }

  model->_name = [name copy];
  model->_detailedDescription = [detailedDescription copy];
  model->_author = [author copy];
  model->_semanticVersion = [semanticVersion copy];
  model->_systemID = [systemID copy];
  model->_legacySystemID = [legacySystemID copy];
  model->_packageName = [packageName copy];
  model->_colors = [colors copy];
  model->_textStyles = [textStyles copy];
  model->_iconImagesByScale = [iconImagesByScale copy];
  model->_thumbnailImagesByScale = [thumbnailImagesByScale copy];

  return model;
}

+ (nullable instancetype)systemInfoModelForSystemAtURL:(NSURL *)URL
{
  JSONObj *const rep = [self _infoJSONForSystemAtURL:URL];
  if (!rep) {
    return nil;
  }

  // Load actual NSImage objects from the icons folder
  NSDictionary<NSString *, NSImage *> *const loadedIconImages =
    [rep[DESystemFileModelIconKey] mapObjects:^id(id key, NSString *iconName, BOOL *stop) {
      NSURL *const iconURL =
        [[URL URLByAppendingPathComponent:DESystemFolderIconsPath] URLByAppendingPathComponent:iconName];
      if (!iconURL) {
        DECReportMustFix(
          @"Could not construct URL for file with name: %@, and parent directory URL: %@", iconName, URL);
        return nil;
      }
      return [[NSImage alloc] initWithContentsOfURL:iconURL];
    }];

  NSDictionary<NSString *, NSImage *> *const loadedThumbnailImages =
    [rep[DESystemFileModelThumbnailKey] mapObjects:^id(id key, NSString *thumbnailName, BOOL *stop) {
      NSURL *const thumbnailURL =
        [[URL URLByAppendingPathComponent:DESystemFolderThumbnailsPath] URLByAppendingPathComponent:thumbnailName];
      if (!thumbnailURL) {
        DECReportMustFix(
          @"Could not construct URL for file with name: %@, and parent directory URL: %@", thumbnailName, URL);
        return nil;
      }
      return [[NSImage alloc] initWithContentsOfURL:thumbnailURL];
    }];

  DEColorKitModel *colorKitModel = nil;
  if (NSURL *const colorURL = [URL URLByAppendingPathComponent:DESystemFileMakerColorFileName]) {
    if (NSData *const colorData = [NSData dataWithContentsOfURL:colorURL options:NSDataReadingMappedIfSafe error:nil]) {
      if (NSDictionary<NSString *, id> *const colorDict =
            [NSJSONSerialization JSONObjectWithData:colorData options:NSJSONReadingMutableContainers error:nil]) {
        colorKitModel = [DEColorKitModel fromDictionaryRepresentation:colorDict];
      }
    }
  }

  DETypeKitModel *typeKitModel = nil;
  if (NSURL *const textStylesURL = [URL URLByAppendingPathComponent:DESystemFileMakerTextStyleFileName]) {
    if (NSData *const textStyleData = [NSData dataWithContentsOfURL:textStylesURL
                                                            options:NSDataReadingMappedIfSafe
                                                              error:nil]) {
      if (NSDictionary<NSString *, id> *const textDict =
            [NSJSONSerialization JSONObjectWithData:textStyleData options:NSJSONReadingMutableContainers error:nil]) {
        typeKitModel = [DETypeKitModel fromDictionaryRepresentation:textDict];
      }
    }
  }

  NSString *packageName = @"";
  if (NSURL *const packageURL = [URL URLByAppendingPathComponent:DESystemFileMakerPackageFileName]) {
    if (NSData *const packageData = [NSData dataWithContentsOfURL:packageURL]) {
      JSONObj *const packageRep =
        DESafeDictionary([NSJSONSerialization JSONObjectWithData:packageData
                                                         options:NSJSONReadingMutableContainers
                                                           error:nil]);
      packageName = DESafeString(packageRep[DESystemFileModelNameKey]) ?: @"";
    }
  }

  // Process systemID version from file.
  NSError *versionError;
  DESystemSemanticVersionModel *semanticVersion =
    [DESystemSemanticVersionModel fromVersionString:DESafeString(rep[DESystemFileModelVersionKey])
                                             strict:NO
                                          withError:&versionError];
  if (!semanticVersion) {
    // Fallback to avoid this breaking loading file.
    DEReportWarning(
      @"Unable to get version from string in file, so providing empty version to avoid not loading file. (error: %@)",
      versionError);
    semanticVersion = [[DESystemSemanticVersionModel alloc] initWithMajor:1 minor:0 revision:0];
  }

  return [self newWithName:rep[DESystemFileModelNameKey]
       detailedDescription:rep[DESystemFileModelDescriptionKey]
                    author:rep[DESystemFileModelAuthorKey]
           semanticVersion:semanticVersion
                  systemID:rep[DESystemFileModelSystemKey]
            legacySystemID:rep[DESystemFileModelLegacySystemIDKey]
               packageName:packageName
                    colors:colorKitModel
                textStyles:typeKitModel
         iconImagesByScale:loadedIconImages
    thumbnailImagesByScale:loadedThumbnailImages];
}

+ (nullable NSString *)nameFromSystemInfoModelForSystemAtURL:(NSURL *)URL
{
  JSONObj *const rep = [self _infoJSONForSystemAtURL:URL];
  if (rep) {
    return rep[DESystemFileModelNameKey];
  }
  return nil;
}

- (NSString *)componentPrototypePrefix
{
  if (self.legacySystemID.length) {
    return self.legacySystemID;
  }
  return self.systemID;
}

+ (nullable JSONObj *)_infoJSONForSystemAtURL:(NSURL *)URL
{
  NSURL *const infoURL = [URL URLByAppendingPathComponent:DESystemFileMakerInfoFileName];
  if (!infoURL) {
    return nil;
  }

  NSData *const data = [NSData dataWithContentsOfURL:infoURL];
  if (!data) {
    DEReportWarning(@"Attempted to read missing systemID %@.", infoURL);
    return nil;
  }

  return DESafeDictionary([NSJSONSerialization JSONObjectWithData:data
                                                          options:NSJSONReadingMutableContainers
                                                            error:nil]);
}

- (NSImage *)largeIconImageForScale:(CGFloat)scale
{
  NSString *const key = [NSString stringWithFormat:@"%@@%gx", kDESystemInfoLargeIconPrefix, scale];
  return _iconImagesByScale[key];
}

- (NSImage *)smallIconImageForScale:(CGFloat)scale
{
  NSString *const key = [NSString stringWithFormat:@"@%gx", scale];
  NSImage *image = _iconImagesByScale[key];
  // if no image found, fallback on the large image
  if (image == nil) {
    image = [self largeIconImageForScale:scale];
  }
  return image;
}

- (NSString *)iconImageFileNameForScaleKey:(NSString *)scaleKey
{
  NSString *scaleSuffix =
    [scaleKey hasSuffix:@"@1x"] ? [scaleKey stringByReplacingOccurrencesOfString:@"@1x" withString:@""] : scaleKey;
  return [NSString stringWithFormat:@"icon%@.png", scaleSuffix];
}

- (NSImage *)largeThumbnailImageForScale:(CGFloat)scale
{
  NSString *const key = [NSString stringWithFormat:@"%@@%gx", kDESystemInfoLargeIconPrefix, scale];
  return _thumbnailImagesByScale[key];
}

- (NSImage *)smallThumbnailImageForScale:(CGFloat)scale
{
  NSString *const key = [NSString stringWithFormat:@"@%gx", scale];
  NSImage *image = _thumbnailImagesByScale[key];
  // if no image found, fallback on the large image
  if (image == nil) {
    image = [self largeThumbnailImageForScale:scale];
  }
  return image;
}

- (NSString *)thumbnailImageFileNameForScaleKey:(NSString *)scaleKey
{
  NSString *scaleSuffix =
    [scaleKey hasSuffix:@"@1x"] ? [scaleKey stringByReplacingOccurrencesOfString:@"@1x" withString:@""] : scaleKey;
  return [NSString stringWithFormat:@"thumbnail%@.png", scaleSuffix];
}

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  return [object isKindOfClass:[DESystemInfoModel class]] && [self isEqualToSystemInfo:object];
}

- (BOOL)isEqualToSystemInfo:(DESystemInfoModel *)other
{
  if (other == self) {
    return YES;
  }

  return other && (_name == other->_name || [_name isEqualToString:other->_name]) &&
    (_detailedDescription == other->_detailedDescription ||
     [_detailedDescription isEqualToString:other->_detailedDescription]) &&
    (_author == other->_author || [_author isEqualToString:other->_author]) &&
    (_semanticVersion == other->_semanticVersion || [_semanticVersion isEqual:other->_semanticVersion]) &&
    (_systemID == other->_systemID || [_systemID isEqualToString:other->_systemID]) &&
    (_legacySystemID == other->_legacySystemID || [_legacySystemID isEqualToString:other->_legacySystemID]) &&
    (_iconImagesByScale == other->_iconImagesByScale ||
     [_iconImagesByScale isEqualToDictionary:other->_iconImagesByScale]) &&
    (_thumbnailImagesByScale == other->_thumbnailImagesByScale ||
     [_thumbnailImagesByScale isEqualToDictionary:other->_thumbnailImagesByScale]);
}

#pragma mark - Serialization

NS_INLINE NSString *nonNilString(NSString *string)
{
  return string ?: @"";
}

- (NSDictionary<NSString *, id> *)dictionaryRepresentation
{
  NSMutableDictionary *rep = [NSMutableDictionary dictionary];
  rep[DESystemFileModelNameKey] = nonNilString(self.name);
  rep[DESystemFileModelAuthorKey] = nonNilString(self.author);
  rep[DESystemFileModelDescriptionKey] = nonNilString(self.detailedDescription);
  rep[DESystemFileModelVersionKey] = nonNilString([self.semanticVersion toString]);
  rep[DESystemFileModelSystemKey] = nonNilString(self.systemID);
  if (NSString *const legacySystemID = self.legacySystemID; legacySystemID.length) {
    rep[DESystemFileModelLegacySystemIDKey] = self.legacySystemID;
  }
  rep[DESystemFileModelIconKey] = [_iconImagesByScale mapObjects:^id(NSString *scaleName, id obj, BOOL *stop) {
    return [self iconImageFileNameForScaleKey:scaleName];
  }];
  rep[DESystemFileModelThumbnailKey] =
    [_thumbnailImagesByScale mapObjects:^id(NSString *scaleName, id obj, BOOL *stop) {
      return [self thumbnailImageFileNameForScaleKey:scaleName];
    }];
  return rep;
}

#pragma mark - Mutations

- (instancetype)modelWithName:(NSString *)name
{
  return [self.class newWithName:name
             detailedDescription:self.detailedDescription
                          author:self.author
                 semanticVersion:self.semanticVersion
                        systemID:self.systemID
                  legacySystemID:self.legacySystemID
                     packageName:self.packageName
                          colors:self.colors
                      textStyles:self.textStyles
               iconImagesByScale:self.iconImagesByScale
          thumbnailImagesByScale:self.thumbnailImagesByScale];
}

- (instancetype)modelWithDescription:(NSString *)description
{
  return [self.class newWithName:self.name
             detailedDescription:description
                          author:self.author
                 semanticVersion:self.semanticVersion
                        systemID:self.systemID
                  legacySystemID:self.legacySystemID
                     packageName:self.packageName
                          colors:self.colors
                      textStyles:self.textStyles
               iconImagesByScale:self.iconImagesByScale
          thumbnailImagesByScale:self.thumbnailImagesByScale];
}

- (instancetype)modelWithAuthor:(NSString *)author
{
  return [self.class newWithName:self.name
             detailedDescription:self.detailedDescription
                          author:author
                 semanticVersion:self.semanticVersion
                        systemID:self.systemID
                  legacySystemID:self.legacySystemID
                     packageName:self.packageName
                          colors:self.colors
                      textStyles:self.textStyles
               iconImagesByScale:self.iconImagesByScale
          thumbnailImagesByScale:self.thumbnailImagesByScale];
}

- (instancetype)modelWithVersion:(NSString *)version
{
  NSError *versionError;
  DESystemSemanticVersionModel *semanticVersion = [DESystemSemanticVersionModel fromVersionString:version
                                                                                           strict:NO
                                                                                        withError:&versionError];
  if (!semanticVersion) {
    DEReportMustFix(@"Unable to get version from string, so not updating model. (error: %@)", versionError);
    return self;
  }

  return [self.class newWithName:self.name
             detailedDescription:self.detailedDescription
                          author:self.author
                 semanticVersion:semanticVersion
                        systemID:self.systemID
                  legacySystemID:self.legacySystemID
                     packageName:self.packageName
                          colors:self.colors
                      textStyles:self.textStyles
               iconImagesByScale:self.iconImagesByScale
          thumbnailImagesByScale:self.thumbnailImagesByScale];
}

- (instancetype)modelWithSystemID:(NSString *)systemID
{
  return [self.class newWithName:self.name
             detailedDescription:self.detailedDescription
                          author:self.author
                 semanticVersion:self.semanticVersion
                        systemID:systemID
                  legacySystemID:self.legacySystemID
                     packageName:self.packageName
                          colors:self.colors
                      textStyles:self.textStyles
               iconImagesByScale:self.iconImagesByScale
          thumbnailImagesByScale:self.thumbnailImagesByScale];
}

- (instancetype)modelWithLegacySystemID:(nullable NSString *)legacySystemID
{
  return [self.class newWithName:self.name
             detailedDescription:self.detailedDescription
                          author:self.author
                 semanticVersion:self.semanticVersion
                        systemID:self.systemID
                  legacySystemID:legacySystemID
                     packageName:self.packageName
                          colors:self.colors
                      textStyles:self.textStyles
               iconImagesByScale:self.iconImagesByScale
          thumbnailImagesByScale:self.thumbnailImagesByScale];
}

- (instancetype)modelWithIconsByScale:(NSDictionary *)iconsByScale
{
  return [self.class newWithName:self.name
             detailedDescription:self.detailedDescription
                          author:self.author
                 semanticVersion:self.semanticVersion
                        systemID:self.systemID
                  legacySystemID:self.legacySystemID
                     packageName:self.packageName
                          colors:self.colors
                      textStyles:self.textStyles
               iconImagesByScale:iconsByScale
          thumbnailImagesByScale:self.thumbnailImagesByScale];
}

- (instancetype)modelWithThumbnailsByScale:(NSDictionary<NSString *, NSImage *> *)thumbnailsByScale
{
  return [self.class newWithName:self.name
             detailedDescription:self.detailedDescription
                          author:self.author
                 semanticVersion:self.semanticVersion
                        systemID:self.systemID
                  legacySystemID:self.legacySystemID
                     packageName:self.packageName
                          colors:self.colors
                      textStyles:self.textStyles
               iconImagesByScale:self.iconImagesByScale
          thumbnailImagesByScale:thumbnailsByScale];
}

- (NSComparisonResult)compareSystemInfoVersion:(DESystemInfoModel *)model
{
  return [self.semanticVersion compare:model.semanticVersion];
}

@end

NS_ASSUME_NONNULL_END
