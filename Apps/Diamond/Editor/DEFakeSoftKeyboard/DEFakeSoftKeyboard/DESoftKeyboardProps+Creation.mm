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

#import "DESoftKeyboardProps+Creation.h"

#import <DEDevice/DEDeviceInfo.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EngineTypeAdapter/objc_interop.h>

#import "DESoftKeyboardDeviceType.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DESoftKeyboardProps (Creation)

static CGFloat _spellcheckBoxSize(const std::string &s, const diamond::engine::InterfaceOrientation orientation)
{
  struct _spellCheckStruct {
    CGFloat portrait = 0.;
    CGFloat landscape = 0.;
  };
  static const std::map<std::string, _spellCheckStruct> spellBoxMap = {
    {"iphone5", {.portrait = 38, .landscape = 38}},
    {"iphone6", {.portrait = 44, .landscape = 38}},
    {"iphone8+", {.portrait = 45, .landscape = 38}},
    {"iphone11pro", {.portrait = 45, .landscape = 38}},
    {"iphone11promax", {.portrait = 45, .landscape = 38}},
    {"iphone12", {.portrait = 45, .landscape = 38}},
    {"iphone12ProMax", {.portrait = 45, .landscape = 38}},
    {"iphone14pro", {.portrait = 45, .landscape = 38}},
    {"iphone14proMax", {.portrait = 45, .landscape = 38}},
  };

  const auto &info = spellBoxMap.find(s);
  if (info == spellBoxMap.end()) {
    return 0.;
  } else {
    if (orientation == diamond::engine::InterfaceOrientation::InterfacePortrait ||
        orientation == diamond::engine::InterfaceOrientation::InterfacePortraitUpsideDown) {
      return info->second.portrait;
    } else {
      return info->second.landscape;
    }
  }
}

static NSString *_iphoneKeyFromSize(const CGSize &size)
{
  static const std::map<std::string, CGSize> iOSKeys = {
    {"iphone8+", {414, 736}},
    {"iphone11promax", {414, 896}},
    {"iphone11pro", {375, 812}},
    {"iphone12", {390, 844}},
    {"iphone12ProMax", {428, 926}},
    {"iphone5", {320, 568}},
    {"iphone6", {375, 667}},
    {"iphone14pro", {393, 852}},
    {"iphone14proMax", {430, 932}},
  };

  for (auto const &[key, rect] : iOSKeys) {
    if (CGSizeEqualToSize(size, rect)) {
      return diamond::toNSString(key);
    }
  }

  return @"iphone11promax";
}

static NSString *_ipadKeyFromSize(const CGSize &size)
{
  static const std::map<std::string, CGSize> iOSKeys = {
    {"ipad11in", {834, 1194}},
    {"ipad13in", {1024, 1366}},
    {"ipad8thGen", {810, 1080}},
    {"ipadAir", {820, 1180}},
    {"ipadMini", {744, 1133}},
    {"ipad10in", {768, 1024}},
  };

  for (auto const &[key, rect] : iOSKeys) {
    if (CGSizeEqualToSize(size, rect)) {
      return diamond::toNSString(key);
    }
  }

  return @"ipad10in";
}

static NSString *_stringTypeFromKeyboardEnum(const diamond::engine::KeyboardType type)
{
  switch (type) {
    case diamond::engine::KeyboardType::Default:
    case diamond::engine::KeyboardType::ASCIICapable:
    case diamond::engine::KeyboardType::URL:
    case diamond::engine::KeyboardType::EmailAddress:
    case diamond::engine::KeyboardType::Twitter:
    case diamond::engine::KeyboardType::WebSearch:
    case diamond::engine::KeyboardType::NamePhonePad:
      return @"qwerty";
    case diamond::engine::KeyboardType::NumbersAndPunctuation:
      return @"number";
    case diamond::engine::KeyboardType::NumberPad:
    case diamond::engine::KeyboardType::PhonePad:
    case diamond::engine::KeyboardType::ASCIICapableNumberPad:
    case diamond::engine::KeyboardType::DecimalPad:
      return @"phone";
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(diamond::engine::KeyboardType, type);
  }
}

