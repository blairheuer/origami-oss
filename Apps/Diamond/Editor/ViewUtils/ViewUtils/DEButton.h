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

#import <Utils/DDefines.h>
#import <ViewUtils/DEControl.h>

NS_ASSUME_NONNULL_BEGIN

/**
 Superclass for buttons.

 It handles common mouse and keyboard events, tracking areas and firstResponder status. It also abstracts
 selected/highlighted state changes.
 When using the mouse to highlight, keyboard control toggling is disabled (like a regular button).

 TODO: #22011543 Use keyCode for space instead of comparing to @" ".
 */
@interface DEButton : DEControl

D_INIT_WITH_CODER_UNAVAILABLE

- (instancetype)initWithFrame:(CGRect)frame NS_DESIGNATED_INITIALIZER;

@property (nonatomic, readonly, assign) BOOL mouseHover;

- (void)cancelMouseTracking;

@end

NS_ASSUME_NONNULL_END
