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

#import "DRView3DLayer.h"

#import <algorithm>
#import <atomic>
#import <cmath>
#import <vector>

#import <Metal/Metal.h>
#import <SceneKit/SceneKit.h>

#import <DEReportObjC/DEReportObjC.h>
#import <RendererBase/DRImage.h>
#import <Utils/DESafeAccess.h>
#import <simd/simd.h>

NS_ASSUME_NONNULL_BEGIN

@interface DRView3DModelAnimationClip : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithName:(NSString *)name
                     players:(NSArray<SCNAnimationPlayer *> *)players
                   durations:(NSArray<NSNumber *> *)durations NS_DESIGNATED_INITIALIZER;

@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly, copy) NSArray<SCNAnimationPlayer *> *players;
@property (nonatomic, readonly, copy) NSArray<NSNumber *> *durations;
@property (nonatomic, readonly, assign) double duration;

@end

@interface DRView3DModelPlaybackState : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithRootNode:(SCNNode *)rootNode NS_DESIGNATED_INITIALIZER;
- (void)applyDescriptor:(DRView3DModelDescriptor *)descriptor;
- (void)updateAtTime:(CFTimeInterval)time;

@property (nonatomic, readonly, getter=isAdvancing) BOOL advancing;

@end

namespace {
static NSString *const kBundledImageBasedLightingResourceName = @"studio_image_based_lighting";
static NSString *const kBundledImageBasedLightingResourceExtension = @"exr";
constexpr BOOL kDefaultImageBasedLightingEnabled = YES;
constexpr double kDefaultImageBasedLightingIntensity = 1.0;
constexpr double kDefaultFieldOfView = 60.0;
constexpr double kDefaultCameraNear = 0.0;
constexpr double kDefaultCameraFar = 0.0;
constexpr NSInteger kDefaultCameraProjectionType = 0;
constexpr float kDegreesToRadians = 0.017453292519943295f;
constexpr double kDefaultCameraPositionX = 0.0;
constexpr double kDefaultCameraPositionY = 0.0;
constexpr double kDefaultCameraPositionZ = 100.0;
constexpr double kDefaultCameraRotationX = 0.0;
constexpr double kDefaultCameraRotationY = 0.0;
constexpr double kDefaultCameraRotationZ = 0.0;
constexpr int64_t kAnimationFrameInterval = NSEC_PER_SEC / 60;
// Screen-size math divides by this reach, so shaft + head must equal it.
constexpr CGFloat kSetupGuideShaftLength = 8.0;
constexpr CGFloat kSetupGuideHeadLength = 1.8;
constexpr CGFloat kSetupGuideLength = kSetupGuideShaftLength + kSetupGuideHeadLength;
constexpr CGFloat kSetupGuideScreenLength = 56.0;

enum DRView3DCameraProjectionType : NSInteger {
  DRView3DCameraProjectionTypePerspective = 0,
  DRView3DCameraProjectionTypeOrthographic = 1,
};

struct DRScenePreparationResult {
  SCNNode *cameraNode;
};

NSDictionary<SCNSceneSourceLoadingOption, id> *DRSceneLoadingOptions(void)
{
  return @ {
    SCNSceneSourceAnimationImportPolicyKey : SCNSceneSourceAnimationImportPolicyPlayRepeatedly,
  };
}

NSString *DRAnimationClipNameForKey(NSString *key)
{
  NSString *const name = key.lastPathComponent;
  return name.length > 0 ? name : key;
}

double DRFiniteOrDefault(const double value, const double fallback)
{
  return std::isfinite(value) ? value : fallback;
}

double DRPositiveModulo(const double value, const double modulus)
{
  if (!std::isfinite(value) || !std::isfinite(modulus) || modulus <= 0) {
    return 0;
  }

  const double remainder = std::fmod(value, modulus);
  return remainder < 0 ? remainder + modulus : remainder;
}

NSUInteger DRClampedAnimationIndex(const diamond::engine::Integer animationIndex, const NSUInteger animationCount)
{
  if (animationCount == 0 || animationIndex <= 0) {
    return 0;
  }
  return static_cast<NSUInteger>(
    std::min<uint64_t>(static_cast<uint64_t>(animationIndex), static_cast<uint64_t>(animationCount - 1)));
}

double DRClampedFinite(const double value, const double fallback, const double minimum, const double maximum)
{
  return std::clamp(DRFiniteOrDefault(value, fallback), minimum, maximum);
}

NSInteger DRClampedInteger(const NSInteger value, const NSInteger minimum, const NSInteger maximum)
{
  return std::clamp(value, minimum, maximum);
}

float DRFiniteFloatOrDefault(const double value, const double fallback)
{
  return static_cast<float>(DRFiniteOrDefault(value, fallback));
}

// Camera angles are raw SceneKit space, not Origami's Y-down convention.
simd_quatf DRQuaternionForCameraRotation(const diamond::engine::FloatVec3 rotation)
{
  const float pitch = DRFiniteFloatOrDefault(rotation.x, kDefaultCameraRotationX) * kDegreesToRadians;
  const float yaw = DRFiniteFloatOrDefault(rotation.y, kDefaultCameraRotationY) * kDegreesToRadians;
  const float roll = DRFiniteFloatOrDefault(rotation.z, kDefaultCameraRotationZ) * kDegreesToRadians;
  const simd_quatf pitchQuat = simd_quaternion(pitch, simd_make_float3(1.0f, 0.0f, 0.0f));
  const simd_quatf yawQuat = simd_quaternion(yaw, simd_make_float3(0.0f, 1.0f, 0.0f));
  const simd_quatf rollQuat = simd_quaternion(roll, simd_make_float3(0.0f, 0.0f, 1.0f));
  return simd_mul(pitchQuat, simd_mul(yawQuat, rollQuat));
}

// Origami is Y-down, SceneKit Y-up; that reflection negates pitch and roll,
// not yaw.
simd_quatf DRQuaternionForRotation(const diamond::engine::FloatVec3 rotation)
{
  const float pitch = -DRFiniteFloatOrDefault(rotation.x, kDefaultCameraRotationX) * kDegreesToRadians;
  const float yaw = DRFiniteFloatOrDefault(rotation.y, kDefaultCameraRotationY) * kDegreesToRadians;
  const float roll = -DRFiniteFloatOrDefault(rotation.z, kDefaultCameraRotationZ) * kDegreesToRadians;
  const simd_quatf pitchQuat = simd_quaternion(pitch, simd_make_float3(1.0f, 0.0f, 0.0f));
  const simd_quatf yawQuat = simd_quaternion(yaw, simd_make_float3(0.0f, 1.0f, 0.0f));
  const simd_quatf rollQuat = simd_quaternion(roll, simd_make_float3(0.0f, 0.0f, 1.0f));
  return simd_mul(pitchQuat, simd_mul(yawQuat, rollQuat));
}

// Cases are indices into the engine-side Up Axis enum {+X,-X,+Y,-Y,+Z,-Z},
// spelled out because the renderer must not depend on Engine headers.
simd_quatf DRQuaternionForModelOriginOrientation(const NSInteger orientation)
{
  constexpr float kQuarterTurn = static_cast<float>(M_PI_2);
  switch (orientation) {
    case 0: // +X
      return simd_quaternion(kQuarterTurn, simd_make_float3(0.0f, 0.0f, 1.0f));
    case 1: // -X
      return simd_quaternion(kQuarterTurn, simd_make_float3(0.0f, 0.0f, -1.0f));
    case 3: // -Y
      return simd_quaternion(static_cast<float>(M_PI), simd_make_float3(0.0f, 0.0f, 1.0f));
    case 4: // +Z
      return simd_quaternion(kQuarterTurn, simd_make_float3(-1.0f, 0.0f, 0.0f));
    case 5: // -Z
      return simd_quaternion(kQuarterTurn, simd_make_float3(1.0f, 0.0f, 0.0f));
    case 2: // +Y, already SceneKit's up
    default:
      return simd_quaternion(0.0f, simd_make_float3(0.0f, 1.0f, 0.0f));
  }
}

id _Nullable DRSceneKitContentsForImage(DRImage *_Nullable image)
{
  if (image == nil) {
    return nil;
  }
#if TARGET_OS_IPHONE
  return image;
#else
  return image.CGImage ? (__bridge id)image.CGImage : nil;
#endif
}

// Must stay a URL: a decoded CGImage skips the irradiance convolution and
// every material's diffuse goes black.
id _Nullable DRLoadedBundledImageBasedLightingContents(void)
{
  static id contents = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    contents =
      [[NSBundle bundleForClass:[DRView3DLayer class]] URLForResource:kBundledImageBasedLightingResourceName
                                                        withExtension:kBundledImageBasedLightingResourceExtension];
  });
  return contents;
}

