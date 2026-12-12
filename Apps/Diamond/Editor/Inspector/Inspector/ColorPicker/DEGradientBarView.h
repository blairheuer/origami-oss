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

#import <DYDesktop/DYView.h>
#import <Utils/DDefines.h>
#import <diamond/foundation/types.h>

NS_ASSUME_NONNULL_BEGIN

@class DEGradientBarView;

@protocol DEGradientBarViewDelegate <NSObject>

// Invoked when the user clicks on a stop handle to select the stop.
- (void)gradientBarView:(DEGradientBarView *)view didClickOnStopAtIndex:(NSUInteger)index;
// Invoked when the user drags a stop handle to update the stop position.
- (void)gradientBarView:(DEGradientBarView *)view didDragStopAtIndex:(NSUInteger)index toPosition:(CGFloat)position;
// Invoked when the user adds a new stop by tapping on the bar.
- (void)gradientBarView:(DEGradientBarView *)view didAddStopAtPosition:(CGFloat)position;

@end

D_FINAL_CLASS
@interface DEGradientBarView : DYView

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

- (instancetype)initWithFrame:(NSRect)frameRect NS_DESIGNATED_INITIALIZER;

@property (nonatomic, weak) id<DEGradientBarViewDelegate> delegate;
@property (nonatomic, assign) NSUInteger selectedStopIndex;

- (void)updateWithGradientColor:(const diamond::engine::GradientColor &)gradientColor;

@end

NS_ASSUME_NONNULL_END