static NSString *_stringSubTypeFromKeyboardEnumiOS(const diamond::engine::KeyboardType type)
{
  switch (type) {
    case diamond::engine::KeyboardType::Default:
      return @"default";
    case diamond::engine::KeyboardType::ASCIICapable:
      return @"ascii";
    case diamond::engine::KeyboardType::URL:
      return @"url";
    case diamond::engine::KeyboardType::EmailAddress:
      return @"email";
    case diamond::engine::KeyboardType::Twitter:
      return @"twitter";
    case diamond::engine::KeyboardType::WebSearch:
      return @"web";
    case diamond::engine::KeyboardType::NamePhonePad:
      return @"default";
    case diamond::engine::KeyboardType::NumbersAndPunctuation:
      return @"number";
    case diamond::engine::KeyboardType::NumberPad:
      return @"ascii_and_number";
    case diamond::engine::KeyboardType::PhonePad:
      return @"phone";
    case diamond::engine::KeyboardType::ASCIICapableNumberPad:
      return @"ascii_and_number";
    case diamond::engine::KeyboardType::DecimalPad:
      return @"decimal";
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(diamond::engine::KeyboardType, type);
  }
}

static NSString *_stringSubTypeFromKeyboardEnumAndroid(const diamond::engine::KeyboardType type)
{
  switch (type) {
    case diamond::engine::KeyboardType::Default:
    case diamond::engine::KeyboardType::ASCIICapable:
    case diamond::engine::KeyboardType::Twitter:
    case diamond::engine::KeyboardType::NamePhonePad:
    case diamond::engine::KeyboardType::ASCIICapableNumberPad:
      return @"default";
    case diamond::engine::KeyboardType::URL:
    case diamond::engine::KeyboardType::WebSearch:
      return @"url";
    case diamond::engine::KeyboardType::EmailAddress:
      return @"email";
    case diamond::engine::KeyboardType::NumbersAndPunctuation:
    case diamond::engine::KeyboardType::NumberPad:
    case diamond::engine::KeyboardType::DecimalPad:
      return @"number";
    case diamond::engine::KeyboardType::PhonePad:
      return @"phone";
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(diamond::engine::KeyboardType, type);
  }
}

static NSString *_keyboardColor(const diamond::engine::KeyboardTheme theme,
                                const diamond::engine::DeviceAppearance appearance)
{
  switch (theme) {
    case diamond::engine::KeyboardTheme::Default:
      if (diamond::engine::DeviceAppearance::Dark == appearance) {
        return @"dark";
      }
      return @"light";
    case diamond::engine::KeyboardTheme::Light:
      return @"light";
    case diamond::engine::KeyboardTheme::Dark:
      return @"dark";
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(diamond::engine::KeyboardTheme, theme);
  }
}

static NSString *_orientationString(const diamond::engine::InterfaceOrientation orientation)
{
  switch (orientation) {
    case diamond::engine::InterfaceOrientation::InterfaceLandscapeLeft:
    case diamond::engine::InterfaceOrientation::InterfaceLandscapeRight:
      return @"landscape";
    case diamond::engine::InterfaceOrientation::InterfacePortrait:
    case diamond::engine::InterfaceOrientation::InterfacePortraitUpsideDown:
      return @"portrait";
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(diamond::engine::InterfaceOrientation, orientation);
  }
}

static NSString *_Nullable _androidExactKeyFromSize(const CGSize &size)
{
  static std::map<std::string, CGSize> AndroidKeys = {
    {"Nexus9", {1536, 2048}},
    {"Nexus5-3x", {1080, 1920}},
    {"GooglePixelXL4", {1440, 3040}},
    {"GooglePixelXL3", {1440, 2960}},
    {"GooglePixel4", {1080, 2280}},
    {"GooglePixel3", {1080, 2160}},
    {"GalaxyNote5", {720, 1280}},
  };

  for (auto const &[key, rect] : AndroidKeys) {
    if (CGSizeEqualToSize(size, rect)) {
      return diamond::toNSString(key);
    }
  }

  return nil;
}

