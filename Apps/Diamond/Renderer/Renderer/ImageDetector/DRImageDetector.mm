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

#import "DRImageDetector.h"

#import <mutex>
#import <optional>

#import <CoreImage/CIContext.h>
#import <CoreImage/CIFeature.h>
#import <CoreImage/CIImage.h>
#import <CoreML/CoreML.h>
#import <Vision/Vision.h>

#import <DEReportObjC/DEReportObjC.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Utils/DESafeAccess.h>
#import <diamond/foundation/hand_joint_generated.h>
#import <diamond/foundation/object_feature_generated.h>
#import <folly/MapUtil.h>

#import "DRDetector.h"

NS_ASSUME_NONNULL_BEGIN

using namespace diamond;

static const float kObjectDetectionConfidenceThreshold = 0.25f;

@implementation DRImageDetector {
  DRDetector *_detector;
  VNCoreMLModel *_yoloVisionModel; // YOLOv10m
  VNCoreMLModel *_yoloeVisionModel; // YOLOE
  NSArray<NSString *> *_modelClassLabels; // Class labels extracted from YOLO model metadata, only needed for YOLOv10m
  dispatch_queue_t _recognizerQueue;
  engine::DetectedFeatureMap _currentFeatures;
  std::set<engine::PatchIndexPath> _pendingRequests;
  std::mutex _pendingReqMutex;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _detector = [DRDetector new];
  _recognizerQueue = dispatch_queue_create("com.facebook.Diamond.imageDetector", DISPATCH_QUEUE_SERIAL);

  return self;
}

- (void)_clearPendingRequests
{
  std::lock_guard<std::mutex> l(_pendingReqMutex);
  _pendingRequests.clear();
}

- (void)_addPendingRequest:(const engine::PatchIndexPath &)path
{
  std::lock_guard<std::mutex> l(_pendingReqMutex);
  _pendingRequests.emplace(path);
}

- (void)_finishPendingRequest:(const engine::PatchIndexPath &)path
{
  std::lock_guard<std::mutex> l(_pendingReqMutex);
  _pendingRequests.erase(path);
}

- (BOOL)_hasPendingRequest:(const engine::PatchIndexPath &)path
{
  std::lock_guard<std::mutex> l(_pendingReqMutex);
  return _pendingRequests.contains(path);
}

- (void)reset
{
  _currentFeatures.clear();
  _imageRequests.clear();

  auto __weak weakSelf = self;
  dispatch_async(_recognizerQueue, ^{
    [weakSelf _clearPendingRequests];
  });
}

- (engine::DetectedFeatureMap)detectedFeatures
{
  return _currentFeatures;
}

inline static engine::FloatVec2 _pointToFloatVec2WithExtent(CGPoint p, CGRect extent)
{
  return (engine::FloatVec2) {
#if TARGET_OS_IPHONE
    p.x,
#else
    p.x - extent.origin.x,
#endif
    extent.size.height - p.y,
  };
}

#pragma mark - DRImageDetectorProtocol

