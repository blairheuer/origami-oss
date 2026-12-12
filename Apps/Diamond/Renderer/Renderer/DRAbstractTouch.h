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

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

#import <RendererBase/DRDefines.h>
#import <diamond/foundation/PatchIndexPath.h>
#import <diamond/foundation/touch.h>

typedef NS_ENUM(UInt8, DRAbstractTouchCoordinates) {
  DRAbstractTouchCoordinatesPixels,
  DRAbstractTouchCoordinatesNormalized,
};

@class DEPatchIndexPathModel;
@class DRRenderStateInspector;

/**
 * "Abstract" touches are those processed as part of the Engine in Diamond. That means they can originate as clicks or trackpad touches on the mac, or as actual device touches from a connected device.
 * Abstract touches may be hit tested to a layer
 */
@interface DRAbstractTouch : NSObject <NSCopying>

+ (instancetype)touchWithPoint:(CGPoint)point
                         force:(CGFloat)force
                        button:(diamond::engine::MouseButton)button
                    identifier:(DRIdentifier)identifier
                     layerPath:(diamond::engine::PatchIndexPath)layerPath
                 layerLocation:(CGPoint)layerPoint
               ancestorTouches:(NSDictionary<NSNumber *, DRAbstractTouch *> *)ancestorTouches;

+ (instancetype)normalizedTouchWithPoint:(CGPoint)point
                                   force:(CGFloat)force
                                  button:(diamond::engine::MouseButton)button
                              identifier:(DRIdentifier)identifier;

+ (instancetype)touchForHitLayers:(NSArray<DEPatchIndexPathModel *> *)layers
                          atPoint:(CGPoint)point
                        withForce:(CGFloat)force
                           button:(diamond::engine::MouseButton)button
                  touchIdentifier:(DRIdentifier)touchIdentifier
                rendererInspector:(DRRenderStateInspector *)rendererInspector;

// Location in the window coordinate space of this touch
@property (nonatomic, readonly) CGPoint point;

// Force of the touch (range TBD). If not present, will be 1.0
@property (nonatomic, readonly) CGFloat force;

// Location in the coordinate space of the hit layerPatch (DRAbstractTouchCoordinatesPixels only)
@property (nonatomic, readonly) CGPoint layerLocation;

// A unique identifier for this touch, to distinguish it from other touches that may go down
@property (nonatomic, readonly) DRIdentifier identifier;

// The path to the layer that was touched.
- (const diamond::engine::PatchIndexPath &)layerPath;

// Ancestors of hit-tested patch that also have associated enabled interaction patches.
@property (nonatomic, readonly, copy) NSDictionary<NSNumber *, DRAbstractTouch *> *ancestorTouches;

// Is the location normalized to 0-1 or in pixels?
@property (nonatomic, readonly) DRAbstractTouchCoordinates coords;

// Button used for the touch, for trackpads and mouse could be a left or right button click
@property (nonatomic, readonly) diamond::engine::MouseButton button;

@end
