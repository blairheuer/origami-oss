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

#import "DEFakeKeyboardView.h"

#import <DEDevice/DEDeviceInfo.h>
#import <DEReportObjC/DEReportObjC.h>

#import "DEFakeKeyboardImageLoader.h"
#import "DESoftKeyboardDeviceType.h"
#import "DESoftKeyboardProps+Creation.h"

NS_ASSUME_NONNULL_BEGIN

@class DEFakeKeyboardImageLoader;
@class DESoftKeyboardProps;

@implementation DEFakeKeyboardView

static DEView *_Nullable _emojiBarView(DESoftKeyboardProps *props,
                                       NSImage *emojiBarImage,
                                       NSImage *coverImage,
                                       const CGFloat yPos)
{
  DEView *emojiBarContainer =
    [[DEView alloc] initWithFrame:NSMakeRect(0, yPos, emojiBarImage.size.width, emojiBarImage.size.height)];
  NSImageView *emojiBar = [NSImageView imageViewWithImage:emojiBarImage];
  emojiBar.frame = NSMakeRect(0, 0, emojiBarImage.size.width, emojiBarImage.size.height);
  [emojiBarContainer addSubview:emojiBar];

  // We use the coverImage to hide the emoji, the dictation icon or both.
  const bool needsToHideBoth =
    ([props.subtype isEqualToString:@"phone"] || [props.subtype isEqualToString:@"ascii_and_number"] ||
     [props.subtype isEqualToString:@"decimal"]);
  const bool needsToHideDict =
    needsToHideBoth || ([props.subtype isEqualToString:@"email"] || [props.subtype isEqualToString:@"url"]);
  const bool needsToHideEmoji =
    needsToHideBoth || ([props.subtype isEqualToString:@"ascii"] || [props.subtype isEqualToString:@"number"]);

  const CGFloat hideWidth = floor(emojiBarImage.size.width / 2.);

  if (needsToHideEmoji) {
    NSImageView *hideEmoji = [NSImageView imageViewWithImage:coverImage];
    [hideEmoji setImageScaling:NSImageScaleAxesIndependently];
    hideEmoji.frame = NSMakeRect(0, 0, hideWidth, emojiBarImage.size.height);
    [emojiBarContainer addSubview:hideEmoji];
  }

  if (needsToHideDict) {
    NSImageView *hideDict = [NSImageView imageViewWithImage:coverImage];
    [hideDict setImageScaling:NSImageScaleAxesIndependently];
    hideDict.frame = NSMakeRect(hideWidth, 0, hideWidth, emojiBarImage.size.height);
    [emojiBarContainer addSubview:hideDict];
  }

  return emojiBarContainer;
}

