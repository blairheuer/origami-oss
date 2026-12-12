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

#ifndef DE_DECanvasStateTitlesView_h
#define DE_DECanvasStateTitlesView_h

#import <DEView/DEView.h>
#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>
#import <folly/container/F14Map.h>

@class DECanvasComponentStyle;
@class DECanvasStateModel;
@protocol DECanvasResponder;

NS_ASSUME_NONNULL_BEGIN

/// Responsible for rendering titles above states in canvas. This is an overlay view
/// so that the titles remain an consistent size regardless of the zoom level.
D_FINAL_CLASS
@interface DECanvasStateTitlesView : DEView

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithFrame:(NSRect)frameRect NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE

// Canvas Responder
@property (nonatomic, weak) id<DECanvasResponder> canvasResponder;

// Canvas UI State
@property (nonatomic, copy) DECanvasComponentStyle *style;
- (void)setCanvasStates:(NSArray<DECanvasStateModel *> *)canvasStates;
- (void)setCanvasStateFrames:(const folly::F14FastMap<DEIdentifier, CGRect> &)canvasStateFrames;

@end

NS_ASSUME_NONNULL_END

#endif // DE_DECanvasStateTitlesView_h
