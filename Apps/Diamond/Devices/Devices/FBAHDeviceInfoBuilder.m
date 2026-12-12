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

#import "FBAHDeviceInfoBuilder.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Devices/FBAHDeviceInfo.h>

NS_ASSUME_NONNULL_BEGIN

@implementation FBAHDeviceInfoBuilder {
  NSString *_Nullable _name;
  NSArray<NSNumber *> *_Nullable _screenSize;
  NSNumber *_Nullable _screenScale;
  NSString *_Nullable _systemVersion;
  NSString *_Nullable _model;
  NSString *_Nullable _modelName;
  NSNumber *_Nullable _apiVersion;
  NSNumber *_type;
}

+ (instancetype)deviceInfoFromExistingDeviceInfo:(FBAHDeviceInfo *)existingDeviceInfo
{
  DEReportMustFixIfNil(existingDeviceInfo, @"Expected `existingDeviceInfo` to be non-nil");
  FBAHDeviceInfoBuilder *builder = [[FBAHDeviceInfoBuilder alloc] initWithType:existingDeviceInfo.type];
  builder->_name = [existingDeviceInfo.name copy];
  builder->_screenSize = [existingDeviceInfo.screenSize copy];
  builder->_screenScale = [existingDeviceInfo.screenScale copy];
  builder->_systemVersion = [existingDeviceInfo.systemVersion copy];
  builder->_model = [existingDeviceInfo.model copy];
  builder->_modelName = [existingDeviceInfo.modelName copy];
  builder->_apiVersion = [existingDeviceInfo.apiVersion copy];
  return builder;
}

- (instancetype)initWithType:(NSNumber *)type
{
  DEReportMustFixIfNil(type, @"Expected `type` to be non-nil");
  self = [super init];
  if (self) {
    _type = [type copy];
  }
  return self;
}

- (FBAHDeviceInfo *)build
{
  return [[FBAHDeviceInfo alloc] initWithName:_name
                                   screenSize:_screenSize
                                  screenScale:_screenScale
                                systemVersion:_systemVersion
                                        model:_model
                                    modelName:_modelName
                                   apiVersion:_apiVersion
                                         type:_type];
}

- (instancetype)withName:(nullable NSString *)name
{
  _name = [name copy];
  return self;
}

- (instancetype)withScreenSize:(nullable NSArray<NSNumber *> *)screenSize
{
  _screenSize = [screenSize copy];
  return self;
}

- (instancetype)withScreenScale:(nullable NSNumber *)screenScale
{
  _screenScale = [screenScale copy];
  return self;
}

- (instancetype)withSystemVersion:(nullable NSString *)systemVersion
{
  _systemVersion = [systemVersion copy];
  return self;
}

- (instancetype)withModel:(nullable NSString *)model
{
  _model = [model copy];
  return self;
}

- (instancetype)withModelName:(nullable NSString *)modelName
{
  _modelName = [modelName copy];
  return self;
}

- (instancetype)withApiVersion:(nullable NSNumber *)apiVersion
{
  _apiVersion = [apiVersion copy];
  return self;
}

- (instancetype)withType:(NSNumber *)type
{
  DEReportMustFixIfNil(type, @"Expected `type` to be non-nil");
  _type = [type copy];
  return self;
}

@end

NS_ASSUME_NONNULL_END