static DEFakeKeyboardView *
_createiOSKeyboard(DESoftKeyboardProps *props, DEFakeKeyboardImageLoader *imageLoader, const BOOL spellcheckEnabled)
{
  DEFakeKeyboardView *kbView = nil;

  auto baseImage = imageLoader.baseImage;
  auto variantImage = imageLoader.variantImage;
  auto emojiBarImage = imageLoader.emojiBarImage;
  const CGFloat emojiBarHeight = emojiBarImage ? emojiBarImage.size.height : 0.;
  CGFloat emojiYPos = 0;

  if ([props.type isEqualToString:@"qwerty"]) {
    // We really expect images for both of these here, so if one is missing, just return a nil view.
    if (baseImage == nil || variantImage == nil) {
      return kbView;
    }

    NSImageView *baseView = [NSImageView imageViewWithImage:baseImage];
    NSImageView *variantView = [NSImageView imageViewWithImage:variantImage];

    const auto spellcheckBoxSize = spellcheckEnabled ? props.spellcheckBoxHeight : 0.;

    kbView = [[DEFakeKeyboardView alloc]
      initWithFrame:NSMakeRect(0,
                               0,
                               baseImage.size.width,
                               baseImage.size.height + variantImage.size.height + spellcheckBoxSize + emojiBarHeight)];
    if (spellcheckEnabled) {
      NSImageView *spellBox = [NSImageView imageViewWithImage:imageLoader.spellBoxImage];
      [spellBox setImageScaling:NSImageScaleAxesIndependently];
      spellBox.frame = NSMakeRect(0, 0, baseImage.size.width, spellcheckBoxSize);
      [kbView addSubview:spellBox];
    }

    baseView.frame = NSMakeRect(0, spellcheckBoxSize, baseImage.size.width, baseImage.size.height);
    [kbView addSubview:baseView];

    variantView.frame =
      NSMakeRect(0, spellcheckBoxSize + baseImage.size.height, variantImage.size.width, variantImage.size.height);
    [kbView addSubview:variantView];

    emojiYPos = spellcheckBoxSize + baseImage.size.height + variantImage.size.height;
  } else if ([props.type isEqualToString:@"number"]) {
    if (baseImage == nil) {
      return nil;
    }

    NSImageView *baseView = [NSImageView imageViewWithImage:baseImage];
    baseView.frame = NSMakeRect(0, 0, baseImage.size.width, baseImage.size.height);
    kbView = [[DEFakeKeyboardView alloc] initWithFrame:NSMakeRect(0, 0, baseImage.size.width, baseImage.size.height)];
    [kbView addSubview:baseView];
    emojiYPos = baseImage.size.height;
  } else if ([props.type isEqualToString:@"phone"]) {
    if (baseImage == nil) {
      return nil;
    }

    NSImageView *baseView = [NSImageView imageViewWithImage:baseImage];
    NSImageView *variantView;

    if (variantImage) {
      variantView = [NSImageView imageViewWithImage:variantImage];
    } else {
      variantView = [[NSImageView alloc] initWithFrame:NSZeroRect];
    }

    kbView = [[DEFakeKeyboardView alloc]
      initWithFrame:NSMakeRect(0, 0, baseImage.size.width, baseImage.size.height + emojiBarHeight)];
    baseView.frame = NSMakeRect(0, 0, baseImage.size.width, baseImage.size.height);
    [kbView addSubview:baseView];
    variantView.frame = NSMakeRect(
      0, baseImage.size.height - variantImage.size.height, variantImage.size.width, variantImage.size.height);
    [kbView addSubview:variantView];
    emojiYPos = baseImage.size.height;
  }

  if (emojiBarImage) {
    auto emojiBar = _emojiBarView(props, emojiBarImage, imageLoader.spellBoxImage, emojiYPos);
    [kbView addSubview:emojiBar];
  }

  return kbView;
}

static CGFloat _factorFromImage(const CGFloat startingWidth, NSImage *baseImage, DEDeviceInfo *device)
{
  const CGFloat imageWidth = baseImage.size.width;
  CGFloat factor = 1.0;
  CGFloat currentWidth = startingWidth;
  if (diamond::engine::deviceOrientationIsLandscape(device.deviceOrientation)) {
    currentWidth -= 48;
  }

  if (currentWidth < imageWidth) {
    factor = currentWidth / imageWidth;
  } else if (diamond::math::FloatIsZero(fmod(imageWidth, currentWidth))) {
    factor = imageWidth / currentWidth;
  }

  return factor;
}

static NSRect
_frameForKeyboard(const CGFloat currentWidth, const CGFloat factor, NSImage *baseImage, NSImage *_Nullable variantImage)
{
  return NSMakeRect(0, 0, currentWidth, (baseImage.size.height + variantImage.size.height) * factor);
}

static NSRect
_frameForBaseView(const CGFloat currentWidth, const CGFloat factor, NSImage *baseImage, DEDeviceInfo *device)
{
  // landscape align to left or right.
  // otherwise align center
  if (device.deviceOrientation == diamond::engine::DeviceOrientation::DeviceLandscapeLeft) {
    return NSMakeRect(0, 0, baseImage.size.width * factor, baseImage.size.height * factor);
  } else if (device.deviceOrientation == diamond::engine::DeviceOrientation::DeviceLandscapeRight) {
    return NSMakeRect(
      currentWidth - baseImage.size.width * factor, 0, baseImage.size.width * factor, baseImage.size.height * factor);
  } else {
    return NSMakeRect((currentWidth - baseImage.size.width * factor) / 2.0,
                      0,
                      baseImage.size.width * factor,
                      baseImage.size.height * factor);
  }
}