id DRResolvedImageBasedLightingContents(DRImage *_Nullable wiredImage)
{
  id _Nullable wiredContents = DRSceneKitContentsForImage(wiredImage);
  if (wiredContents != nil) {
    return wiredContents;
  }

  id _Nullable bundledContents = DRLoadedBundledImageBasedLightingContents();
  if (bundledContents != nil) {
    return bundledContents;
  }

  return (__bridge_transfer id)CGColorCreateGenericRGB(0.5, 0.5, 0.5, 1.0);
}

// No fallback light: an unlit scene renders black silhouettes by design.
DRScenePreparationResult DRPrepareSceneForRendering(SCNScene *scene)
{
  SCNNode *cameraNode = [SCNNode node];
  cameraNode.camera = [SCNCamera camera];
  cameraNode.camera.fieldOfView = 60.0;
  cameraNode.camera.automaticallyAdjustsZRange = YES;
  cameraNode.position = SCNVector3Make(0.0, 0.0, 100.0);
  [scene.rootNode addChildNode:cameraNode];

  return {
    .cameraNode = cameraNode,
  };
}

// Ignores transform and opacity: those update in place without a reload.
BOOL DRNodeDescriptorTopologiesEqual(NSArray<DRView3DNodeDescriptor *> *_Nullable lhs,
                                     NSArray<DRView3DNodeDescriptor *> *_Nullable rhs)
{
  if (lhs == rhs) {
    return YES;
  }
  if ((lhs == nil) != (rhs == nil)) {
    return NO;
  }
  if (lhs.count != rhs.count) {
    return NO;
  }

  for (NSUInteger index = 0; index < lhs.count; index++) {
    DRView3DNodeDescriptor *const lhsDescriptor = lhs[index];
    DRView3DNodeDescriptor *const rhsDescriptor = rhs[index];
    if ([lhsDescriptor class] != [rhsDescriptor class]) {
      return NO;
    }
    if ([lhsDescriptor isKindOfClass:[DRView3DModelDescriptor class]]) {
      NSURL *_Nullable lhsURL = ((DRView3DModelDescriptor *)lhsDescriptor).modelURL;
      NSURL *_Nullable rhsURL = ((DRView3DModelDescriptor *)rhsDescriptor).modelURL;
      if (lhsURL != rhsURL && ![lhsURL isEqual:rhsURL]) {
        return NO;
      }
    }
    if (!DRNodeDescriptorTopologiesEqual(lhsDescriptor.childDescriptors, rhsDescriptor.childDescriptors)) {
      return NO;
    }
  }

  return YES;
}

// Depth-first, matching `buildNode`, so the result indexes `_sceneNodes`.
void DRFlattenNodeDescriptors(NSArray<DRView3DNodeDescriptor *> *descriptors,
                              NSMutableArray<DRView3DNodeDescriptor *> *outDescriptors)
{
  for (DRView3DNodeDescriptor *descriptor in descriptors) {
    [outDescriptors addObject:descriptor];
    DRFlattenNodeDescriptors(descriptor.childDescriptors, outDescriptors);
  }
}

// As above, but models only; indexes `_modelPlaybackStates`.
void DRFlattenModelDescriptors(NSArray<DRView3DNodeDescriptor *> *descriptors,
                               NSMutableArray<DRView3DModelDescriptor *> *outDescriptors)
{
  for (DRView3DNodeDescriptor *descriptor in descriptors) {
    if ([descriptor isKindOfClass:[DRView3DModelDescriptor class]]) {
      [outDescriptors addObject:(DRView3DModelDescriptor *)descriptor];
    }
    DRFlattenModelDescriptors(descriptor.childDescriptors, outDescriptors);
  }
}

static NSString *const kDRView3DModelContentsNodeName = @"DRView3DLayerModelContents";
static NSString *const kDRView3DSetupGuideNodeName = @"DRView3DLayerSetupGuide";

SCNMaterial *DRSetupGuideMaterial(CGFloat red, CGFloat green, CGFloat blue)
{
  SCNMaterial *const material = [SCNMaterial material];
  material.lightingModelName = SCNLightingModelConstant;
  material.diffuse.contents = (__bridge_transfer id)CGColorCreateGenericRGB(red, green, blue, 1.0);
  material.readsFromDepthBuffer = NO;
  material.writesToDepthBuffer = NO;
  return material;
}

SCNNode *DRSetupGuideArrow(SCNMaterial *material, simd_quatf orientation)
{
  SCNNode *const arrow = [SCNNode node];
  arrow.simdOrientation = orientation;

  SCNCylinder *const shaft = [SCNCylinder cylinderWithRadius:0.15 height:kSetupGuideShaftLength];
  shaft.radialSegmentCount = 12;
  shaft.materials = @[ material ];
  SCNNode *const shaftNode = [SCNNode nodeWithGeometry:shaft];
  shaftNode.simdPosition = simd_make_float3(0.0, kSetupGuideShaftLength / 2.0, 0.0);
  shaftNode.renderingOrder = 20000;
  shaftNode.castsShadow = NO;
  [arrow addChildNode:shaftNode];

  SCNCone *const head = [SCNCone coneWithTopRadius:0.0 bottomRadius:0.6 height:kSetupGuideHeadLength];
  head.radialSegmentCount = 16;
  head.materials = @[ material ];
  SCNNode *const headNode = [SCNNode nodeWithGeometry:head];
  headNode.simdPosition = simd_make_float3(0.0, kSetupGuideShaftLength + kSetupGuideHeadLength / 2.0, 0.0);
  headNode.renderingOrder = 20000;
  headNode.castsShadow = NO;
  [arrow addChildNode:headNode];

  return arrow;
}

