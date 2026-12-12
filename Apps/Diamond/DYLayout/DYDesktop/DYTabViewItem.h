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

#import <AppKit/AppKit.h>
#import <DEView/DEView.h>
#import <DYDesktop/DYTabViewChildController.h>
#import <DYDesktop/DYTabViewProtocol.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/// Defines a tab view item to add to a DYTabViewController.
D_FINAL_CLASS
@interface DYTabViewItem : NSObject

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

/// Pass in a regular DEView or DEView<DYTabViewProtocol> that will be wrapped in a DYTabViewChildController.
/// If using DEView<DYTabViewProtocol> then the size of the tab will be computed using DYLayout.
- (instancetype)initWithView:(DEView *)view title:(NSString *)title image:(NSImage *)image;

/// Pass in a configured DYTabViewChildController or subclass.
- (instancetype)initWithViewController:(__kindof DYTabViewChildController *)viewController
                                 image:(NSImage *)image NS_DESIGNATED_INITIALIZER;

@property (nonatomic, readonly) __kindof DYTabViewChildController *viewController;
@property (nonatomic, readonly) NSImage *image;
@property (nonatomic, assign) CGSize preferredSize;

@end

NS_ASSUME_NONNULL_END
