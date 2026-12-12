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

#import "DESystemMakerModel.h"

#import <ComponentLibraryModel/DESystemInfoModel.h>
#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>
#import <Utils/NSArray+DAdditions.h>

#import "DESystemMakerComponentModel.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DESystemMakerModel

+ (instancetype)new
{
  DESystemMakerModel *model = [[self alloc] init];
  if (!model) {
    return nil;
  }

  model->_info = [DESystemInfoModel new];
  model->_makerDocumentURLs = @[];
  model->_components = @[];

  return model;
}

+ (instancetype)newWithSystemInfo:(DESystemInfoModel *)infoModel
                makerDocumentURLs:(nullable NSArray<NSURL *> *)makerDocumentURLs
                       components:(NSArray<DESystemMakerComponentModel *> *)components
                  typeKitFilename:(nullable NSString *)typeKitFilename
                          typeKit:(nullable NSDictionary<NSString *, id> *)typeKit
                 colorKitFilename:(nullable NSString *)colorKitFilename
                         colorKit:(nullable NSDictionary<NSString *, id> *)colorKit
{
  DEReportMustFixIfNil(infoModel, @"Expected `infoModel` to be non-nil");
  DEReportMustFixIfNil(components, @"Expected `components` to be non-nil");
  DESystemMakerModel *model = [[self alloc] init];
  if (!model) {
    return nil;
  }

  model->_info = [infoModel copy];
  model->_makerDocumentURLs = [makerDocumentURLs copy];
  model->_components = [components copy];
  model->_typeKitFilename = [typeKitFilename copy];
  model->_typeKit = [typeKit copy];
  model->_colorKitFilename = [colorKitFilename copy];
  model->_colorKit = [colorKit copy];

  return model;
}

- (id)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DESystemMakerModel class]]) {
    return NO;
  }
  DESystemMakerModel *other = object;
  return DEModelObjectsEqual(_info, other->_info) &&
    DEModelObjectsEqual(_makerDocumentURLs, other->_makerDocumentURLs) &&
    DEModelObjectsEqual(_components, other->_components) && DEModelObjectsEqual(_typeKit, other->_typeKit) &&
    DEModelObjectsEqual(_colorKit, other->_colorKit) &&
    DEModelObjectsEqual(_colorKitFilename, other->_colorKitFilename) &&
    DEModelObjectsEqual(_typeKitFilename, other->_typeKitFilename);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _info.hash);
  hash = DEModelHashCombine(hash, _makerDocumentURLs.hash);
  hash = DEModelHashCombine(hash, _components.hash);
  hash = DEModelHashCombine(hash, _typeKit.hash);
  hash = DEModelHashCombine(hash, _colorKit.hash);
  hash = DEModelHashCombine(hash, _colorKitFilename.hash);
  return DEModelHashCombine(hash, _typeKitFilename.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t info: %@; \n\t makerDocumentURLs: %@; \n\t components: %@; \n\t typeKit: %@; \n\t colorKit: %@; \n\t colorKitFilename: %@; \n\t typeKitFilename: %@; \n",
      [super description],
      _info,
      _makerDocumentURLs,
      _components,
      _typeKit,
      _colorKit,
      _colorKitFilename,
      _typeKitFilename];
}

- (NSUInteger)exportedComponentCount
{
  return [_components de_countObjectsPassingTest:^BOOL(DESystemMakerComponentModel *_Nonnull object) {
    return object.shouldBeExported;
  }];
}

#pragma mark - Mutations

- (instancetype)modelWithInfo:(DESystemInfoModel *)info
{
  return [self.class newWithSystemInfo:info
                     makerDocumentURLs:_makerDocumentURLs
                            components:_components
                       typeKitFilename:_typeKitFilename
                               typeKit:_typeKit
                      colorKitFilename:_colorKitFilename
                              colorKit:_colorKit];
}

- (instancetype)modelWithMakerDocumentURLs:(nullable NSArray<NSURL *> *)makerDocumentURLs
{
  return [self.class newWithSystemInfo:_info
                     makerDocumentURLs:makerDocumentURLs
                            components:_components
                       typeKitFilename:_typeKitFilename
                               typeKit:_typeKit
                      colorKitFilename:_colorKitFilename
                              colorKit:_colorKit];
}

- (instancetype)modelWithComponents:(NSArray<DESystemMakerComponentModel *> *)components
{
  return [self.class newWithSystemInfo:_info
                     makerDocumentURLs:_makerDocumentURLs
                            components:components
                       typeKitFilename:_typeKitFilename
                               typeKit:_typeKit
                      colorKitFilename:_colorKitFilename
                              colorKit:_colorKit];
}

- (instancetype)modelWithTypeKit:(nullable NSDictionary<NSString *, id> *)typeKit filename:(nullable NSString *)filename
{
  return [self.class newWithSystemInfo:_info
                     makerDocumentURLs:_makerDocumentURLs
                            components:_components
                       typeKitFilename:filename
                               typeKit:typeKit
                      colorKitFilename:_colorKitFilename
                              colorKit:_colorKit];
}

- (instancetype)modelWithColorKit:(nullable NSDictionary<NSString *, id> *)colorKit
                         filename:(nullable NSString *)filename
{
  return [self.class newWithSystemInfo:_info
                     makerDocumentURLs:_makerDocumentURLs
                            components:_components
                       typeKitFilename:_typeKitFilename
                               typeKit:_typeKit
                      colorKitFilename:filename
                              colorKit:colorKit];
}

@end

NS_ASSUME_NONNULL_END
