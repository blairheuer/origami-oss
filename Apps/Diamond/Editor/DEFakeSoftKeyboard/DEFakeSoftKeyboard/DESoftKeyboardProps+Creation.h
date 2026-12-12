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

#import <DEFakeSoftKeyboard/DESoftKeyboardProps.h>
#import <diamond/foundation/device_info_generated.h>
#import <diamond/foundation/device_orientation_generated.h>
#import <diamond/foundation/keyboard_type_generated.h>

@class DEDeviceInfo;

NS_ASSUME_NONNULL_BEGIN

@interface DESoftKeyboardProps (Creation)

+ (instancetype)createSoftKeyboardPropsFromDevice:(DEDeviceInfo *)device
                                currentAppearance:(const diamond::engine::DeviceAppearance)appearance
                             interfaceOrientation:(const diamond::engine::InterfaceOrientation)interfaceOrientation
                                     keyboardType:(const diamond::engine::KeyboardType)keyboardType
                                            theme:(const diamond::engine::KeyboardTheme)theme;

@end

NS_ASSUME_NONNULL_END
