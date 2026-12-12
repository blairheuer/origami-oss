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

#pragma once

#include <array>

#import <TargetConditionals.h>

#import <CoreGraphics/CoreGraphics.h>
#if TARGET_OS_IPHONE
#import <Foundation/Foundation.h>
#import <ImageIO/ImageIO.h>
#import <MobileCoreServices/MobileCoreServices.h>
#else
#import <Cocoa/Cocoa.h>
#endif

NS_ASSUME_NONNULL_BEGIN

namespace diamond::cgImage {
CF_RETURNS_RETAINED
CG_EXTERN
CGImageRef __nullable createWithDataOutputSize(NSData *data, NSString *_Nullable type, CGSize *outSize);

CF_RETURNS_RETAINED
CG_EXTERN
CGImageRef __nonnull decodeWithOrientation(CGImageRef image, CGImagePropertyOrientation orientation);

/// Generates a red placeholder image with the size/scale of the expected image resource.
CF_RETURNS_RETAINED
CG_EXTERN
CGImageRef createPlaceholderForBrokenImage(const CGSize size, const CGFloat scale);

CF_RETURNS_RETAINED
CG_EXTERN
CGImageRef createSolidColorImage(const CGSize size, const CGFloat scale, const std::array<CGFloat, 4> rgbColor);

CGImagePropertyOrientation getEXIFOrientationFromDataProvider(CGDataProviderRef provider);
} // namespace diamond

NS_ASSUME_NONNULL_END
