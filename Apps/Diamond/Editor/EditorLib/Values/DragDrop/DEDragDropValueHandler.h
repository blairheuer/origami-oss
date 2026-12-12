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

#import <AppKit/AppKit.h>

NS_ASSUME_NONNULL_BEGIN

@class DEDragDropValueView;
@class DEValue;

/**
 This protocol can be used to create custom drag drop handling logic that's compatible with DEDragDropValueView
 */
@protocol DEDragDropValueHandler <NSObject>

/**
 This can be used to setup the view for handling drops.
 */
- (void)configureDropForView:(DEDragDropValueView *)view;

/**
 This will be called whenever the view needs to determine if the pasteboard contains the right data.
 */
- (BOOL)validatePotentialDragDrop:(id<NSDraggingInfo>)dragInfo forView:(DEDragDropValueView *)view;

// Depending on DEDragDropValueType, one or multiple of these methods may be called to get data out of the drop
// If null is returned here, it will cancel the drop operation.
- (nullable DEValue *)getValueFromDrop:(id<NSDraggingInfo>)dragInfo onView:(DEDragDropValueView *)view;

@end

NS_ASSUME_NONNULL_END
