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

#ifndef DE_DEContainerGuide_h
#define DE_DEContainerGuide_h

#import <Foundation/Foundation.h>

#import <DEDevice/DEDeviceInfo.h>
#import <Utils/DDefines.h>

typedef NS_ENUM(NSInteger, DEContainerGuideType) {
  kDEContainerGuideTypeUnknown,
  kDEContainerGuideTypePhone,
  kDEContainerGuideTypeTablet,
  kDEContainerGuideTypeWatch,
  kDEContainerGuideTypeTv,
  kDEContainerGuideTypeComputer,
  kDEContainerGuideTypeComponent,
};

inline DEContainerGuideType deviceGuideType(NSString *strType)
{
  NSString *type = [strType lowercaseString];
  if ([type isEqualToString:@"phone"]) {
    return kDEContainerGuideTypePhone;
  } else if ([type isEqualToString:@"watch"]) {
    return kDEContainerGuideTypeWatch;
  } else if ([type isEqualToString:@"tablet"]) {
    return kDEContainerGuideTypeTablet;
  } else if ([type isEqualToString:@"tv"]) {
    return kDEContainerGuideTypeTv;
  } else if ([type isEqualToString:@"computer"]) {
    return kDEContainerGuideTypeComputer;
  }
  return kDEContainerGuideTypeUnknown;
}

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEContainerGuide : NSObject
@property (nullable, nonatomic, copy) NSString *name;
@property (nonatomic, assign) CGSize size;
@property (nonatomic, assign) DEContainerGuideType type;

D_INIT_AND_NEW_UNAVAILABLE

+ (nullable instancetype)containerGuideFromDevice:(DEDeviceInfo *)deviceInfo;
+ (nullable instancetype)containerGuide:(nullable NSString *)name size:(CGSize)size withType:(DEContainerGuideType)type;

NS_ASSUME_NONNULL_END

@end

#endif // DE_DEContainerGuide_h