- (void)runDetectorOnImage:(CIImage *)image forLayerPath:(const engine::PatchIndexPath &)layerPath
{
  // Look for request by path and then by legacy identifier. Bail if not found.
  const auto optValue = folly::get_optional<std::optional>(_imageRequests, layerPath);
  if (!optValue.has_value()) {
    return;
  }

  // Bail if we haven't finished a prev request.
  if ([self _hasPendingRequest:layerPath]) {
    return;
  }

  const engine::ImageDetectorType imageDetectorType = optValue->detectorType;
  const engine::ImageDetectorQuality imageDetectorQuality = optValue->quality;
  const engine::SaliencyDetectorType saliencyType = optValue->saliencyDetectorType;

  const engine::PatchIndexPath layerPathCopy = layerPath; // So the reference doesn't go out of scope.
  auto __weak weakSelf = self;
  dispatch_async(_recognizerQueue, ^{
    auto strongSelf = weakSelf;
    if (!strongSelf) {
      return;
    }

    if ((imageDetectorType & engine::ImageDetectorType::FACE) == engine::ImageDetectorType::FACE) {
      [strongSelf _detectFacesOnImage:image forLayerPath:layerPathCopy withQuality:imageDetectorQuality];
    }
    if ((imageDetectorType & engine::ImageDetectorType::QRCODE) == engine::ImageDetectorType::QRCODE) {
      [strongSelf _detectQRCodesOnImage:image forLayerPath:layerPathCopy withQuality:imageDetectorQuality];
    }

    [strongSelf _addPendingRequest:layerPathCopy];
    // Batch all Vision-based detections into a single performRequests: call
    // using one shared VNImageRequestHandler. This avoids creating multiple
    // handlers that each retain the CIImage (and thus the ARFrame).
    NSMutableArray<VNRequest *> *visionRequests = [NSMutableArray array];
    const CGRect extent = image.extent;

    if ((imageDetectorType & engine::ImageDetectorType::SALIENCY) == engine::ImageDetectorType::SALIENCY) {
      VNImageBasedRequest *saliencyRequest = [strongSelf _createSaliencyRequestWithExtent:extent
                                                                             forLayerPath:layerPathCopy
                                                                                 withType:saliencyType];
      if (saliencyRequest) {
        [visionRequests addObject:saliencyRequest];
      }
    }

    if ((imageDetectorType & engine::ImageDetectorType::OBJECT) == engine::ImageDetectorType::OBJECT) {
      VNCoreMLRequest *objectRequest =
        [strongSelf _createObjectDetectionRequestWithExtent:extent
                                               forLayerPath:layerPathCopy
                                                  modelType:optValue->objectDetectionModelType];
      if (objectRequest) {
        [visionRequests addObject:objectRequest];
      }
    }

    if ((imageDetectorType & engine::ImageDetectorType::HAND) == engine::ImageDetectorType::HAND) {
      VNDetectHumanHandPoseRequest *handRequest =
        [strongSelf _createHandDetectionRequestWithExtent:extent
                                             forLayerPath:layerPathCopy
                                             maxHandCount:optValue->maxFeatures];
      [visionRequests addObject:handRequest];
    }

    if (visionRequests.count > 0) {
      VNImageRequestHandler *handler = [[VNImageRequestHandler alloc] initWithCIImage:image options:@ {}];
      NSError *error = nil;
      BOOL success = [handler performRequests:visionRequests error:&error];
      if (!success || error) {
        DECReportWarning(@"Error on batched Vision performRequests: %@", error);
      }
    }

    [strongSelf _finishPendingRequest:layerPathCopy];
  });
}

- (void)clearDetectedFeaturesForLayerPath:(const diamond::engine::PatchIndexPath &)layerPath
{
  _currentFeatures.erase(layerPath);
}

- (void)_detectFacesOnImage:(CIImage *)image
               forLayerPath:(const engine::PatchIndexPath &)layerPath
                withQuality:(const engine::ImageDetectorQuality)quality
{
  NSArray<CIFaceFeature *> *features = [_detector detectFaces:image withQuality:quality];

  __block std::vector<engine::Face> faces;
  faces.reserve(features.count);

  [features enumerateObjectsUsingBlock:^(CIFaceFeature *_Nonnull feature, NSUInteger idx, BOOL *_Nonnull stop) {
    engine::Face face;

    // Shift identifier by 1 so that 0 means the Face is invalid.
    face.identifier = (feature.hasTrackingID ? feature.trackingID : idx) + 1;
    face.imageSize = fromCGSize(image.extent.size);

    // Face
    CGRect faceBounds = feature.bounds;
    face.faceSize = fromCGSize(faceBounds.size);
    face.facePosition = _pointToFloatVec2WithExtent(faceBounds.origin, image.extent);
    // Shift by size as well.

    face.facePosition.y -= face.faceSize.y;

    if (feature.hasFaceAngle) {
#if TARGET_OS_IPHONE
      face.faceAngle = feature.faceAngle;
#else
      face.faceAngle = -feature.faceAngle;
#endif
    }

    // Left eye
    if (feature.hasLeftEyePosition) {
      face.leftEyePosition = _pointToFloatVec2WithExtent(feature.leftEyePosition, image.extent);
    }

    // Right eye
    if (feature.hasRightEyePosition) {
      face.rightEyePosition = _pointToFloatVec2WithExtent(feature.rightEyePosition, image.extent);
    }

    // Mouth
    if (feature.hasMouthPosition) {
      face.mouthPosition = _pointToFloatVec2WithExtent(feature.mouthPosition, image.extent);
    }

    faces.push_back(face);
  }];

  [self _updateCurrentFeatures:{.faces = faces} type:engine::ImageDetectorType::FACE forLayerPath:layerPath];
}

