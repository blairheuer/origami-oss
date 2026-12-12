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

#import <DEDevice/DEDeviceInfo.h>
#import <EditorLib/DESemaphoreConstants.h>
#import <EditorLib/DESemaphoreWriterState.h>
#import <Model/DECommonPatches.h>
#import <Model/DEPatchModel.h>
#import <diamond/foundation/render_layer.h>

@class DESemaphoreWriterPatchSelection;
@class DESemaphoreWriterState;
@class DREditingLayerInfo;
using diamond::engine::PortTag;
using diamond::engine::RenderLayer;

@interface DESemaphoreLayerWriter ()

#pragma mark - Helper Properties/Methods

// Properties/methods useful to child classes when determining semaphore result.

@property (nonatomic, readonly, strong) DESemaphoreWriterPatchSelection *targetPatchSelection;
// If this layer is inside a component, the source patch will be the patch on the outside.
// Defaults to the current container if no source patch, so you can use it anywhere.
@property (nonatomic, readonly, strong) DESemaphoreWriterPatchSelection *sourcePatchSelection;
@property (nonatomic, readonly, assign) RenderLayer renderLayer;
@property (nonatomic, readonly, strong) DREditingLayerInfo *rendererInfo;
@property (nonatomic, readonly, strong) DESemaphoreWriterState *state;
@property (nonatomic, readonly, assign) CGFloat screenScale;
// scaleFactor factors in screenScale, scale from ancestor layers, and current layer scale.
@property (nonatomic, readonly, assign) CGVector scaleFactor;
// maxScaleFactor is the max of the scaleFactor dx/dy for cases where we do not know which to use.
@property (nonatomic, readonly, assign) CGFloat maxScaleFactor;
// Returns the value for the port with the tag, falling back to default.
- (DEValue *)valueForPortWithTag:(PortTag)portTag;
- (DEValue *)valueForPortWithTag:(PortTag)portTag onPatchSelection:(DESemaphoreWriterPatchSelection *)patchSelection;

#pragma mark - Required Child Properties

// Child classes must implement the following methods.

// Returns the Origami layer prototypes that this class knows how to transform into semaphore.
+ (NSArray<NSString *> *)supportedPrototypes;

// The semaphore layer type string. See kDESemaphoreLayerType* constants in DESemaphoreConstants.h.
@property (nonatomic, readonly, copy) NSString *semaphoreLayerType;

#pragma mark - Optional Child Override Properties

// The following methods can be overridden to change default layer writer behavior.

// Generic method that can be overridden to return any custom attributes.
@property (nonatomic, readonly, strong) NSDictionary *customAttributes;

@property (nonatomic, readonly, strong) NSDictionary<NSString *, id> *baseAttributes;
@property (nonatomic, readonly, copy) NSString *semaphoreLayerIdentifier;

@property (nonatomic, readonly, strong) NSDictionary *typeAttribute;

@property (nonatomic, readonly, strong) NSDictionary *nameAttribute;
@property (nonatomic, readonly, copy) NSString *semaphoreLayerName;

@property (nonatomic, readonly, strong) NSDictionary *frameAttribute;
@property (nonatomic, readonly, strong) NSDictionary *semaphoreFrame;
@property (nonatomic, readonly, assign) CGPoint frameOrigin;
@property (nonatomic, readonly, assign) CGSize frameSize;

@property (nonatomic, readonly, strong) NSDictionary *fillAttribute;
@property (nonatomic, readonly, strong) NSDictionary *semaphoreFill;

@property (nonatomic, readonly, strong) NSDictionary *cornerRadiusAttribute;
@property (nonatomic, readonly, strong) NSNumber *semaphoreCornerRadius;

@property (nonatomic, readonly, strong) NSDictionary *opacityAttribute;
@property (nonatomic, readonly, strong) NSNumber *semaphoreOpacity;

@property (nonatomic, readonly, strong) NSDictionary *borderAttribute;
@property (nonatomic, readonly, strong) NSDictionary *semaphoreBorder;

@property (nonatomic, readonly, strong) NSDictionary *shadowAttribute;
@property (nonatomic, readonly, strong) NSDictionary *semaphoreShadow;

@property (nonatomic, readonly, strong) NSDictionary *maskAttributes;

@property (nonatomic, readonly, strong) NSDictionary *layoutAttributes;
@property (nonatomic, readonly, strong) NSDictionary *semaphoreLayout;
@property (nonatomic, readonly, strong) NSDictionary *semaphoreLayoutMetadata;

@end

#pragma mark - Helpers

// Converts a FloatVec4 into the standard semaphore dictionary format for colors.
NSDictionary<NSString *, NSNumber *> *deSemaphoreWriterColor(diamond::engine::FloatVec4 vector);

// Converts a std::string into an NSString *.
NSString *deSemaphoreWriteString(std::string str);

// Converts a FloatVec2 into the standard semaphore dictionary format for points.
NSDictionary<NSString *, NSNumber *> *deSemaphoreWriterPoint(diamond::engine::FloatVec2 vector);

// Converts a FloatVec2 into the standard semaphore box array.
NSArray<NSNumber *> *deSemaphoreWriteBox(diamond::engine::FloatVec4 vector);