SCNNode *DRSetupGuideNode(void)
{
  SCNNode *const guide = [SCNNode node];
  guide.name = kDRView3DSetupGuideNodeName;

  [guide addChildNode:DRSetupGuideArrow(DRSetupGuideMaterial(1.0, 0.15, 0.15),
                                        simd_quaternion(-M_PI_2, simd_make_float3(0.0, 0.0, 1.0)))];
  [guide addChildNode:DRSetupGuideArrow(DRSetupGuideMaterial(0.15, 1.0, 0.25),
                                        simd_quaternion(0.0, simd_make_float3(0.0, 1.0, 0.0)))];
  [guide addChildNode:DRSetupGuideArrow(DRSetupGuideMaterial(0.15, 0.45, 1.0),
                                        simd_quaternion(M_PI_2, simd_make_float3(1.0, 0.0, 0.0)))];

  SCNSphere *const center = [SCNSphere sphereWithRadius:0.65];
  center.segmentCount = 20;
  center.materials = @[ DRSetupGuideMaterial(1.0, 1.0, 1.0) ];
  SCNNode *const centerNode = [SCNNode nodeWithGeometry:center];
  centerNode.renderingOrder = 20010;
  centerNode.castsShadow = NO;
  [guide addChildNode:centerNode];
  return guide;
}

void DRApplyNodeDescriptorToNode(DRView3DNodeDescriptor *descriptor, SCNNode *node)
{
  // Y negated: Origami is Y-down, SceneKit Y-up.
  node.simdPosition = simd_make_float3(DRFiniteFloatOrDefault(descriptor.position.x, 0.0),
                                       -DRFiniteFloatOrDefault(descriptor.position.y, 0.0),
                                       DRFiniteFloatOrDefault(descriptor.position.z, 0.0));
  node.simdOrientation = DRQuaternionForRotation(descriptor.rotation);
  node.simdScale = simd_make_float3(DRFiniteFloatOrDefault(descriptor.scale.x, 1.0),
                                    DRFiniteFloatOrDefault(descriptor.scale.y, 1.0),
                                    DRFiniteFloatOrDefault(descriptor.scale.z, 1.0));
  node.opacity = DRClampedFinite(descriptor.opacity, 1.0, 0.0, 1.0);
}

void DRApplyModelDescriptorToNode(DRView3DModelDescriptor *descriptor, SCNNode *node)
{
  DRApplyNodeDescriptorToNode(descriptor, node);

  SCNNode *const contentsNode = [node childNodeWithName:kDRView3DModelContentsNodeName recursively:NO];
  if (contentsNode != nil) {
    const simd_quatf setupOrientation = simd_mul(DRQuaternionForRotation(descriptor.setupRotation),
                                                 DRQuaternionForModelOriginOrientation(descriptor.setupOrientation));
    const float setupScale = DRFiniteFloatOrDefault(descriptor.setupScale, 1.0);
    const simd_float3 setupOffset = simd_make_float3(DRFiniteFloatOrDefault(descriptor.setupOffset.x, 0.0),
                                                     -DRFiniteFloatOrDefault(descriptor.setupOffset.y, 0.0),
                                                     DRFiniteFloatOrDefault(descriptor.setupOffset.z, 0.0));

    // Hand-composed: SceneKit's node properties translate last, which would
    // rotate about the exporter's origin rather than about Offset.
    simd_float4x4 transform = simd_matrix4x4(setupOrientation);
    const simd_float4x4 translation = simd_matrix(simd_make_float4(1.0f, 0.0f, 0.0f, 0.0f),
                                                  simd_make_float4(0.0f, 1.0f, 0.0f, 0.0f),
                                                  simd_make_float4(0.0f, 0.0f, 1.0f, 0.0f),
                                                  simd_make_float4(setupOffset.x, setupOffset.y, setupOffset.z, 1.0f));
    const simd_float4x4 scaling = simd_matrix(simd_make_float4(setupScale, 0.0f, 0.0f, 0.0f),
                                              simd_make_float4(0.0f, setupScale, 0.0f, 0.0f),
                                              simd_make_float4(0.0f, 0.0f, setupScale, 0.0f),
                                              simd_make_float4(0.0f, 0.0f, 0.0f, 1.0f));
    transform = simd_mul(transform, simd_mul(translation, scaling));
    contentsNode.simdTransform = transform;
  }
}
} // namespace

@implementation DRView3DModelAnimationClip

- (instancetype)initWithName:(NSString *)name
                     players:(NSArray<SCNAnimationPlayer *> *)players
                   durations:(NSArray<NSNumber *> *)durations
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _name = [name copy];
  _players = [players copy];
  _durations = [durations copy];
  _duration = 0;
  for (NSNumber *duration in _durations) {
    const double value = duration.doubleValue;
    if (std::isfinite(value) && value > _duration) {
      _duration = value;
    }
  }
  return self;
}

@end

@implementation DRView3DModelPlaybackState {
  NSArray<DRView3DModelAnimationClip *> *_clips;
  std::vector<double> _playheads;
  double _rate;
  CFTimeInterval _lastUpdateTime;
  BOOL _hasLastUpdateTime;
  BOOL _playing;
  BOOL _looping;
  BOOL _scrubbing;
  double _scrubTime;
  NSUInteger _animationIndex;
}

- (instancetype)initWithRootNode:(SCNNode *)rootNode
{
  self = [super init];
  if (!self) {
    return nil;
  }

  NSMutableDictionary<NSString *, NSMutableArray<SCNAnimationPlayer *> *> *const playersByClipName =
    [NSMutableDictionary dictionary];
  NSMutableDictionary<NSString *, NSMutableArray<NSNumber *> *> *const durationsByClipName =
    [NSMutableDictionary dictionary];
  NSMutableArray<NSString *> *const clipNames = [NSMutableArray array];
  [rootNode enumerateHierarchyUsingBlock:^(SCNNode *node, BOOL *stop) {
    for (NSString *key in node.animationKeys) {
      SCNAnimationPlayer *const existingPlayer = [node animationPlayerForKey:key];
      SCNAnimation *const animation = [existingPlayer.animation copy];
      if (animation == nil) {
        continue;
      }

      animation.usesSceneTimeBase = NO;
      animation.repeatCount = 1.0;
      animation.removedOnCompletion = NO;
      animation.fillsForward = YES;
      animation.timeOffset = 0;

      SCNAnimationPlayer *const player = [SCNAnimationPlayer animationPlayerWithAnimation:animation];
      [node removeAnimationForKey:key blendOutDuration:0];
      [node addAnimationPlayer:player forKey:key];
      [player play];
      player.speed = 0;
      player.paused = NO;
      player.blendFactor = 0;

      NSString *const clipName = DRAnimationClipNameForKey(key);
      NSMutableArray<SCNAnimationPlayer *> *players = playersByClipName[clipName];
      NSMutableArray<NSNumber *> *durations = durationsByClipName[clipName];
      if (players == nil || durations == nil) {
        players = [NSMutableArray array];
        durations = [NSMutableArray array];
        playersByClipName[clipName] = players;
        durationsByClipName[clipName] = durations;
        [clipNames addObject:clipName];
      }
      [players addObject:player];
      [durations addObject:@(animation.duration)];
    }
  }];

  NSMutableArray<DRView3DModelAnimationClip *> *const clips = [NSMutableArray arrayWithCapacity:clipNames.count];
  for (NSString *clipName in clipNames) {
    DRView3DModelAnimationClip *const clip =
      [[DRView3DModelAnimationClip alloc] initWithName:clipName
                                               players:playersByClipName[clipName]
                                             durations:durationsByClipName[clipName]];
    [clips addObject:clip];
  }
  _clips = [clips copy];
  _playheads.resize(_clips.count, 0.0);
  for (SCNAnimationPlayer *player in _clips.firstObject.players) {
    player.blendFactor = 1.0;
  }
  _playing = YES;
  _looping = YES;
  _rate = 1.0;
  return self;
}