- (void)_detectQRCodesOnImage:(CIImage *)image
                 forLayerPath:(const engine::PatchIndexPath &)layerPath
                  withQuality:(const engine::ImageDetectorQuality)quality
{
  [self _addPendingRequest:layerPath];

  NSArray<CIQRCodeFeature *> *features = [_detector detectQRCodes:image withQuality:quality];
  const CGRect extent = image.extent;

  const auto convertQRCodeFeature = [extent](CIQRCodeFeature *feature) -> engine::QRCodeFeature {
    return {
      .message = fromNSString(feature.messageString),
      .imageSize = fromCGSize(extent.size),
      .topLeft = _pointToFloatVec2WithExtent(feature.topLeft, extent),
      .topRight = _pointToFloatVec2WithExtent(feature.topRight, extent),
      .bottomLeft = _pointToFloatVec2WithExtent(feature.bottomLeft, extent),
      .bottomRight = _pointToFloatVec2WithExtent(feature.bottomRight, extent),
    };
  };

  engine::DetectedFeature feature = {.qrCodes = NSArrayReader<engine::QRCodeFeature>(features, convertQRCodeFeature)};

  [self _updateCurrentFeatures:feature type:engine::ImageDetectorType::QRCODE forLayerPath:layerPath];

  [self _finishPendingRequest:layerPath];
}

- (nullable NSArray<NSString *> *)_extractClassLabelsFromModel:(MLModel *)mlModel
{
  // YOLOv10 outputs VNCoreMLFeatureValueObservation (raw tensor) rather than
  // VNRecognizedObjectObservation, so class labels must be extracted from model metadata.
  NSDictionary<NSString *, id> *const metadata = mlModel.modelDescription.metadata;
  NSDictionary<NSString *, id> *creatorDefined = DESafeDictionary(metadata[@"MLModelCreatorDefinedKey"]);
  if (!creatorDefined) {
    return nil;
  }

  // The 'names' field contains a Python dict string like "{0: 'label0', 1: 'label1', ...}"
  NSString *namesString = DESafeString(creatorDefined[@"names"]);
  if (!namesString) {
    return nil;
  }

  // Parse Python dict format using regex to extract key-value pairs
  // Pattern matches: number: 'value' (handles apostrophes inside values)
  NSError *regexError = nil;
  NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:@"(\\d+):\\s*'([^']*(?:''[^']*)*)'"
                                                                         options:0
                                                                           error:&regexError];
  if (regexError || !regex) {
    return nil;
  }

  NSArray<NSTextCheckingResult *> *matches = [regex matchesInString:namesString
                                                            options:0
                                                              range:NSMakeRange(0, namesString.length)];

  if (matches.count == 0) {
    return nil;
  }

  NSMutableArray<NSString *> *labels = [NSMutableArray arrayWithCapacity:matches.count];
  for (NSUInteger i = 0; i < matches.count; i++) {
    [labels addObject:[NSString stringWithFormat:@"class_%lu", (unsigned long)i]];
  }

  for (NSTextCheckingResult *match in matches) {
    NSString *indexStr = [namesString substringWithRange:[match rangeAtIndex:1]];
    NSString *label = [namesString substringWithRange:[match rangeAtIndex:2]];
    NSInteger index = [indexStr integerValue];
    if (index >= 0 && index < static_cast<NSInteger>(labels.count)) {
      labels[index] = label;
    }
  }

  return [labels copy];
}

