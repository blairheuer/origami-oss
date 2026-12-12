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

#ifndef DE_DECanvasStateViewController_h
#define DE_DECanvasStateViewController_h

#import <AppKit/AppKit.h>
#import <CanvasLib/DECanvasScreenView.h>
#import <Utils/DDefines.h>

@class DECanvasStateModel;
@class DEDeviceInfo;
@class DEEngineBridge;
@class DEPatchIndexPathModel;
@class DRRenderer;
@protocol DECanvasResponder;

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DECanvasStateViewController : NSViewController

D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

- (instancetype)init NS_DESIGNATED_INITIALIZER;

// State
@property (nonatomic, readwrite, assign) BOOL paused;

// Canvas UI State
- (void)setCanvasResponder:(id<DECanvasResponder>)canvasResponder;
- (void)setEngineBridge:(nullable DEEngineBridge *)engineBridge;
- (void)setZoomLevel:(CGFloat)zoomLevel;
- (void)setDevice:(DEDeviceInfo *)device;
- (void)setBorderColor:(NSColor *)borderColor;
- (void)setCanvasState:(DECanvasStateModel *)canvasState;
- (void)setRendererFrame:(const CGRect &)rendererFrame;
- (void)setCalloutLayers:(nullable NSArray<NSNumber *> *)calloutLayers;
- (void)setTopObservedInstancePath:(nullable DEPatchIndexPathModel *)topObservedInstancePath;
- (void)setIsLiveZooming:(BOOL)isLiveZooming;

// Outputs
@property (nullable, atomic, strong) DECanvasScreenView *view;
@property (nonatomic, readonly) DRRenderer *renderer;

@end

NS_ASSUME_NONNULL_END

#endif // DE_DECanvasStateViewController_h