- (void)applyDescriptor:(DRView3DModelDescriptor *)descriptor
{
  const NSUInteger animationIndex = DRClampedAnimationIndex(descriptor.animationIndex, _clips.count);
  if (_animationIndex != animationIndex) {
    for (NSUInteger index = 0; index < _clips.count; index++) {
      const CGFloat blendFactor = index == animationIndex ? 1.0 : 0.0;
      for (SCNAnimationPlayer *player in _clips[index].players) {
        player.blendFactor = blendFactor;
      }
    }
    _animationIndex = animationIndex;
    _playheads[_animationIndex] = 0.0;
  }
  _playing = descriptor.isPlaying;
  _looping = descriptor.isLooping;
  _scrubbing = descriptor.isScrubbing;
  _scrubTime = DRFiniteOrDefault(descriptor.scrubTime, 0.0);
  _rate = DRFiniteOrDefault(descriptor.rate, 1.0);
}

- (void)updateAtTime:(CFTimeInterval)time
{
  const CFTimeInterval finiteTime = DRFiniteOrDefault(time, 0.0);
  const CFTimeInterval delta = _hasLastUpdateTime ? std::max(finiteTime - _lastUpdateTime, 0.0) : 0.0;
  _lastUpdateTime = finiteTime;
  _hasLastUpdateTime = YES;

  if (_clips.count == 0) {
    return;
  }
  DRView3DModelAnimationClip *const clip = _clips[_animationIndex];
  const double duration = clip.duration;
  if (!std::isfinite(duration) || duration <= 0) {
    return;
  }

  double playhead = _playheads[_animationIndex];
  if (_scrubbing) {
    playhead = std::clamp(_scrubTime, 0.0, duration);
  } else if (_playing) {
    playhead += delta * _rate;
    if (!std::isfinite(playhead)) {
      playhead = 0;
    }
    playhead = _looping ? DRPositiveModulo(playhead, duration) : std::clamp(playhead, 0.0, duration);
  }
  _playheads[_animationIndex] = playhead;
  const NSUInteger count = std::min(clip.players.count, clip.durations.count);
  for (NSUInteger index = 0; index < count; index++) {
    const double trackDuration = clip.durations[index].doubleValue;
    if (!std::isfinite(trackDuration) || trackDuration <= 0) {
      continue;
    }
    clip.players[index].animation.timeOffset = std::clamp(playhead, 0.0, trackDuration);
  }
}

// Scrubbing excluded: a scrub moves only on a descriptor change, which
// schedules its own frame.
- (BOOL)isAdvancing
{
  if (_clips.count == 0 || _scrubbing || !_playing || _rate == 0.0) {
    return NO;
  }

  const double duration = _clips[_animationIndex].duration;
  if (!std::isfinite(duration) || duration <= 0) {
    return NO;
  }
  if (_looping) {
    return YES;
  }

  const double playhead = _playheads[_animationIndex];
  return _rate > 0.0 ? (playhead < duration) : (playhead > 0.0);
}

@end

@implementation DRView3DNodeDescriptor

- (instancetype)initWithPosition:(diamond::engine::FloatVec3)position
                        rotation:(diamond::engine::FloatVec3)rotation
                           scale:(diamond::engine::FloatVec3)scale
                         opacity:(diamond::engine::Float)opacity
                           setup:(BOOL)setup
                childDescriptors:(NSArray<DRView3DNodeDescriptor *> *)childDescriptors
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _position = position;
  _rotation = rotation;
  _scale = scale;
  _opacity = opacity;
  _setup = setup;
  _childDescriptors = [childDescriptors copy];
  return self;
}

- (id)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }

  // Exact class, not isKindOfClass:, so base and subclass stay symmetric.
  if ([self class] != [object class]) {
    return NO;
  }

  DRView3DNodeDescriptor *const other = object;
  return _position == other.position && _rotation == other.rotation && _scale == other.scale &&
    _opacity == other.opacity && _setup == other.setup &&
    (_childDescriptors == other.childDescriptors || [_childDescriptors isEqualToArray:other.childDescriptors]);
}

- (NSUInteger)hash
{
  return @(static_cast<double>(_position.x)).hash ^ @(static_cast<double>(_position.y)).hash ^
    @(static_cast<double>(_position.z)).hash ^ @(static_cast<double>(_rotation.x)).hash ^
    @(static_cast<double>(_rotation.y)).hash ^ @(static_cast<double>(_rotation.z)).hash ^
    @(static_cast<double>(_scale.x)).hash ^ @(static_cast<double>(_scale.y)).hash ^
    @(static_cast<double>(_scale.z)).hash ^ @(_opacity).hash ^ @(_setup).hash ^ _childDescriptors.hash;
}

@end

@implementation DRView3DModelDescriptor

- (instancetype)initWithModelURL:(nullable NSURL *)modelURL
                        position:(diamond::engine::FloatVec3)position
                        rotation:(diamond::engine::FloatVec3)rotation
                           scale:(diamond::engine::FloatVec3)scale
                     setupOffset:(diamond::engine::FloatVec3)setupOffset
                   setupRotation:(diamond::engine::FloatVec3)setupRotation
                      setupScale:(diamond::engine::Float)setupScale
                setupOrientation:(NSInteger)setupOrientation
                  animationIndex:(diamond::engine::Integer)animationIndex
                         playing:(BOOL)playing
                         looping:(BOOL)looping
                       scrubbing:(BOOL)scrubbing
                       scrubTime:(diamond::engine::Float)scrubTime
                            rate:(diamond::engine::Float)rate
                         opacity:(diamond::engine::Float)opacity
                           setup:(BOOL)setup
                childDescriptors:(NSArray<DRView3DNodeDescriptor *> *)childDescriptors
{
  self = [super initWithPosition:position
                        rotation:rotation
                           scale:scale
                         opacity:opacity
                           setup:setup
                childDescriptors:childDescriptors];
  if (!self) {
    return nil;
  }

  _modelURL = [modelURL copy];
  _setupOffset = setupOffset;
  _setupRotation = setupRotation;
  _setupScale = setupScale;
  _setupOrientation = setupOrientation;
  _animationIndex = animationIndex;
  _playing = playing;
  _looping = looping;
  _scrubbing = scrubbing;
  _scrubTime = scrubTime;
  _rate = rate;
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }

  if (![object isKindOfClass:[DRView3DModelDescriptor class]] || ![super isEqual:object]) {
    return NO;
  }

  DRView3DModelDescriptor *const other = object;
  return (_modelURL == other.modelURL || [_modelURL isEqual:other.modelURL]) && _setupOffset == other.setupOffset &&
    _setupRotation == other.setupRotation && _setupScale == other.setupScale &&
    _setupOrientation == other.setupOrientation && _animationIndex == other.animationIndex &&
    _playing == other.playing && _looping == other.looping && _scrubbing == other.scrubbing &&
    _scrubTime == other.scrubTime && _rate == other.rate;
}

