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

#ifndef DE_DEPatchPortView_h
#define DE_DEPatchPortView_h

#import <DEView/DEView.h>
#import <EditorLib/DEPatchStyle.h>
#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>
#import <perflogger/c_api/qpl.h>

@class DEComponentIndexPath;
@class DEComponentIndexPath;
@class DEModelController;
@class DEPortModel;
@class DEPortValueViewController;
@class DEPortViewLayout;
@class DEResourceManager;
@class DEValueFormatter;

NS_ASSUME_NONNULL_BEGIN

@protocol DEPatchPortViewDelegate <NSObject>

- (void)nativePatchPortView:(NSView *)patchPortView didSelectPortID:(DEIdentifier)portID isInput:(BOOL)isInput;
- (void)nativePatchPortView:(NSView *)patchPortView singleClickedPortID:(DEIdentifier)portID isInput:(BOOL)isInput;
- (void)nativePatchPortView:(NSView *)patchPortView doubleClickedPortID:(DEIdentifier)portID isInput:(BOOL)isInput;
- (void)nativePatchPortView:(NSView *)patchPortView
  draggedPortDotWithRecognizer:(NSGestureRecognizer *)gesture
                   gestureTime:(QPLTimestamp)gestureTime
                          port:(DEIdentifier)port
                         point:(CGPoint)point
                       isInput:(BOOL)isInput;
- (nullable NSMenu *)nativePatchPortView:(NSView *)patchPortView
                           menuForPortID:(DEIdentifier)portID
                                 isInput:(BOOL)isInput;
- (void)clickedOnPortValueViewController:(nullable DEPortValueViewController *)portValueViewController
                          componentIndex:(NSUInteger)componentIndex
                                 editing:(BOOL)editing;
- (void)hoveredOverPortValueViewController:(nullable DEPortValueViewController *)portValueViewController
                            componentIndex:(NSUInteger)componentIndex
                                   editing:(BOOL)editing;
- (BOOL)shouldDismissExtendedPortViewUsingMouseLocation:(CGPoint)mouseLocationInWindow;
- (BOOL)isDisplayingExtendedViewForPortController:(DEPortValueViewController *)portValueViewController
                                   editingSubport:(NSUInteger)editingSubport;
- (BOOL)canEditCurrentContainer;

@end

@interface DEPatchPortView : DEView

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithPort:(DEPortModel *)port
                       layout:(DEPortViewLayout *)layout
           currentContainerID:(DEIdentifier)currentContainerID
              modelController:(DEModelController *)modelController
                         path:(DEComponentIndexPath *)path
              resourceManager:(DEResourceManager *)resourceManager
               valueFormatter:(DEValueFormatter *)valueFormatter
                   patchColor:(DEPatchColor)patchColor
  extendedViewBackgroundColor:(NSColor *)extendedViewBackgroundColor NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE

- (void)updateHoveredForPortViewEvent:(nullable NSEvent *)event
                           isTopPatch:(BOOL)isTopPatch
                 isDraggingConnection:(BOOL)isDraggingConnection;

@property (nonatomic, readonly) DEPortModel *port;
@property (nonatomic, assign) BOOL isPortConnected;
@property (nonatomic, assign) BOOL isPortLooped;
@property (nonatomic, assign) BOOL isPortSelected;
@property (nonatomic, assign) DEPatchColor patchColor;
@property (nonatomic, strong) NSColor *extendedViewBackgroundColor;
@property (nonatomic, weak) id<DEPatchPortViewDelegate> portViewDelegate;
@property (nonatomic, strong) DEPortViewLayout *portViewLayout;
- (void)setIsEditing:(BOOL)isEditing withSubport:(NSUInteger)editingSubport;

- (NSArray<DEComponentIndexPath *> *)selectablePortPaths;

@end

NS_ASSUME_NONNULL_END
#endif // DE_DEPatchPortView_h
