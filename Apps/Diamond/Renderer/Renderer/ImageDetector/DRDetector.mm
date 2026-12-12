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

#import "DRDetector.h"

#import <CoreImage/CIContext.h>
#import <CoreImage/CIDetector.h>

#import <DEReportObjC/DEReportObjC.h>

NS_ASSUME_NONNULL_BEGIN

@interface DRDetector ()
@property (nonatomic, readonly, strong) CIContext *ciContext;
@end

@implementation DRDetector {
  CIContext *_ciContext;

  CIDetector *_lowAccuracyFaceDetector;
  CIDetector *_highAccuracyFaceDetector;

  CIDetector *_lowAccuracyQRDetector;
  CIDetector *_highAccuracyQRDetector;
}

- (CIContext *)ciContext
{
  if (!_ciContext) {
    _ciContext = [CIContext contextWithOptions:nil];
  }
  return _ciContext;
}

- (CIDetector *)faceDetectorWithQuality:(const diamond::engine::ImageDetectorQuality)quality
{
  switch (quality) {
    case diamond::engine::ImageDetectorQuality::LOW: {
      if (!_lowAccuracyFaceDetector) {
        NSDictionary *detectorOptions = @{
          CIDetectorAccuracy : CIDetectorAccuracyLow,
        };

        _lowAccuracyFaceDetector = [CIDetector detectorOfType:CIDetectorTypeFace
                                                      context:self.ciContext
                                                      options:detectorOptions];
      }
      return _lowAccuracyFaceDetector;
    }
    case diamond::engine::ImageDetectorQuality::HIGH: {
      if (!_highAccuracyFaceDetector) {
        NSDictionary *detectorOptions = @{
          CIDetectorAccuracy : CIDetectorAccuracyHigh,
          CIDetectorTracking : @YES,
        };

        _highAccuracyFaceDetector = [CIDetector detectorOfType:CIDetectorTypeFace
                                                       context:self.ciContext
                                                       options:detectorOptions];
      }
      return _highAccuracyFaceDetector;
    }
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(diamond::engine::ImageDetectorQuality, quality);
  }
}

- (CIDetector *)qrCodeDetectorWithQuality:(const diamond::engine::ImageDetectorQuality)quality
{
  switch (quality) {
    case diamond::engine::ImageDetectorQuality::LOW: {
      if (!_lowAccuracyQRDetector) {
        NSDictionary *detectorOptions = @{
          CIDetectorAccuracy : CIDetectorAccuracyLow,
        };

        _lowAccuracyQRDetector = [CIDetector detectorOfType:CIDetectorTypeQRCode
                                                    context:self.ciContext
                                                    options:detectorOptions];
      }
      return _lowAccuracyQRDetector;
    }
    case diamond::engine::ImageDetectorQuality::HIGH: {
      if (!_highAccuracyQRDetector) {
        NSDictionary *detectorOptions = @{
          CIDetectorAccuracy : CIDetectorAccuracyHigh,
        };

        _highAccuracyQRDetector = [CIDetector detectorOfType:CIDetectorTypeQRCode
                                                     context:self.ciContext
                                                     options:detectorOptions];
      }
      return _highAccuracyQRDetector;
    }
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(diamond::engine::ImageDetectorQuality, quality);
  }
}

- (nullable CIDetector *)detectorWithType:(const diamond::engine::ImageDetectorType)detectorType
                               andQuality:(const diamond::engine::ImageDetectorQuality)quality
{
  switch (detectorType) {
    case diamond::engine::ImageDetectorType::FACE:
      return [self faceDetectorWithQuality:quality];
    case diamond::engine::ImageDetectorType::QRCODE:
      return [self qrCodeDetectorWithQuality:quality];
    case diamond::engine::ImageDetectorType::SALIENCY:
    case diamond::engine::ImageDetectorType::OBJECT:
    case diamond::engine::ImageDetectorType::HAND:
    case diamond::engine::ImageDetectorType::NONE:
    case diamond::engine::ImageDetectorType::ANY:
      return nil;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(diamond::engine::ImageDetectorType, detectorType);
  }
}

- (NSArray<CIFaceFeature *> *)detectFaces:(CIImage *)image
                              withQuality:(const diamond::engine::ImageDetectorQuality)quality
{
  auto detector = [self detectorWithType:diamond::engine::ImageDetectorType::FACE andQuality:quality];
  return static_cast<NSArray<CIFaceFeature *> *>([detector featuresInImage:image]);
}

- (NSArray<CIQRCodeFeature *> *)detectQRCodes:(CIImage *)image
                                  withQuality:(const diamond::engine::ImageDetectorQuality)quality
{
  auto detector = [self detectorWithType:diamond::engine::ImageDetectorType::QRCODE andQuality:quality];
  return static_cast<NSArray<CIQRCodeFeature *> *>([detector featuresInImage:image]);
}

@end

NS_ASSUME_NONNULL_END
