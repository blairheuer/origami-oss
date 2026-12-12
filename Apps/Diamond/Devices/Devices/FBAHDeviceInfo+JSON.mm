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

#import <Devices/FBAHDeviceInfo+JSON.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <diamond/LiveSocket/FBAHConstant.h>

@implementation FBAHDeviceInfo (JSON)
using namespace diamond;
+ (FBAHDeviceInfo *)fromJSONDictionary:(NSDictionary<NSString *, id> *)json
{
  return [[FBAHDeviceInfo alloc] initWithName:json[toNSString(FBAHDeviceInfoNameKey)]
                                   screenSize:json[toNSString(FBAHDeviceInfoScreenSizeKey)]
                                  screenScale:json[toNSString(FBAHDeviceInfoScreenScaleKey)]
                                systemVersion:json[toNSString(FBAHDeviceInfoSystemVersionKey)]
                                        model:json[toNSString(FBAHDeviceInfoModelKey)]
                                    modelName:json[toNSString(FBAHDeviceInfoModelNameKey)]
                                   apiVersion:json[toNSString(FBAHDeviceInfoAPIVersionKey)]
                                         type:json[toNSString(FBAHDeviceInfoTypeKey)]];
}

- (NSDictionary<NSString *, id> *)dictionary
{
  NSMutableDictionary *result = [NSMutableDictionary new];
  if (self.name) {
    result[toNSString(FBAHDeviceInfoNameKey)] = self.name;
  }

  if (self.type != nil) {
    result[toNSString(FBAHDeviceInfoTypeKey)] = self.type;
  }

  if (self.systemVersion) {
    result[toNSString(FBAHDeviceInfoSystemVersionKey)] = self.systemVersion;
  }

  if (self.screenScale != nil) {
    result[toNSString(FBAHDeviceInfoScreenScaleKey)] = self.screenScale;
  }

  if (self.screenSize) {
    result[toNSString(FBAHDeviceInfoScreenSizeKey)] = self.screenSize;
  }

  if (self.model) {
    result[toNSString(FBAHDeviceInfoModelKey)] = self.model;
  }

  if (self.modelName) {
    result[toNSString(FBAHDeviceInfoModelNameKey)] = self.modelName;
  }

  if (self.apiVersion != nil) {
    result[toNSString(FBAHDeviceInfoAPIVersionKey)] = self.apiVersion;
  }

  return result;
}

@end
