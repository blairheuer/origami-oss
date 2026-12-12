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
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEDeviceInfo;
@class DESoftKeyboardProps;

/// This class creates the view for the Fake Soft Keyboard for Studio Viewer
D_FINAL_CLASS
@interface DEFakeKeyboardView : DEView
D_INIT_AND_NEW_UNAVAILABLE

- (__nullable instancetype)initWithKeyboardProps:(DESoftKeyboardProps *)props
                                      deviceInfo:(DEDeviceInfo *)deviceInfo
                               spellcheckEnabled:(BOOL)spellcheckEnabled NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE
- (instancetype)initWithFrame:(CGRect)frame NS_DESIGNATED_INITIALIZER;

@end

NS_ASSUME_NONNULL_END