/// Parses a VNRecognizedObjectObservation (YOLOE model output).
/// Vision returns normalized bounding boxes with origin at bottom-left.
- (void)_parseRecognizedObjectObservation:(VNRecognizedObjectObservation *)observation
                                   extent:(CGRect)extent
                                 objectId:(uint64_t &)objectId
                          detectedObjects:(std::vector<engine::DetectedObject> &)detectedObjects
{
  VNClassificationObservation *topLabel = observation.labels.firstObject;
  if (!topLabel || topLabel.confidence < kObjectDetectionConfidenceThreshold) {
    return;
  }

  CGRect bbox = VNImageRectForNormalizedRect(observation.boundingBox, extent.size.width, extent.size.height);

  engine::DetectedObject detectedObject;
  detectedObject.identifier = ++objectId;
  detectedObject.label = std::string([topLabel.identifier UTF8String]);
  detectedObject.boundingBox = {
    .x = static_cast<float>(bbox.origin.x),
    .y = static_cast<float>(extent.size.height - (bbox.origin.y + bbox.size.height)),
    .z = static_cast<float>(bbox.size.width),
    .w = static_cast<float>(bbox.size.height),
  };
  detectedObjects.push_back(std::move(detectedObject));
}

/// Parses a VNCoreMLFeatureValueObservation (YOLOv10 raw tensor output).
/// YOLOv10 output is [1, 300, 6] where each detection is [x1, y1, x2, y2, confidence, class_id].
- (void)_parseFeatureValueObservation:(VNCoreMLFeatureValueObservation *)featureObservation
                               extent:(CGRect)extent
                             objectId:(uint64_t &)objectId
                      detectedObjects:(std::vector<engine::DetectedObject> &)detectedObjects
{
  if (!featureObservation.featureValue.multiArrayValue) {
    return;
  }

  // For detection models, the output is typically a single tensor shaped like (batch_size, 4 + num_classes, num_predictions)
  // where the channels represent box coordinates plus per-class scores, and num_predictions depends on the export input resolution (and can be dynamic).
  // https://docs.ultralytics.com/modes/export/#what-are-the-key-export-arguments-to-consider-for-optimizing-model-performance
  // i.e. YOLOv10 output: [1, 300, 6]
  // Each detection: [x1, y1, x2, y2, confidence, class_id]
  // YOLOv10 is NMS-free — output is already deduplicated.
  MLMultiArray *const multiArray = featureObservation.featureValue.multiArrayValue;
  if (multiArray.shape.count != 3) {
    return;
  }

  const NSInteger numDetections = [multiArray.shape[1] integerValue];
  const NSInteger numValues = [multiArray.shape[2] integerValue];

  if (numValues != 6) {
    DEReportWarning(@"Unexpected YOLOv10 output shape: expected 6 values per detection, got %ld",
                    static_cast<long>(numValues));
    return;
  }

  const float *data = static_cast<const float *>(multiArray.dataPointer);
  const NSInteger stride1 = [multiArray.strides[1] integerValue];
  const NSInteger stride2 = [multiArray.strides[2] integerValue];

  // By default YOLOv10 uses a 640x640 input resolution, so we need to scale the bounding box coordinates accordingly.
  const float scaleX = static_cast<float>(extent.size.width) / 640.0f;
  const float scaleY = static_cast<float>(extent.size.height) / 640.0f;

  for (NSInteger i = 0; i < numDetections; i++) {
    const float confidence = data[i * stride1 + 4 * stride2];
    if (confidence > kObjectDetectionConfidenceThreshold) {
      const float x1 = data[i * stride1 + 0 * stride2] * scaleX;
      const float y1 = data[i * stride1 + 1 * stride2] * scaleY;
      const float x2 = data[i * stride1 + 2 * stride2] * scaleX;
      const float y2 = data[i * stride1 + 3 * stride2] * scaleY;
      const int classId = static_cast<int>(data[i * stride1 + 5 * stride2]);

      NSString *className;
      if (_modelClassLabels && classId >= 0 && classId < static_cast<int>(_modelClassLabels.count)) {
        className = _modelClassLabels[classId];
      } else {
        className = [NSString stringWithFormat:@"class_%d", classId];
      }

      engine::DetectedObject detectedObject;
      detectedObject.identifier = ++objectId;
      detectedObject.label = std::string([className UTF8String]);
      detectedObject.boundingBox = {
        .x = x1,
        .y = y1,
        .z = x2 - x1,
        .w = y2 - y1,
      };
      detectedObjects.push_back(std::move(detectedObject));
    }
  }
}