- (NSUInteger)hash
{
  return super.hash ^ _modelURL.hash ^ @(static_cast<double>(_setupOffset.x)).hash ^
    @(static_cast<double>(_setupOffset.y)).hash ^ @(static_cast<double>(_setupOffset.z)).hash ^
    @(static_cast<double>(_setupRotation.x)).hash ^ @(static_cast<double>(_setupRotation.y)).hash ^
    @(static_cast<double>(_setupRotation.z)).hash ^ @(_setupScale).hash ^ @(_setupOrientation).hash ^
    @(_animationIndex).hash ^ @(_playing).hash ^ @(_looping).hash ^ @(_scrubbing).hash ^ @(_scrubTime).hash ^
    @(_rate).hash;
}

@end

@implementation DRView3DLayer {
  SCNRenderer *_renderer;
  SCNScene *_Nullable _scene;
  SCNNode *_Nullable _cameraNode;
  NSArray<DRView3DNodeDescriptor *> *_Nullable _nodeDescriptors;
  NSArray<DRView3DNodeDescriptor *> *_Nullable _flatNodeDescriptors;
  NSArray<SCNNode *> *_Nullable _sceneNodes;
  NSArray<DRView3DModelDescriptor *> *_Nullable _modelDescriptors;
  NSArray<SCNNode *> *_Nullable _setupGuideNodes;
  NSArray<DRView3DModelPlaybackState *> *_Nullable _modelPlaybackStates;
  BOOL _hasPendingAnimationFrame;
  id<MTLCommandQueue> _commandQueue;
  id<MTLTexture> _depthTexture;
  dispatch_queue_t _loadQueue;
  // Relaxed is enough: it only cancels obsolete work, publishing nothing.
  std::atomic<NSUInteger> _loadGeneration;
  BOOL _imageBasedLightingNeedsApply;
}

SYNTHESIZE_LAYER_STORAGE_PROTOCOL();

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  id<MTLDevice> device = MTLCreateSystemDefaultDevice();
  if (device == nil) {
    return nil;
  }

  [self setDevice:device];
  [self setOpaque:NO];
  if (@available(iOS 16.0, *)) {
    [self setWantsExtendedDynamicRangeContent:YES];
  }
  [self setPixelFormat:MTLPixelFormatRGBA16Float];
  CGColorSpaceRef colorspace = CGColorSpaceCreateWithName(kCGColorSpaceExtendedSRGB);
  [self setColorspace:colorspace];
  CGColorSpaceRelease(colorspace);
  [self setFramebufferOnly:NO];
  _imageBasedLightingEnabled = kDefaultImageBasedLightingEnabled;
  _imageBasedLightingIntensity = kDefaultImageBasedLightingIntensity;
  _showImageBasedLightingBackground = NO;
  _imageBasedLightingNeedsApply = YES;
  _fieldOfView = kDefaultFieldOfView;
  _cameraNear = kDefaultCameraNear;
  _cameraFar = kDefaultCameraFar;
  _cameraProjectionType = kDefaultCameraProjectionType;
  _cameraPosition = {kDefaultCameraPositionX, kDefaultCameraPositionY, kDefaultCameraPositionZ};
  _cameraRotation = {kDefaultCameraRotationX, kDefaultCameraRotationY, kDefaultCameraRotationZ};

  _commandQueue = [device newCommandQueue];
  _renderer = [SCNRenderer rendererWithDevice:device options:nil];
  _renderer.playing = YES;
  _loadGeneration.store(0, std::memory_order_relaxed);
  _loadQueue = dispatch_queue_create("com.meta.diamond.DRView3DLayer.load", DISPATCH_QUEUE_SERIAL);
  dispatch_set_target_queue(_loadQueue, dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0));

  SCNScene *const scene = [SCNScene scene];
  const DRScenePreparationResult preparationResult = DRPrepareSceneForRendering(scene);
  _scene = scene;
  _cameraNode = preparationResult.cameraNode;
  _renderer.scene = scene;
  _renderer.pointOfView = preparationResult.cameraNode;

  return self;
}