static NSRect _frameForVariantView(const CGFloat currentWidth,
                                   const CGFloat factor,
                                   const CGRect baseViewFrame,
                                   NSImage *variantImage,
                                   DEDeviceInfo *device)
{
  // landscape align to left or right.
  // otherwise align center
  if (device.deviceOrientation == diamond::engine::DeviceOrientation::DeviceLandscapeLeft) {
    return NSMakeRect(
      0, baseViewFrame.size.height, variantImage.size.width * factor, variantImage.size.height * factor);
  } else if (device.deviceOrientation == diamond::engine::DeviceOrientation::DeviceLandscapeRight) {
    return NSMakeRect(currentWidth - variantImage.size.width * factor,
                      baseViewFrame.size.height,
                      variantImage.size.width * factor,
                      variantImage.size.height * factor);
  } else {
    return NSMakeRect((currentWidth - variantImage.size.width * factor) / 2.0,
                      baseViewFrame.size.height,
                      variantImage.size.width * factor,
                      variantImage.size.height * factor);
  }
}

static DEFakeKeyboardView *
_createAndroidKeyboard(DESoftKeyboardProps *props, DEFakeKeyboardImageLoader *imageLoader, DEDeviceInfo *deviceInfo)
{
  const CGFloat currentWidth = deviceInfo.screenSize.width;
  CGFloat factor = 1.0;

  DEFakeKeyboardView *kbView = [[DEFakeKeyboardView alloc] initWithFrame:NSZeroRect];
  kbView.backgroundColor = [NSColor colorWithWhite:.94 alpha:1.0];
  if ([props.type isEqualToString:@"qwerty"]) {
    auto baseImage = imageLoader.baseImage;
    auto variantImage = imageLoader.variantImage;

    // We really expect images for both of these here, so if one is missing, just return a nil view.
    if (baseImage == nil || variantImage == nil) {
      return nil;
    }

    NSImageView *baseView = [NSImageView imageViewWithImage:baseImage];
    NSImageView *variantView = [NSImageView imageViewWithImage:variantImage];

    factor = _factorFromImage(currentWidth, baseImage, deviceInfo);

    kbView.frame = _frameForKeyboard(currentWidth, factor, baseImage, variantImage);
    baseView.frame = _frameForBaseView(currentWidth, factor, baseImage, deviceInfo);
    [kbView addSubview:baseView];
    variantView.frame = _frameForVariantView(currentWidth, factor, baseView.frame, variantImage, deviceInfo);
    [kbView addSubview:variantView];
  } else if ([props.type isEqualToString:@"number"] || [props.type isEqualToString:@"phone"]) {
    auto baseImage = imageLoader.baseImage;
    if (baseImage == nil) {
      return nil;
    }

    NSImageView *baseView = [NSImageView imageViewWithImage:baseImage];
    factor = _factorFromImage(currentWidth, baseImage, deviceInfo);
    kbView.frame = _frameForKeyboard(currentWidth, factor, baseImage, nil);

    baseView.frame = _frameForBaseView(currentWidth, factor, baseImage, deviceInfo);
    [kbView addSubview:baseView];
  }

  return kbView;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  return [super initWithFrame:frame];
}

- (nullable instancetype)initWithKeyboardProps:(DESoftKeyboardProps *)props
                                    deviceInfo:(DEDeviceInfo *)deviceInfo
                             spellcheckEnabled:(BOOL)spellcheckEnabled
{
  auto imageLoader = [[DEFakeKeyboardImageLoader alloc] initWithSoftKeyboardProps:props];

  switch (props.deviceType) {
    case DESoftKeyboardDeviceTypeIPhone:
    case DESoftKeyboardDeviceTypeIPad:
      self = _createiOSKeyboard(props, imageLoader, spellcheckEnabled);
      break;
    case DESoftKeyboardDeviceTypeAndroidPhone:
    case DESoftKeyboardDeviceTypeAndroidTablet:
      self = _createAndroidKeyboard(props, imageLoader, deviceInfo);
      break;
    case DESoftKeyboardDeviceTypeUnsupported:
      self = nil;
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DESoftKeyboardDeviceType, props.deviceType);
  }

  return self;
}

@end

NS_ASSUME_NONNULL_END