- (void)_handleObjectDetectionResults:(VNRequest *)request
                                error:(nullable NSError *)error
                               extent:(CGRect)extent
                         forLayerPath:(const engine::PatchIndexPath &)layerPath
{
  if (error) {
    DEReportWarning(@"Error on object detection completion handler %@", error);
    [self _updateCurrentFeatures:{.objectFeature =
                                    {
                                      .error = fromNSString(error.description),
                                    }}
                            type:engine::ImageDetectorType::OBJECT
                    forLayerPath:layerPath];
    return;
  }

  std::vector<engine::DetectedObject> detectedObjects;
  uint64_t objectId = 0;

  for (VNObservation *observation in request.results) {
    if (VNRecognizedObjectObservation *const recognizedObject =
          DESafeCastToClass(observation, VNRecognizedObjectObservation)) {
      [self _parseRecognizedObjectObservation:recognizedObject
                                       extent:extent
                                     objectId:objectId
                              detectedObjects:detectedObjects];
    } else if (VNCoreMLFeatureValueObservation *const featureObservation =
                 DESafeCastToClass(observation, VNCoreMLFeatureValueObservation)) {
      [self _parseFeatureValueObservation:featureObservation
                                   extent:extent
                                 objectId:objectId
                          detectedObjects:detectedObjects];
    }
  }

  const engine::DetectedFeature feature = {.objectFeature = {
                                             .imageSize = fromCGSize(extent.size),
                                             .detectedObjects = std::move(detectedObjects),
                                           }};

  [self _updateCurrentFeatures:feature type:engine::ImageDetectorType::OBJECT forLayerPath:layerPath];
}

