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

#import "FBAHDeviceInfo.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation FBAHDeviceInfo

- (instancetype)initWithName:(nullable NSString *)name
                  screenSize:(nullable NSArray<NSNumber *> *)screenSize
                 screenScale:(nullable NSNumber *)screenScale
               systemVersion:(nullable NSString *)systemVersion
                       model:(nullable NSString *)model
                   modelName:(nullable NSString *)modelName
                  apiVersion:(nullable NSNumber *)apiVersion
                        type:(NSNumber *)type
{
  DEReportMustFixIfNil(type, @"Expected `type` to be non-nil");

  self = [super init];
  if (self) {
    _name = [name copy];
    _screenSize = [screenSize copy];
    _screenScale = [screenScale copy];
    _systemVersion = [systemVersion copy];
    _model = [model copy];
    _modelName = [modelName copy];
    _apiVersion = [apiVersion copy];
    _type = [type copy];
  }
  return self;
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
  if (![object isKindOfClass:[FBAHDeviceInfo class]]) {
    return NO;
  }
  FBAHDeviceInfo *other = object;
  return DEModelObjectsEqual(_name, other->_name) && DEModelObjectsEqual(_screenSize, other->_screenSize) &&
    DEModelObjectsEqual(_screenScale, other->_screenScale) &&
    DEModelObjectsEqual(_systemVersion, other->_systemVersion) && DEModelObjectsEqual(_model, other->_model) &&
    DEModelObjectsEqual(_modelName, other->_modelName) && DEModelObjectsEqual(_apiVersion, other->_apiVersion) &&
    DEModelObjectsEqual(_type, other->_type);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _name.hash);
  hash = DEModelHashCombine(hash, _screenSize.hash);
  hash = DEModelHashCombine(hash, _screenScale.hash);
  hash = DEModelHashCombine(hash, _systemVersion.hash);
  hash = DEModelHashCombine(hash, _model.hash);
  hash = DEModelHashCombine(hash, _modelName.hash);
  hash = DEModelHashCombine(hash, _apiVersion.hash);
  return DEModelHashCombine(hash, _type.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t name: %@; \n\t screenSize: %@; \n\t screenScale: %@; \n\t systemVersion: %@; \n\t model: %@; \n\t modelName: %@; \n\t apiVersion: %@; \n\t type: %@; \n",
      [super description],
      _name,
      _screenSize,
      _screenScale,
      _systemVersion,
      _model,
      _modelName,
      _apiVersion,
      _type];
}

@end

NS_ASSUME_NONNULL_END
