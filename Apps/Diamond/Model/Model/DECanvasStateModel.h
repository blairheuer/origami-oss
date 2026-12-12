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

#import <Model/DECanvasStateType.h>
#import <Model/DEIdentifier.h>
#import <diamond/foundation/defs.h>

@class DEDeviceInfo;

static const DEIdentifier DEViewerEvaluator = diamond::engine::IDViewerEvaluator;

static const DEIdentifier DECanvasEvaluator = diamond::engine::IDCanvasEvaluator;

@interface DECanvasStateModel : NSObject

+ (instancetype)modelWithName:(NSString *)name
                      stateID:(DEIdentifier)stateID
                    stateType:(DECanvasStateType)stateType
                      patchID:(DEIdentifier)patchID
         renderRootIdentifier:(DEIdentifier)renderRootIdentifier
                resizableSize:(CGSize)resizableSize
             absolutePosition:(CGPoint)absolutePosition;

@property (nonatomic, readonly, copy) NSString *name;

// Required
@property (nonatomic, readonly, assign) DEIdentifier stateID;

// Optional
@property (nonatomic, readonly, assign) CGSize resizableSize;

// Optional
@property (nonatomic, readonly, assign) CGPoint absolutePosition;

// Optional
@property (nonatomic, readonly, assign) DEIdentifier renderRootIdentifier;

// Runtime properties (not serialized)

/// The identifier for the patch that this state represents.
@property (nonatomic, readonly, assign) DEIdentifier patchID;

/// Whether this represents a screen in canvas.
@property (nonatomic, readonly, assign) BOOL isScreen;

/// Whether this represents an component in canvas.
@property (nonatomic, readonly, assign) BOOL isComponent;

/// The identifier for the Evalutor that evaluates this canvas state.
@property (nonatomic, readonly, assign) DEIdentifier evaluatorID;

/// Whether the state has a custom size override.
@property (nonatomic, readonly, assign) BOOL hasSizeOverride;

- (CGSize)canvasArtboardSizeWithDevice:(DEDeviceInfo *)device;

@end
