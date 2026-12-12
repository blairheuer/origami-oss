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

#import <DEView/DEView.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/**
 Defines the style of the animated outline view which controls colors/style of the outline
 */
typedef NS_ENUM(NSUInteger, DEAnimatedOutlineStyle) {
  DEAnimatedOutlineStyleNormalPatch,
  DEAnimatedOutlineStyleAISuggestedPatch,
};

/**
 This view provides a marching ant outline that can be colored in different ways to illustrate context.
 */
@interface DEAnimatedOutlineView : DEView
D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_FRAME_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

// The length of the line segment of the border, defaults to 20
@property (nonatomic, assign) CGFloat borderLineLength;
// The space between each line segment in the border. Will dynamically adjust based on size.
// Defaults to 5
@property (nonatomic, assign) CGFloat borderLineDesiredSpacing;

- (instancetype)initWithStyle:(DEAnimatedOutlineStyle)style NS_DESIGNATED_INITIALIZER;

- (void)updateStyle:(DEAnimatedOutlineStyle)style;

#pragma mark - Sizing + Positioning

/**
 This can be used to position and size the border so that it surrounds an existing frame.
 The passed in frame needs to be in the same coordinate space as this view, otherwise the position will be off
 */
- (void)setFrameToBorderFrame:(CGRect)frame;

/**
 Similar to -setFrameToBorderFrame but doesn't change the position of the view, only the size
 */
- (void)sizeToFitBorderedSize:(CGSize)size;

@end

NS_ASSUME_NONNULL_END
