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

#import <Foundation/Foundation.h>
#import <QuartzCore/CAMetalLayer.h>

#import <RendererBase/DRCALayerReuseKey.h>
#import <RendererBase/DRCALayerStorageProtocol.h>
#import <Utils/DDefines.h>
#import <diamond/foundation/types.h>

NS_ASSUME_NONNULL_BEGIN

@class DRImage;

/// State shared by every node SceneKit renders inside a 3D Scene: its own
/// transform, opacity and children. Used directly for a node that is only a
/// placement -- a 3D Group -- and subclassed by node kinds that add content of
/// their own, such as `DRView3DModelDescriptor`.
@interface DRView3DNodeDescriptor : NSObject <NSCopying>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithPosition:(diamond::engine::FloatVec3)position
                        rotation:(diamond::engine::FloatVec3)rotation
                           scale:(diamond::engine::FloatVec3)scale
                         opacity:(diamond::engine::Float)opacity
                           setup:(BOOL)setup
                childDescriptors:(NSArray<DRView3DNodeDescriptor *> *)childDescriptors NS_DESIGNATED_INITIALIZER;

@property (nonatomic, readonly, assign) diamond::engine::FloatVec3 position;
@property (nonatomic, readonly, assign) diamond::engine::FloatVec3 rotation;
@property (nonatomic, readonly, assign) diamond::engine::FloatVec3 scale;
@property (nonatomic, readonly, assign) diamond::engine::Float opacity;
/// Whether this node is currently being positioned, showing a setup gizmo.
@property (nonatomic, readonly, getter=isSetup, assign) BOOL setup;
/// Nodes rendered as children of this node's SceneKit contents, positioned
/// relative to it so they can be transformed independently.
@property (nonatomic, readonly, copy) NSArray<DRView3DNodeDescriptor *> *childDescriptors;

@end

@interface DRView3DModelDescriptor : DRView3DNodeDescriptor

D_INIT_AND_NEW_UNAVAILABLE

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
                childDescriptors:(NSArray<DRView3DNodeDescriptor *> *)childDescriptors NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithPosition:(diamond::engine::FloatVec3)position
                        rotation:(diamond::engine::FloatVec3)rotation
                           scale:(diamond::engine::FloatVec3)scale
                         opacity:(diamond::engine::Float)opacity
                           setup:(BOOL)setup
                childDescriptors:(NSArray<DRView3DNodeDescriptor *> *)childDescriptors NS_UNAVAILABLE;

@property (nullable, nonatomic, readonly, copy) NSURL *modelURL;
@property (nonatomic, readonly, assign) diamond::engine::FloatVec3 setupOffset;
@property (nonatomic, readonly, assign) diamond::engine::FloatVec3 setupRotation;
@property (nonatomic, readonly, assign) diamond::engine::Float setupScale;
@property (nonatomic, readonly, assign) NSInteger setupOrientation;
@property (nonatomic, readonly, assign) diamond::engine::Integer animationIndex;
@property (nonatomic, readonly, getter=isPlaying, assign) BOOL playing;
@property (nonatomic, readonly, getter=isLooping, assign) BOOL looping;
@property (nonatomic, readonly, getter=isScrubbing, assign) BOOL scrubbing;
@property (nonatomic, readonly, assign) diamond::engine::Float scrubTime;
@property (nonatomic, readonly, assign) diamond::engine::Float rate;

@end

D_FINAL_CLASS

/// A Metal-backed layer that renders a 3D scene via SceneKit.
@interface DRView3DLayer : CAMetalLayer <DRCALayerStorageProtocol>

+ (instancetype)new NS_UNAVAILABLE;

- (instancetype)init NS_DESIGNATED_INITIALIZER;

/// The 3D child layers of this 3D Scene, as a composable tree rendered into
/// child SceneKit nodes. A 3D Scene has no content of its own; it all arrives
/// this way.
@property (nullable, nonatomic, copy) NSArray<DRView3DNodeDescriptor *> *nodeDescriptors;
@property (nullable, nonatomic, strong) DRImage *imageBasedLightingImage;
@property (nonatomic, assign) BOOL imageBasedLightingEnabled;
@property (nonatomic, assign) double imageBasedLightingIntensity;
@property (nonatomic, assign) BOOL showImageBasedLightingBackground;
@property (nonatomic, assign) double fieldOfView;
@property (nonatomic, assign) double cameraNear;
@property (nonatomic, assign) double cameraFar;
@property (nonatomic, assign) NSInteger cameraProjectionType;
@property (nonatomic, assign) diamond::engine::FloatVec3 cameraPosition;
@property (nonatomic, assign) diamond::engine::FloatVec3 cameraRotation;

@end

NS_ASSUME_NONNULL_END
