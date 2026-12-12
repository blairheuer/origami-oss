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

NS_ASSUME_NONNULL_BEGIN

/**
 Some parts of the UI such as the inspector or layer list can float above content
 on macOS Tahoe+ This view can be used to help automatically inset content
 without having to be notified when the safe area insets change.
 Every subview added to this view will have its frame changed when safe area insets change.
 */
@interface DESafeAreaContainerView : DEView

/// This defaults to YES and is the main point of this view, but it can be turned OFF if needed
@property (nonatomic, assign) BOOL automaticallyAdjustsSafeAreaInsets;

@end

NS_ASSUME_NONNULL_END
