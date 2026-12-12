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

#import <WebKit/WebKit.h>

#import <DYLayout/DYViewProtocol.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/**
 Should be used for all WKWebViews within the application to make sure certain things are
 setup properly for authentication.
 */
@interface DEWebView : WKWebView <DYViewProtocol>

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_FRAME_UNAVAILABLE

- (instancetype)initWithFrame:(CGRect)frame
                configuration:(WKWebViewConfiguration *)configuration NS_DESIGNATED_INITIALIZER;

/// Allows dragging the view by the HTML content, yet not trigger clicks after drag is finished.
@property (nonatomic, readwrite, assign) BOOL draggable;

@end

NS_ASSUME_NONNULL_END