- (void)_loadSceneFromNodeDescriptors:(NSArray<DRView3DNodeDescriptor *> *)nodeDescriptors
{
  if (_loadQueue == nil) {
    return;
  }

  const NSUInteger generation = _loadGeneration.fetch_add(1, std::memory_order_relaxed) + 1;
  NSArray<DRView3DNodeDescriptor *> *const descriptors = [nodeDescriptors copy];

  auto __weak weakSelf = self;
  BOOL (^loadGenerationIsCurrent)(void) = ^BOOL {
    auto strongSelf = weakSelf;
    return strongSelf != nil && generation == strongSelf->_loadGeneration.load(std::memory_order_relaxed);
  };
  dispatch_async(_loadQueue, ^{
    SCNScene *scene = [SCNScene scene];
    NSMutableArray<SCNNode *> *const sceneNodes = [NSMutableArray array];
    NSMutableArray<SCNNode *> *const setupGuideNodes = [NSMutableArray array];
    SCNNode *const setupGuidesRoot = [SCNNode node];
    [scene.rootNode addChildNode:setupGuidesRoot];
    NSMutableArray<DRView3DModelPlaybackState *> *const playbackStates = [NSMutableArray array];
    NSMutableDictionary<NSURL *, NSArray<SCNNode *> *> *const childNodesByModelURL = [NSMutableDictionary dictionary];

    __block __weak SCNNode *_Nullable (^weakBuildNode)(DRView3DNodeDescriptor *);
    SCNNode *_Nullable (^buildNode)(DRView3DNodeDescriptor *) = ^SCNNode *_Nullable(DRView3DNodeDescriptor *descriptor)
    {
      if (!loadGenerationIsCurrent()) {
        return nil;
      }

      SCNNode *const node = [SCNNode node];
      [sceneNodes addObject:node];

      SCNNode *const setupGuideNode = DRSetupGuideNode();
      setupGuideNode.hidden = !descriptor.isSetup;
      [setupGuidesRoot addChildNode:setupGuideNode];
      [setupGuideNodes addObject:setupGuideNode];

      SCNNode *const contentsNode = [SCNNode node];
      contentsNode.name = kDRView3DModelContentsNodeName;
      [node addChildNode:contentsNode];

      if ([descriptor isKindOfClass:[DRView3DModelDescriptor class]]) {
        DRView3DModelDescriptor *const modelDescriptor = (DRView3DModelDescriptor *)descriptor;
        DRApplyModelDescriptorToNode(modelDescriptor, node);

        NSURL *const modelURL = modelDescriptor.modelURL;
        if (modelURL != nil) {
          NSArray<SCNNode *> *childNodes = childNodesByModelURL[modelURL];
          if (childNodes == nil) {
            NSError *error = nil;
            SCNScene *modelScene = [SCNScene sceneWithURL:modelURL options:DRSceneLoadingOptions() error:&error];
            if (!loadGenerationIsCurrent()) {
              return nil;
            }

            if (modelScene == nil) {
              DEReportWarning(@"DRView3DLayer: Failed to load child scene from %@: %@", modelURL, error);
              childNodes = @[];
            } else {
              childNodes = [modelScene.rootNode.childNodes copy];
            }
            childNodesByModelURL[modelURL] = childNodes;
          }

          for (SCNNode *childNode in childNodes) {
            SCNNode *const clonedChildNode = [childNode clone];
            if (clonedChildNode != nil) {
              [contentsNode addChildNode:clonedChildNode];
            }
          }
        }

        DRView3DModelPlaybackState *const playbackState =
          [[DRView3DModelPlaybackState alloc] initWithRootNode:contentsNode];
        [playbackState applyDescriptor:modelDescriptor];
        [playbackStates addObject:playbackState];
      } else {
        DRApplyNodeDescriptorToNode(descriptor, node);
      }

      for (DRView3DNodeDescriptor *childDescriptor in descriptor.childDescriptors) {
        SCNNode *_Nullable (^strongBuildNode)(DRView3DNodeDescriptor *) = weakBuildNode;
        SCNNode *const childNode = strongBuildNode(childDescriptor);
        if (childNode == nil) {
          return nil;
        }
        [contentsNode addChildNode:childNode];
      }
      return node;
    };
    weakBuildNode = buildNode;

    for (DRView3DNodeDescriptor *descriptor in descriptors) {
      SCNNode *const node = buildNode(descriptor);
      if (node == nil) {
        return;
      }
      [scene.rootNode addChildNode:node];
    }

    const DRScenePreparationResult preparationResult = DRPrepareSceneForRendering(scene);
    if (!loadGenerationIsCurrent()) {
      return;
    }
    auto strongSelfForPrepare = weakSelf;
    if (strongSelfForPrepare == nil) {
      return;
    }
    SCNRenderer *renderer = strongSelfForPrepare->_renderer;
    if (renderer == nil) {
      return;
    }
    [renderer prepareObject:scene
           shouldAbortBlock:^BOOL {
             return !loadGenerationIsCurrent();
           }];
    if (!loadGenerationIsCurrent()) {
      return;
    }

    dispatch_async(dispatch_get_main_queue(), ^{
      auto strongSelf = weakSelf;
      if (strongSelf == nil || generation != strongSelf->_loadGeneration.load(std::memory_order_relaxed)) {
        return;
      }

      strongSelf->_scene = scene;
      // A replacement scene carries no environment, so lighting must reapply.
      strongSelf->_imageBasedLightingNeedsApply = YES;
      strongSelf->_cameraNode = preparationResult.cameraNode;
      [strongSelf _updateFlattenedDescriptorCachesFrom:strongSelf->_nodeDescriptors ?: descriptors];
      strongSelf->_sceneNodes = [sceneNodes copy];
      strongSelf->_setupGuideNodes = [setupGuideNodes copy];
      strongSelf->_modelPlaybackStates = [playbackStates copy];
      strongSelf->_renderer.scene = scene;
      strongSelf->_renderer.pointOfView = preparationResult.cameraNode;
      [strongSelf _applyNodeDescriptorTransforms];
      [strongSelf _applyModelDescriptorPlayback];
      [strongSelf setNeedsLayout];
    });
  });
}

- (void)setNodeDescriptors:(nullable NSArray<DRView3DNodeDescriptor *> *)nodeDescriptors
{
  if (_nodeDescriptors == nodeDescriptors || [_nodeDescriptors isEqualToArray:nodeDescriptors]) {
    return;
  }

  NSArray<DRView3DNodeDescriptor *> *const previousDescriptors = _nodeDescriptors;
  _nodeDescriptors = [nodeDescriptors copy];

  if (_nodeDescriptors == nil) {
    _flatNodeDescriptors = nil;
    _sceneNodes = nil;
    _modelDescriptors = nil;
    _setupGuideNodes = nil;
    _modelPlaybackStates = nil;
    [self _loadSceneFromNodeDescriptors:@[]];
    return;
  }

  // `_scene == nil` also forces a load: a generation-invalidated load leaves
  // descriptors with no scene behind them.
  if (!DRNodeDescriptorTopologiesEqual(previousDescriptors, _nodeDescriptors) || _scene == nil) {
    _flatNodeDescriptors = nil;
    _sceneNodes = nil;
    _modelDescriptors = nil;
    _setupGuideNodes = nil;
    _modelPlaybackStates = nil;
    [self _loadSceneFromNodeDescriptors:_nodeDescriptors];
    return;
  }

  [self _updateFlattenedDescriptorCachesFrom:_nodeDescriptors];
  [self _applyNodeDescriptorTransforms];
  [self _applyModelDescriptorPlayback];
  [self _requestRender];
}

- (void)_updateFlattenedDescriptorCachesFrom:(NSArray<DRView3DNodeDescriptor *> *)descriptors
{
  NSMutableArray<DRView3DNodeDescriptor *> *const flatNodeDescriptors = [NSMutableArray array];
  DRFlattenNodeDescriptors(descriptors, flatNodeDescriptors);
  _flatNodeDescriptors = [flatNodeDescriptors copy];

  NSMutableArray<DRView3DModelDescriptor *> *const flatModelDescriptors = [NSMutableArray array];
  DRFlattenModelDescriptors(descriptors, flatModelDescriptors);
  _modelDescriptors = [flatModelDescriptors copy];
}

- (void)_applyNodeDescriptorTransforms
{
  if (_flatNodeDescriptors == nil || _sceneNodes == nil) {
    return;
  }

  const NSUInteger count = std::min(_flatNodeDescriptors.count, _sceneNodes.count);
  for (NSUInteger index = 0; index < count; index++) {
    DRView3DNodeDescriptor *const descriptor = _flatNodeDescriptors[index];
    SCNNode *const node = _sceneNodes[index];
    DRView3DModelDescriptor *const modelDescriptor = DESafeCastToClass(descriptor, DRView3DModelDescriptor);
    if (modelDescriptor) {
      DRApplyModelDescriptorToNode(modelDescriptor, node);
    } else {
      DRApplyNodeDescriptorToNode(descriptor, node);
    }
  }

  const NSUInteger guideCount = std::min(count, _setupGuideNodes.count);
  for (NSUInteger index = 0; index < guideCount; index++) {
    DRView3DNodeDescriptor *const descriptor = _flatNodeDescriptors[index];
    SCNNode *const node = _sceneNodes[index];
    SCNNode *const guideNode = _setupGuideNodes[index];
    guideNode.hidden = !descriptor.isSetup;
    guideNode.simdPosition = node.presentationNode.simdWorldPosition;
    guideNode.simdOrientation = node.presentationNode.simdWorldOrientation;
  }
}