static NSString *_Nullable _androidKeyFromDevice(DEDeviceInfo *device,
                                                 const diamond::engine::InterfaceOrientation orientation)
{
  // First find the keyboard that matches exactly the device size, we need to use the 'real' pixels and not points for this.
  const CGSize deviceSizeInPixels = {device.screenScale * device.defaultScreenSize.width,
                                     device.screenScale * device.defaultScreenSize.height};
  NSString *key = _androidExactKeyFromSize(deviceSizeInPixels);

  // The portrait mode for Pixel 3 & 4 phones is the same so we reuse the resources.
  if (([key isEqualToString:@"GooglePixelXL4"] || [key isEqualToString:@"GooglePixel4"]) &&
      !diamond::engine::interfaceOrientationIsLandscape(orientation)) {
    if ([key isEqualToString:@"GooglePixelXL4"]) {
      return @"GooglePixelXL3";
    } else {
      return @"GooglePixel3";
    }
  } else if (key != nil) {
    return key;
  }

  const CGFloat softNavBarHeight = 48;
  // At this point we need to find out the best keyboard match based on the width.
  static std::map<CGFloat, std::string> AndroidWidths = {
    {1080, "GooglePixel3"},
    {2028 + softNavBarHeight, "GooglePixel3"},
    {1977 + softNavBarHeight, "GooglePixel4"},
    {720, "GalaxyNote5"},
    {1184 + softNavBarHeight, "GalaxyNote5"},
    {1776 + softNavBarHeight, "Nexus5-3x"},
    {1536, "Nexus9"},
    {2048 + softNavBarHeight, "Nexus9"},
    {1440, "GooglePixelXL3"},
    {2621 + softNavBarHeight, "GooglePixelXL3"},
    {2701 + softNavBarHeight, "GooglePixelXL4"},
  };

  const CGFloat currentWidth = device.screenScale * device.screenSize.width;

  // Try to find the best match based on:
  // 1) exactly the same width.
  // 2) an exact multiple of currrent width.
  // 3) whatever is the closest but not greater than.
  CGFloat difference = CGFLOAT_MAX;
  std::string tmpKey = "GalaxyNote5";
  for (auto const &[width, candidateKey] : AndroidWidths) {
    if (diamond::math::FloatsEqual(width, currentWidth)) {
      return diamond::toNSString(candidateKey);
    }

    if (diamond::math::FloatIsZero(fmod(width, currentWidth))) {
      return diamond::toNSString(candidateKey);
    }

    const CGFloat tmpDiff = currentWidth - width;
    if (tmpDiff > 0 && tmpDiff < difference) {
      difference = tmpDiff;
      tmpKey = candidateKey;
    }
  }

  // if everything else fails...
  return diamond::toNSString(tmpKey);
}

+ (instancetype)createSoftKeyboardPropsFromDevice:(DEDeviceInfo *)device
                                currentAppearance:(const diamond::engine::DeviceAppearance)appearance
                             interfaceOrientation:(const diamond::engine::InterfaceOrientation)interfaceOrientation
                                     keyboardType:(const diamond::engine::KeyboardType)keyboardType
                                            theme:(const diamond::engine::KeyboardTheme)theme
{
  DESoftKeyboardDeviceType deviceType = DESoftKeyboardDeviceTypeUnsupported;
  NSString *key = @"unsupported";
  BOOL isAndroidDevice = NO;
  if (device.platform && [device.platform caseInsensitiveCompare:@"iOS"] == NSOrderedSame) {
    if (device.type && [device.type caseInsensitiveCompare:@"phone"] == NSOrderedSame) {
      deviceType = DESoftKeyboardDeviceTypeIPhone;
      key = _iphoneKeyFromSize(device.defaultScreenSize);
    } else if (device.type && [device.type caseInsensitiveCompare:@"tablet"] == NSOrderedSame) {
      deviceType = DESoftKeyboardDeviceTypeIPad;
      key = _ipadKeyFromSize(device.defaultScreenSize);
    }
  } else if (device.platform && [device.platform caseInsensitiveCompare:@"Android"] == NSOrderedSame) {
    if (device.type && [device.type caseInsensitiveCompare:@"phone"] == NSOrderedSame) {
      deviceType = DESoftKeyboardDeviceTypeAndroidPhone;
    } else if (device.type && [device.type caseInsensitiveCompare:@"tablet"] == NSOrderedSame) {
      deviceType = DESoftKeyboardDeviceTypeAndroidTablet;
    }
    key = _androidKeyFromDevice(device, interfaceOrientation);
    isAndroidDevice = YES;
  }

  return [[DESoftKeyboardProps alloc] initWithKey:key
                                             type:_stringTypeFromKeyboardEnum(keyboardType)
                                          subtype:isAndroidDevice ? _stringSubTypeFromKeyboardEnumAndroid(keyboardType)
                                                                  : _stringSubTypeFromKeyboardEnumiOS(keyboardType)
                                      orientation:_orientationString(interfaceOrientation)
                                            theme:_keyboardColor(theme, appearance)
                              spellcheckBoxHeight:_spellcheckBoxSize(diamond::fromNSString(key), interfaceOrientation)
                                       deviceType:deviceType];
}

@end

NS_ASSUME_NONNULL_END
