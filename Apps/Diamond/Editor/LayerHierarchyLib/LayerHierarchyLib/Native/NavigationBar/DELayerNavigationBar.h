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

#import <DYDesktop/DYView.h>
#import <DYLayout/DYContainer.h>
#import <DYLayout/DYTypes.h>
#import <EditorLib/DECollapsibleViewControllerHeaderView.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN
@class DELayerNavigationItem;

@class DELayerNavigationBar;

@protocol DELayerNavigationBarDelegate <NSObject>

- (void)layerNavigationBar:(DELayerNavigationBar *)navigationBar didNavigateToItem:(DELayerNavigationItem *)item;

- (void)layerNavigationBar:(DELayerNavigationBar *)navigationBar didClickTitleView:(NSView *)titleView;

- (void)layerNavigationBar:(DELayerNavigationBar *)navigationBar
        didShowInfoForItem:(DELayerNavigationItem *)item
                  fromView:(NSView *)fromView;

@end

/**
 Navigation bar at the top of the layer list
 It appears once we drill down in a nested component(s)
 and allows to return back to the root of the documents
 or any intermediate components you entered along the way
 */
@interface DELayerNavigationBar : DYView <DYAutoSizableView, DECollapsibleViewControllerHeaderViewProtocol>

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE

@property (class, nonatomic, readonly, assign) CGFloat headerHeight;

@property (nonatomic, copy) NSArray<DELayerNavigationItem *> *backItems;

@property (nullable, nonatomic, strong) DELayerNavigationItem *currentItem;

@property (nonatomic, weak) id<DELayerNavigationBarDelegate> delegate;

- (instancetype)initWithFrame:(NSRect)frameRect NS_DESIGNATED_INITIALIZER;

- (void)updateWidth:(DYFloat)width;

@end

NS_ASSUME_NONNULL_END
