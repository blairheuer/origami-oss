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

@class DECollapsibleViewController;
@class DEView;
@protocol DECollapsibleViewControllerHeaderViewProtocol;

@interface NSViewController (DECollapsibleViewController)

@property (nullable, nonatomic, readonly) DECollapsibleViewController *collapsibleViewController;

@end

//! @abstract View controllers need to adopt this protocol in order to work with DECollapsibleViewController.
@protocol DECollapsibleViewControllerProtocol <NSObject>

//! @abstract This will be called when the collapsible view controller mounts the contained view controller... this is akin to -viewDidLoad.
- (void)configureForCollapsibility:(DECollapsibleViewController *)collapsibleViewController;

//! @abstract If a custom header is needed for the view controller it can be supplied here.
- (nullable DEView<DECollapsibleViewControllerHeaderViewProtocol> *)collapsibleHeaderView;
//! @abstract Determines if collapsing is enabled for this view controller.
- (BOOL)isCollapsingEnabled;

//! @abstract If the view controller has special logic for handling content insets, it may do so with this method.
- (void)applyContentInsets:(NSEdgeInsets)contentInsets
  forCollapsibleViewController:(DECollapsibleViewController *)collapsibleViewController;

@property (nonatomic, readonly, copy) NSString *collapsibleIdentifier;

- (void)updatePreferredContentSize;

@optional
//! @abstract If the header was clicked with option, the contents should recursively collapse (like an outline view).
- (void)collapseContents:(DECollapsibleViewController *)collapsibleViewController;

//! @abstract if the collapse state was toggled while searching layers
@property (nonatomic, assign) BOOL collapsedBySearchLayers;

@end

@protocol DECollapsibleViewControllerDelegate <NSObject>

- (void)collapsibleViewControllerDidToggleCollapseState:(DECollapsibleViewController *)collapsibleViewController;

- (void)collapsibleViewControllerContentHeightChanged:(DECollapsibleViewController *)collapsibleViewController;

@end

/**
 @abstract This view controller is a container view controller that wraps a given child view controller into a controller that can collapse (minimize) a view controller via a click on a header view.
 @discussion Initializing this view controller with a view controller will make it the parent of that view controller and will be managed for the lifecycle of this view controller. This view controller is useful for using with DESectionedViewController.

 */
@interface DECollapsibleViewController : NSViewController

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

- (instancetype)initWithViewController:(NSViewController<DECollapsibleViewControllerProtocol> *)wrappedViewController
  NS_DESIGNATED_INITIALIZER;

//! @abstract Tells the collapsible view controller to refresh its state (sizing, header view, etc.).
- (void)invalidate;

- (void)resizeToFitContentWithWidth:(CGFloat)width yPosition:(CGFloat)yPosition;

@property (nonatomic, strong) NSViewController<DECollapsibleViewControllerProtocol> *viewController;

@property (nonatomic, readonly, copy) NSString *collapsibleIdentifier;

@property (nonatomic, weak) id<DECollapsibleViewControllerDelegate> delegate;

@property (nonatomic, assign) BOOL collapsed;
@property (nonatomic, assign) NSEdgeInsets contentInsets;
@property (nonatomic, assign) NSInteger section;

@end

NS_ASSUME_NONNULL_END