- (void)_handleHandDetectionResults:(VNRequest *)request
                              error:(nullable NSError *)error
                             extent:(CGRect)extent
                       forLayerPath:(const engine::PatchIndexPath &)layerPath
{
  if (error) {
    DECReportWarning(@"Error on hand joint detection request %@", error);
    return;
  }

  std::vector<engine::DetectedHand> hands;
  hands.reserve(request.results.count);

  for (VNObservation *result in request.results) {
    if (VNHumanHandPoseObservation *observation = DESafeCastToClass(result, VNHumanHandPoseObservation)) {
      engine::DetectedHand hand;
      hand.imageSize = fromCGSize(extent.size);

      // Chirality
      if (observation.chirality == VNChiralityLeft) {
        hand.chirality = engine::HandChirality::Left;
      } else if (observation.chirality == VNChiralityRight) {
        hand.chirality = engine::HandChirality::Right;
      } else {
        hand.chirality = engine::HandChirality::Unknown;
      }

      auto getJoint = [&](VNHumanHandPoseObservationJointName jointName) -> engine::HandJoint {
        NSError *err = nil;
        VNRecognizedPoint *point = [observation recognizedPointForJointName:jointName error:&err];
        if (err || !point || point.confidence < 0.01) {
          return {};
        }
        CGPoint denormalized = VNImagePointForNormalizedPoint(point.location, extent.size.width, extent.size.height);
        return {
          .position =
            {
              .x = static_cast<engine::Float>(denormalized.x),
              .y = static_cast<engine::Float>(extent.size.height - denormalized.y),
            },
        };
      };

      // Wrist
      hand.wrist = getJoint(VNHumanHandPoseObservationJointNameWrist);

      // Thumb
      hand.thumb.tip = getJoint(VNHumanHandPoseObservationJointNameThumbTip);
      hand.thumb.dip = getJoint(VNHumanHandPoseObservationJointNameThumbIP);
      hand.thumb.pip = getJoint(VNHumanHandPoseObservationJointNameThumbMP);
      hand.thumb.mcp = getJoint(VNHumanHandPoseObservationJointNameThumbCMC);

      // Index
      hand.index.tip = getJoint(VNHumanHandPoseObservationJointNameIndexTip);
      hand.index.dip = getJoint(VNHumanHandPoseObservationJointNameIndexDIP);
      hand.index.pip = getJoint(VNHumanHandPoseObservationJointNameIndexPIP);
      hand.index.mcp = getJoint(VNHumanHandPoseObservationJointNameIndexMCP);

      // Middle
      hand.middle.tip = getJoint(VNHumanHandPoseObservationJointNameMiddleTip);
      hand.middle.dip = getJoint(VNHumanHandPoseObservationJointNameMiddleDIP);
      hand.middle.pip = getJoint(VNHumanHandPoseObservationJointNameMiddlePIP);
      hand.middle.mcp = getJoint(VNHumanHandPoseObservationJointNameMiddleMCP);

      // Ring
      hand.ring.tip = getJoint(VNHumanHandPoseObservationJointNameRingTip);
      hand.ring.dip = getJoint(VNHumanHandPoseObservationJointNameRingDIP);
      hand.ring.pip = getJoint(VNHumanHandPoseObservationJointNameRingPIP);
      hand.ring.mcp = getJoint(VNHumanHandPoseObservationJointNameRingMCP);

      // Little
      hand.little.tip = getJoint(VNHumanHandPoseObservationJointNameLittleTip);
      hand.little.dip = getJoint(VNHumanHandPoseObservationJointNameLittleDIP);
      hand.little.pip = getJoint(VNHumanHandPoseObservationJointNameLittlePIP);
      hand.little.mcp = getJoint(VNHumanHandPoseObservationJointNameLittleMCP);

      hands.push_back(hand);
    }
  }

  [self _updateCurrentFeatures:{.hands = std::move(hands)} type:engine::ImageDetectorType::HAND forLayerPath:layerPath];
}

