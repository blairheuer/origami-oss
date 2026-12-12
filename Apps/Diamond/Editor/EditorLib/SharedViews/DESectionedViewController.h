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

#import <Cocoa/Cocoa.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

extern NSString *const kIgnoreScrollViewContentOffsetAdjustmentsDuringLayoutSubviews;

@protocol DECollapsibleViewControllerProtocol;

/**
 @abstract This class is akin to something like a NSSplitViewController but instead of adjustable section heights, it sizes to fit the content inside a scrolling list where each section can be toggled to a collapsed state (hidden).
 @discussion Each section is supplied via a DECollapsibleViewController wrapping a view controller.
 */
@interface DESectionedViewController : NSViewController
D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

/**
 @abstract Default initializer.
 @param viewControllers The array of view controllers to show in a scrolling list.
 */
- (instancetype)initWithViewControllers:
                  (NSArray<NSViewController<DECollapsibleViewControllerProtocol> *> *)viewControllers
                   footerViewController:(NSViewController *)footerViewController NS_DESIGNATED_INITIALIZER;

- (void)titlebarStyleChanged:(BOOL)expanded;

@property (nonatomic, copy) NSArray<NSViewController<DECollapsibleViewControllerProtocol> *> *viewControllers;
@property (nonatomic) BOOL titlebarExpanded;

//! @abstract Optional. If you wish to only have certain view controllers expanded, specify them here. Specifying nil will default to everything being expanded.
@property (nullable, nonatomic, copy) NSSet<NSString *> *expandedSectionIdentifiers;

@end

NS_ASSUME_NONNULL_END
