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

#ifndef DE_DECanvasStateManipulationView_h
#define DE_DECanvasStateManipulationView_h

#import <CanvasLib/DECanvasResponder.h>
#import <DEView/DEView.h>
#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>
#import <folly/container/F14Map.h>

@class DEComposition;
@class DECanvasComponentStyle;
@class DEDeviceInfo;
@class DEPortValuesManager;

// Responsible for rendering guides (lines) above states in canvas.
D_FINAL_CLASS
@interface DECanvasStateManipulationView : DEView

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE

- (instancetype)initWithFrame:(NSRect)frameRect NS_DESIGNATED_INITIALIZER;

// Canvas Responder
@property (nonatomic, weak) id<DECanvasResponder> canvasResponder;

// Graph Properties
@property (nonatomic, copy) DEComposition *composition;
@property (nullable, nonatomic, strong) DEPortValuesManager *portValuesManager;

// Canvas UI State
@property (nonatomic, assign) CGFloat zoomLevel;
@property (nonatomic, assign) BOOL stateIsBeingResized;
@property (nonatomic, copy) DECanvasComponentStyle *style;
@property (nonatomic, copy) DEDeviceInfo *device;
- (void)setCanvasStateFrames:(const folly::F14FastMap<DEIdentifier, CGRect> &)canvasStateFrames;
- (void)setNaturalSizesOfArtboards:(const folly::F14FastMap<DEIdentifier, CGSize> &)naturalSizesOfArtboards;

@end

#endif // DE_DECanvasStateManipulationView_h
