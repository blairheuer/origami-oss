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

#import <map>
#import <vector>

#import <CoreImage/CoreImage.h>
#import <Foundation/Foundation.h>

#import <diamond/foundation/detected_feature.h>
#import <diamond/foundation/image_detector_request_generated.h>
#import <diamond/foundation/types.h>
#import <folly/container/F14Map.h>

NS_ASSUME_NONNULL_BEGIN

@class CIImage;

@protocol DRImageDetectorProtocol <NSObject>

/// Runs an image detection on an image.
/// @param image The image you want to examine.
/// @param layerPath The associated layer path for the image (content).
- (void)runDetectorOnImage:(CIImage *)image forLayerPath:(const diamond::engine::PatchIndexPath &)layerPath;

/// Asks if a particular layer id has any pending image detection request.
- (BOOL)needsImageDetectionForLayerPath:(const diamond::engine::PatchIndexPath &)layerPath;

- (void)clearDetectedFeaturesForLayerPath:(const diamond::engine::PatchIndexPath &)layerPath;
@end

@interface DRImageDetector : NSObject <DRImageDetectorProtocol>

@property (nonatomic, assign) folly::F14FastMap<diamond::engine::PatchIndexPath, diamond::engine::ImageDetectorRequest>
  imageRequests;

@property (nonatomic, readonly) diamond::engine::DetectedFeatureMap detectedFeatures;

/// Call to reset all detected features and requests.
- (void)reset;

@end

NS_ASSUME_NONNULL_END