- (void)_updateSetupGuideScaleForRenderTargetSize:(CGSize)renderTargetSize
{
  if (_cameraNode.camera == nil || _sceneNodes == nil || _setupGuideNodes == nil || renderTargetSize.width <= 0.0 ||
      renderTargetSize.height <= 0.0) {
    return;
  }

  SCNCamera *const camera = _cameraNode.camera;
  const BOOL projectsHorizontally = camera.projectionDirection == SCNCameraProjectionDirectionHorizontal;
  const CGFloat viewportLength = projectsHorizontally ? renderTargetSize.width : renderTargetSize.height;
  const CGFloat targetPixelLength = kSetupGuideScreenLength * std::max(self.contentsScale, 1.0);

  const NSUInteger count = std::min(_sceneNodes.count, _setupGuideNodes.count);
  for (NSUInteger index = 0; index < count; index++) {
    SCNNode *const sceneNode = _sceneNodes[index].presentationNode;
    SCNNode *const guideNode = _setupGuideNodes[index];
    if (guideNode.hidden) {
      continue;
    }

    double visibleWorldLength = camera.orthographicScale;
    if (!camera.usesOrthographicProjection) {
      const simd_float3 cameraSpacePosition =
        [_cameraNode.presentationNode simdConvertPosition:sceneNode.simdWorldPosition fromNode:nil];
      const double depth = std::max(-cameraSpacePosition.z, 0.001f);
      const double fieldOfViewRadians = camera.fieldOfView * M_PI / 180.0;
      visibleWorldLength = 2.0 * depth * std::tan(fieldOfViewRadians * 0.5);
    }

    const double guideScale =
      std::clamp(visibleWorldLength * targetPixelLength / (viewportLength * kSetupGuideLength), 0.0001, 1000000.0);
    guideNode.simdScale = simd_make_float3(guideScale, guideScale, guideScale);
  }
}

- (void)_applyModelDescriptorPlayback
{
  if (_modelDescriptors == nil || _modelPlaybackStates == nil) {
    return;
  }

  const NSUInteger count = std::min(_modelDescriptors.count, _modelPlaybackStates.count);
  for (NSUInteger index = 0; index < count; index++) {
    [_modelPlaybackStates[index] applyDescriptor:_modelDescriptors[index]];
  }
}

- (void)_updateModelPlaybackAtTime:(CFTimeInterval)time
{
  for (DRView3DModelPlaybackState *state in _modelPlaybackStates) {
    [state updateAtTime:time];
  }
}

- (BOOL)_hasAdvancingModelPlayback
{
  for (DRView3DModelPlaybackState *state in _modelPlaybackStates) {
    if (state.isAdvancing) {
      return YES;
    }
  }
  return NO;
}

- (void)_requestRender
{
  [self setNeedsLayout];
}

// Change-driven, not per-frame: assigning contents rebuilds the irradiance
// convolution.
- (void)_applyImageBasedLightingSettings
{
  if (_scene == nil || !_imageBasedLightingNeedsApply) {
    return;
  }
  _imageBasedLightingNeedsApply = NO;

  if (!_imageBasedLightingEnabled) {
    _scene.lightingEnvironment.contents = nil;
    _scene.lightingEnvironment.intensity = 0.0;
    _scene.background.contents = nil;
    return;
  }

  id environmentContents = DRResolvedImageBasedLightingContents(_imageBasedLightingImage);

  _scene.lightingEnvironment.contents = environmentContents;
  _scene.lightingEnvironment.intensity =
    DRClampedFinite(_imageBasedLightingIntensity, kDefaultImageBasedLightingIntensity, 0.0, 100000.0);
  _scene.background.contents = _showImageBasedLightingBackground ? environmentContents : nil;
}

- (void)setImageBasedLightingEnabled:(BOOL)imageBasedLightingEnabled
{
  if (_imageBasedLightingEnabled == imageBasedLightingEnabled) {
    return;
  }

  _imageBasedLightingEnabled = imageBasedLightingEnabled;
  _imageBasedLightingNeedsApply = YES;
  [self _requestRender];
}

- (void)setImageBasedLightingImage:(nullable DRImage *)imageBasedLightingImage
{
  if (_imageBasedLightingImage == imageBasedLightingImage) {
    return;
  }

  _imageBasedLightingImage = imageBasedLightingImage;
  _imageBasedLightingNeedsApply = YES;
  [self _requestRender];
}

- (void)setImageBasedLightingIntensity:(double)imageBasedLightingIntensity
{
  if (_imageBasedLightingIntensity == imageBasedLightingIntensity) {
    return;
  }

  _imageBasedLightingIntensity = imageBasedLightingIntensity;
  _imageBasedLightingNeedsApply = YES;
  [self _requestRender];
}

- (void)setShowImageBasedLightingBackground:(BOOL)showImageBasedLightingBackground
{
  if (_showImageBasedLightingBackground == showImageBasedLightingBackground) {
    return;
  }

  _showImageBasedLightingBackground = showImageBasedLightingBackground;
  _imageBasedLightingNeedsApply = YES;
  [self _requestRender];
}

- (simd_quatf)_quaternionForCameraRotation
{
  return DRQuaternionForCameraRotation(_cameraRotation);
}

- (void)_applyCameraTransformSettings
{
  if (_cameraNode == nil) {
    return;
  }

  const float x = DRFiniteFloatOrDefault(_cameraPosition.x, kDefaultCameraPositionX);
  const float y = DRFiniteFloatOrDefault(_cameraPosition.y, kDefaultCameraPositionY);
  const float z = DRFiniteFloatOrDefault(_cameraPosition.z, kDefaultCameraPositionZ);

  _cameraNode.simdPosition = simd_make_float3(x, y, z);
  _cameraNode.simdOrientation = [self _quaternionForCameraRotation];
}

