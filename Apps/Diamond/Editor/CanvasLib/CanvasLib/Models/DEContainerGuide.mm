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

#import "DEContainerGuide.h"

@implementation DEContainerGuide

- (nullable instancetype)initWithName:(nullable NSString *)name size:(CGSize)size andType:(DEContainerGuideType)type
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _name = name;
  _size = size;
  _type = type;

  return self;
}

+ (nullable instancetype)containerGuide:(nullable NSString *)name size:(CGSize)size withType:(DEContainerGuideType)type
{
  return [[self alloc] initWithName:name size:size andType:type];
}

+ (nullable instancetype)containerGuideFromDevice:(DEDeviceInfo *)deviceInfo
{
  return [[self alloc] initWithName:deviceInfo.displayName
                               size:deviceInfo.screenSize
                            andType:deviceGuideType(deviceInfo.type)];
}

@end
