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
#import <DYLayout/DYLayout.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/**
 Use this to show a colored progress bar for performance from 0% to 100%.
 */
@interface DEPerformanceGaugeView : DEView <DYAutoSizableView>

D_INIT_AND_NEW_UNAVAILABLE

/// The percent to display.
@property (nonatomic, readwrite, assign) CGFloat percent;

/// Whether the percent should be displayed. This will be false for a percent
/// too small to show anything on the gauge except the background color.
+ (BOOL)shouldShowWithPercent:(CGFloat)percent;

@end

NS_ASSUME_NONNULL_END