- (nullable VNImageBasedRequest *)_createSaliencyRequestWithExtent:(CGRect)extent
                                                      forLayerPath:(const engine::PatchIndexPath &)layerPath
                                                          withType:(const engine::SaliencyDetectorType)saliencyType
{
  const auto convertRectObservationIntoSaliencyInfo =
    [extent](VNRectangleObservation *rectObservation) -> engine::SaliencyInfo {
    const CGRect rect =
      VNImageRectForNormalizedRect(rectObservation.boundingBox, extent.size.width, extent.size.height);
    return {
      .region =
        {
          .x = rect.origin.x,
          .y = extent.size.height - (rect.origin.y + rect.size.height),
          .z = rect.size.width,
          .w = rect.size.height,
        },
    };
  };

  auto __weak weakSelf = self;
  const engine::PatchIndexPath layerPathCopy = layerPath;

  VNRequestCompletionHandler completionHandler = ^(VNRequest *_Nonnull r, NSError *_Nullable error) {
    auto strongSelf = weakSelf;
    if (!strongSelf) {
      return;
    }

    if (error) {
      DECReportWarning(@"Error on saliency image request completion handler %@", error);
      [strongSelf _updateCurrentFeatures:{.saliencyFeature = {.error = fromNSString(error.description)}}
                                    type:engine::ImageDetectorType::SALIENCY
                            forLayerPath:layerPathCopy];
      return;
    }

    for (VNObservation *observation in r.results) {
      if (VNSaliencyImageObservation *ob = DESafeCastToClass(observation, VNSaliencyImageObservation)) {
        [strongSelf
          _updateCurrentFeatures:{.saliencyFeature = {.imageSize = fromCGSize(extent.size),
                                                      .relevantRegions = NSArrayReader<engine::SaliencyInfo>(
                                                        ob.salientObjects, convertRectObservationIntoSaliencyInfo)}}
                            type:engine::ImageDetectorType::SALIENCY
                    forLayerPath:layerPathCopy];
      }
    }
  };

  VNImageBasedRequest *request = nil;
  switch (saliencyType) {
    case engine::SaliencyDetectorType::AttentionBased:
      request = [[VNGenerateAttentionBasedSaliencyImageRequest alloc] initWithCompletionHandler:completionHandler];
      break;
    case engine::SaliencyDetectorType::ObjectBased:
      request = [[VNGenerateObjectnessBasedSaliencyImageRequest alloc] initWithCompletionHandler:completionHandler];
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(engine::SaliencyDetectorType, saliencyType);
      break;
  }

  if (!request) {
    DEReportWarning(@"Could not create saliency request");
    [self _updateCurrentFeatures:{.saliencyFeature = {.error = "Unknown error."}}
                            type:engine::ImageDetectorType::SALIENCY
                    forLayerPath:layerPath];
  }

  return request;
}

- (nullable VNCoreMLRequest *)_createObjectDetectionRequestWithExtent:(CGRect)extent
                                                         forLayerPath:(const engine::PatchIndexPath &)layerPath
                                                            modelType:(engine::ObjectDetectionModelType)modelType
{
  VNCoreMLModel *visionModel = nil;

  if (modelType == engine::ObjectDetectionModelType::YOLOE) {
    // Lazily load the YOLOE model
    if (!_yoloeVisionModel) {
      _yoloeVisionModel = [self _loadVisionModelFromResource:@"yoloe" forLayerPath:layerPath extractClassLabels:NO];
    }
    visionModel = _yoloeVisionModel;
  } else {
    // Lazily load the YOLOv10m model
    if (!_yoloVisionModel) {
      _yoloVisionModel = [self _loadVisionModelFromResource:@"yolov10m" forLayerPath:layerPath extractClassLabels:YES];
    }
    visionModel = _yoloVisionModel;
  }

  if (!visionModel) {
    return nil;
  }

  auto __weak weakSelf = self;
  const engine::PatchIndexPath layerPathCopy = layerPath;
  VNCoreMLRequest *const request = [[VNCoreMLRequest alloc]
        initWithModel:visionModel
    completionHandler:^(VNRequest *_Nonnull vnRequest, NSError *_Nullable error) {
      auto strongSelf = weakSelf;
      if (!strongSelf) {
        return;
      }

      [weakSelf _handleObjectDetectionResults:vnRequest error:error extent:extent forLayerPath:layerPathCopy];
    }];

  request.imageCropAndScaleOption = VNImageCropAndScaleOptionScaleFill;
  return request;
}

