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

#import <CoreImage/CoreImage.h>
#import <Foundation/Foundation.h>

#import <diamond/foundation/image_detector_request_generated.h>

NS_ASSUME_NONNULL_BEGIN

@class CIFaceFeature;
@class CIImage;
@class CIQRCodeFeature;

@interface DRDetector : NSObject

/// Returns an array of face features detected on the image.
/// @param image a CIImage you want to examine
/// @param quality it can use a low or high accuracy detector, the accuracy is directly related to the speed of the detection.
- (NSArray<CIFaceFeature *> *)detectFaces:(CIImage *)image
                              withQuality:(const diamond::engine::ImageDetectorQuality)quality;

/// Returns an array of QR code features detected on the image.
/// @param image a CIImage you want to examine
/// @param quality it can use a low or high accuracy detector, the accuracy is directly related to the speed of the detection.
- (NSArray<CIQRCodeFeature *> *)detectQRCodes:(CIImage *)image
                                  withQuality:(const diamond::engine::ImageDetectorQuality)quality;

@end

NS_ASSUME_NONNULL_END
