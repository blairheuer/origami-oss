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

#ifndef DE_DELayerPortMenuItemView_h
#define DE_DELayerPortMenuItemView_h

#import <DEView/DEView.h>
#import <Utils/DDefines.h>

@class DEPortBindingModel;
@class DEPortModel;

NS_ASSUME_NONNULL_BEGIN

/**
 This view can be used as a custom view in a menu item to show the port publishing dot + a label.
 We use this UI when a connection is dragged to a layer in the canvas.
 */
@interface DELayerPortMenuItemView : DEView

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE

+ (CGRect)frameForTitle:(NSString *)title;

- (instancetype)initWithFrame:(CGRect)frame
                         port:(DEPortModel *)port
                    component:(NSUInteger)component
                        title:(NSString *)title
                 bindingModel:(nullable DEPortBindingModel *)bindingModel NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_FRAME_UNAVAILABLE

@property (nonatomic, readonly, copy) DEPortModel *port;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) NSUInteger component;

@end

NS_ASSUME_NONNULL_END

#endif // DE_DELayerPortMenuItemView_h