- (nullable VNCoreMLModel *)_loadVisionModelFromResource:(NSString *)resourceName
                                            forLayerPath:(const engine::PatchIndexPath &)layerPath
                                      extractClassLabels:(BOOL)extractClassLabels
{
  NSURL *const modelURL = [[NSBundle mainBundle] URLForResource:resourceName withExtension:@"mlmodelc"];
  if (!modelURL) {
    DEReportWarning(@"Failed to find %@ model in bundle.", resourceName);
    [self _updateCurrentFeatures:{.objectFeature = {.error = "Failed to load object detection model from bundle."}}
                            type:engine::ImageDetectorType::OBJECT
                    forLayerPath:layerPath];
    return nil;
  }

  NSError *error = nil;
  MLModel *const mlModel = [MLModel modelWithContentsOfURL:modelURL error:&error];
  if (error || !mlModel) {
    DEReportWarning(@"Failed to load %@ model: %@", resourceName, error);
    [self _updateCurrentFeatures:{.objectFeature = {.error = fromNSString(
                                                      error.description ?: @"Failed to load object detection model.")}}
                            type:engine::ImageDetectorType::OBJECT
                    forLayerPath:layerPath];
    return nil;
  }

  VNCoreMLModel *visionModel = [VNCoreMLModel modelForMLModel:mlModel error:&error];
  if (error || !visionModel) {
    DEReportWarning(@"Failed to create VNCoreMLModel for %@: %@", resourceName, error);
    [self
      _updateCurrentFeatures:{.objectFeature = {.error = fromNSString(
                                                  error.description ?: @"Failed to create object detection model.")}}
                        type:engine::ImageDetectorType::OBJECT
                forLayerPath:layerPath];
    return nil;
  }

  if (extractClassLabels) {
    _modelClassLabels = [self _extractClassLabelsFromModel:mlModel];
  }

  return visionModel;
}

- (VNDetectHumanHandPoseRequest *)_createHandDetectionRequestWithExtent:(CGRect)extent
                                                           forLayerPath:(const engine::PatchIndexPath &)layerPath
                                                           maxHandCount:(NSInteger)maxHandCount
{
  auto __weak weakSelf = self;
  const engine::PatchIndexPath layerPathCopy = layerPath;

  VNDetectHumanHandPoseRequest *request = [[VNDetectHumanHandPoseRequest alloc]
    initWithCompletionHandler:^(VNRequest *_Nonnull vnRequest, NSError *_Nullable completionError) {
      auto strongSelf = weakSelf;
      if (!strongSelf) {
        return;
      }

      [weakSelf _handleHandDetectionResults:vnRequest error:completionError extent:extent forLayerPath:layerPathCopy];
    }];

  request.maximumHandCount = maxHandCount > 0 ? maxHandCount : 2;
  return request;
}

- (void)_updateCurrentFeatures:(const engine::DetectedFeature &)feature
                          type:(const engine::ImageDetectorType)type
                  forLayerPath:(const engine::PatchIndexPath &)layerPath
{
  engine::DetectedFeature copyFeature = folly::get_default(_currentFeatures, layerPath, {});
  switch (type) {
    case engine::ImageDetectorType::FACE:
      copyFeature.faces = feature.faces;
      break;
    case engine::ImageDetectorType::QRCODE:
      copyFeature.qrCodes = feature.qrCodes;
      break;
    case engine::ImageDetectorType::SALIENCY:
      copyFeature.saliencyFeature = feature.saliencyFeature;
      break;
    case engine::ImageDetectorType::OBJECT:
      copyFeature.objectFeature = feature.objectFeature;
      break;
    case engine::ImageDetectorType::HAND:
      copyFeature.hands = feature.hands;
      break;
    case engine::ImageDetectorType::NONE:
    case engine::ImageDetectorType::ANY:
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(engine::ImageDetectorType, type);
      break;
  }
  _currentFeatures[layerPath] = copyFeature;
}

- (BOOL)needsImageDetectionForLayerPath:(const engine::PatchIndexPath &)layerPath
{
  // Look for request by path and then by legacy identifier. Bail if not found.
  const auto optValue = folly::get_optional<std::optional>(_imageRequests, layerPath);
  if (!optValue.has_value()) {
    return NO;
  }

  const engine::ImageDetectorRequest &imageRequest = optValue.value();

  return (imageRequest.detectorType != engine::ImageDetectorType::NONE);
}

@end

NS_ASSUME_NONNULL_END