- (void)_applyCameraProjectionSettings
{
  if (_cameraNode.camera == nil) {
    return;
  }

  SCNCamera *camera = _cameraNode.camera;
  const double nearDistance = DRFiniteOrDefault(_cameraNear, kDefaultCameraNear);
  const double farDistance = DRFiniteOrDefault(_cameraFar, kDefaultCameraFar);
  const BOOL usesOrthographicProjection =
    DRClampedInteger(_cameraProjectionType,
                     DRView3DCameraProjectionTypePerspective,
                     DRView3DCameraProjectionTypeOrthographic) == DRView3DCameraProjectionTypeOrthographic;

  camera.usesOrthographicProjection = usesOrthographicProjection;
  if (usesOrthographicProjection) {
    camera.orthographicScale = std::max(DRFiniteOrDefault(_fieldOfView, kDefaultFieldOfView), 0.001);
  } else {
    camera.fieldOfView = DRClampedFinite(_fieldOfView, kDefaultFieldOfView, 1.0, 179.0);
  }
  if (nearDistance == 0.0 && farDistance == 0.0) {
    camera.automaticallyAdjustsZRange = YES;
  } else {
    const double explicitNear = nearDistance > 0.0 ? nearDistance : 1.0;
    double explicitFar = farDistance > 0.0 ? farDistance : 100.0;
    if (explicitFar <= explicitNear) {
      explicitFar = explicitNear + 1.0;
    }

    camera.automaticallyAdjustsZRange = NO;
    camera.zNear = explicitNear;
    camera.zFar = explicitFar;
  }
}

- (void)setFieldOfView:(double)fieldOfView
{
  if (_fieldOfView == fieldOfView) {
    return;
  }

  _fieldOfView = fieldOfView;
  [self _requestRender];
}

- (void)setCameraNear:(double)cameraNear
{
  if (_cameraNear == cameraNear) {
    return;
  }

  _cameraNear = cameraNear;
  [self _requestRender];
}

- (void)setCameraFar:(double)cameraFar
{
  if (_cameraFar == cameraFar) {
    return;
  }

  _cameraFar = cameraFar;
  [self _requestRender];
}

- (void)setCameraProjectionType:(NSInteger)cameraProjectionType
{
  if (_cameraProjectionType == cameraProjectionType) {
    return;
  }

  _cameraProjectionType = cameraProjectionType;
  [self _requestRender];
}

- (void)setCameraPosition:(diamond::engine::FloatVec3)cameraPosition
{
  if (_cameraPosition == cameraPosition) {
    return;
  }

  _cameraPosition = cameraPosition;
  [self _requestRender];
}

- (void)setCameraRotation:(diamond::engine::FloatVec3)cameraRotation
{
  if (_cameraRotation == cameraRotation) {
    return;
  }

  _cameraRotation = cameraRotation;
  [self _requestRender];
}

- (void)_updateDepthTextureIfNeededForRenderTargetSize:(CGSize)renderTargetSize
{
  if (renderTargetSize.width <= 0 || renderTargetSize.height <= 0) {
    return;
  }

  if (_depthTexture != nil && _depthTexture.width == (NSUInteger)renderTargetSize.width &&
      _depthTexture.height == (NSUInteger)renderTargetSize.height) {
    return;
  }

  MTLTextureDescriptor *descriptor =
    [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatDepth32Float
                                                       width:(NSUInteger)renderTargetSize.width
                                                      height:(NSUInteger)renderTargetSize.height
                                                   mipmapped:NO];
  descriptor.usage = MTLTextureUsageRenderTarget;
  descriptor.storageMode = MTLStorageModePrivate;
  _depthTexture = [self.device newTextureWithDescriptor:descriptor];
  _depthTexture.label = @"DRView3DLayer Depth";
}

- (void)_updateProjectionDirectionForDrawableSize:(CGSize)drawableSize
{
  if (_cameraNode == nil) {
    return;
  }

  SCNCamera *camera = _cameraNode.camera;
  const SCNCameraProjectionDirection projectionDirection = drawableSize.width > drawableSize.height
    ? SCNCameraProjectionDirectionHorizontal
    : SCNCameraProjectionDirectionVertical;

  if (camera.projectionDirection == projectionDirection) {
    return;
  }

  camera.projectionDirection = projectionDirection;
}

- (void)_applySceneSettingsForRenderTargetSize:(CGSize)renderTargetSize
{
  [SCNTransaction begin];
  [SCNTransaction setAnimationDuration:0];
  [self _applyImageBasedLightingSettings];
  [self _applyNodeDescriptorTransforms];
  [self _applyCameraTransformSettings];
  [self _applyCameraProjectionSettings];
  [self _updateProjectionDirectionForDrawableSize:renderTargetSize];
  [self _updateSetupGuideScaleForRenderTargetSize:renderTargetSize];
  [SCNTransaction commit];
}

- (void)layoutSublayers
{
  [super layoutSublayers];

  const CGSize boundsSize = self.bounds.size;
  const CGFloat scale = self.contentsScale;
  if (boundsSize.width <= 0 || boundsSize.height <= 0 || scale <= 0) {
    return;
  }

  self.drawableSize = CGSizeMake(boundsSize.width * scale, boundsSize.height * scale);

  if (_scene == nil || _renderer == nil || _commandQueue == nil) {
    return;
  }

  id<CAMetalDrawable> drawable = [self nextDrawable];
  if (drawable == nil) {
    return;
  }

  const CGSize renderTargetSize = CGSizeMake(drawable.texture.width, drawable.texture.height);
  [self _updateDepthTextureIfNeededForRenderTargetSize:renderTargetSize];
  if (_depthTexture == nil) {
    return;
  }

  MTLRenderPassDescriptor *passDescriptor = [MTLRenderPassDescriptor renderPassDescriptor];
  passDescriptor.colorAttachments[0].texture = drawable.texture;
  passDescriptor.colorAttachments[0].loadAction = MTLLoadActionClear;
  passDescriptor.colorAttachments[0].storeAction = MTLStoreActionStore;
  passDescriptor.colorAttachments[0].clearColor = MTLClearColorMake(0.0, 0.0, 0.0, 0.0);
  passDescriptor.depthAttachment.texture = _depthTexture;
  passDescriptor.depthAttachment.loadAction = MTLLoadActionClear;
  passDescriptor.depthAttachment.storeAction = MTLStoreActionDontCare;
  passDescriptor.depthAttachment.clearDepth = 1.0;

  id<MTLCommandBuffer> commandBuffer = [_commandQueue commandBuffer];
  if (commandBuffer == nil) {
    return;
  }

  [self _applySceneSettingsForRenderTargetSize:renderTargetSize];
  const CFTimeInterval renderTime = CACurrentMediaTime();
  [self _updateModelPlaybackAtTime:renderTime];
  const CGRect viewport = CGRectMake(0, 0, renderTargetSize.width, renderTargetSize.height);
  [_renderer renderAtTime:renderTime viewport:viewport commandBuffer:commandBuffer passDescriptor:passDescriptor];

  [commandBuffer presentDrawable:drawable];
  [commandBuffer commit];

  // `setNeedsLayout` here would be serviced inside this same CoreAnimation
  // commit and re-enter `nextDrawable` with no drawable free.
  if (!_hasPendingAnimationFrame && [self _hasAdvancingModelPlayback]) {
    _hasPendingAnimationFrame = YES;
    auto __weak weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, kAnimationFrameInterval), dispatch_get_main_queue(), ^{
      auto strongSelf = weakSelf;
      if (strongSelf == nil) {
        return;
      }
      strongSelf->_hasPendingAnimationFrame = NO;
      [strongSelf setNeedsLayout];
    });
  }
}

@end

NS_ASSUME_NONNULL_END
