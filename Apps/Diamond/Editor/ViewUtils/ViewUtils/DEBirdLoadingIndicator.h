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

NS_ASSUME_NONNULL_BEGIN

@class DYNode;
@class NSColor;

/**
 This is a loading node designed to be used
 inside of layout. This loading node animates a video of the Origami bird and
 supports light + dark mode.
 */
@interface DEBirdLoadingIndicator : NSObject

/// Use this to add your loading indicator to layout. Internally, this creates an absolutely
/// positioned container so you can simply add your loading indicator to the root of where you want it
/// to block out elements. The loading indicator will not block any touch events, that should be handled in product code.
@property (nonatomic, readonly, strong) DYNode *layoutNode;

/// This has a sane default, but can be adjusted to fit specific UI needs
@property (nonatomic, assign) CGSize size;

/// Useful for smaller loading indicators (usually anything 32x32 and smaller). We don't change this dynamically
/// based on size for better customizability to the callsite.
@property (nonatomic, assign) BOOL useSmallAsset;

/// Defaults to NO
@property (nonatomic, assign) BOOL showWhenNotLoading;

/// This is automatic by default, but can be a fixed value as needed. Setting this becomes the source of truth
@property (nonatomic, assign) BOOL isDarkMode;

/// Set this to show or hide the loading indicator
@property (nonatomic, assign) BOOL loading;

/// This  icon can be tinted with custom colors. You can pass NSColor.clearColor here to reset back to the right tint
/// for the given mode (light/dark) and you can pass 0 for duration to make this change happen instantly
- (void)animateToTintColor:(NSColor *)tintColor duration:(NSTimeInterval)duration;

@end

NS_ASSUME_NONNULL_END
