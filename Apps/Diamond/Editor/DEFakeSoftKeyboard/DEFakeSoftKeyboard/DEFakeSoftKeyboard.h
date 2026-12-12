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

#import <AppKit/AppKit.h>
#import <Utils/DDefines.h>
#import <diamond/foundation/device_info_generated.h>
#import <diamond/foundation/device_orientation_generated.h>
#import <diamond/foundation/keyboard_type_generated.h>

NS_ASSUME_NONNULL_BEGIN

@class DEDeviceInfo;

/// This class handles the Fake Soft Keyboard for Studio Viewer
D_FINAL_CLASS
@interface DEFakeSoftKeyboard : NSObject
D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithDevice:(DEDeviceInfo *)device
             currentAppearance:(const diamond::engine::DeviceAppearance)appearance
          interfaceOrientation:(const diamond::engine::InterfaceOrientation)interfaceOrientation
                  keyboardType:(const diamond::engine::KeyboardType)keyboardType
                         theme:(const diamond::engine::KeyboardTheme)theme
             spellcheckEnabled:(BOOL)spellcheckEnabled NS_DESIGNATED_INITIALIZER;

- (void)reconfigureForDevice:(DEDeviceInfo *)device
           currentAppearance:(const diamond::engine::DeviceAppearance)appearance
        interfaceOrientation:(const diamond::engine::InterfaceOrientation)interfaceOrientation
                keyboardType:(const diamond::engine::KeyboardType)keyboardType
                       theme:(const diamond::engine::KeyboardTheme)theme
           spellcheckEnabled:(BOOL)spellcheckEnabled;

/// Convenience method to call when the device changes in the viewer or the default apperance.
- (void)reconfigureForDevice:(DEDeviceInfo *)device
           currentAppearance:(const diamond::engine::DeviceAppearance)appearance
        interfaceOrientation:(const diamond::engine::InterfaceOrientation)interfaceOrientation;

/// The configured view for the Keyboard
@property (nonatomic, readonly) NSView *view;

/// This property is true on the during the animation where the keyboard is being either presented or dismissed.
@property (nonatomic, readonly) BOOL keyboardIsTransitioning;

/// The current height of the keyboard, this is not a discrete value, this is meant to convey the animation while it's being presented or dismissed.
@property (nonatomic, readonly) CGFloat currentKeyboardHeight;

/// Just like currentKeyboardHeight but normalized from 0-1
@property (nonatomic, readonly) CGFloat progress;

// Note: Present and dismiss perform an animation on the position on the keyboard
// this position can be offscreen so it might look the same as if it's hidden
// but those are completely different properties.

- (void)present;
- (void)dismiss;

@property (nonatomic, assign) BOOL enable;

/// returns true when the keyboard is present and needs to forward the fake keyboard tap.
- (BOOL)needsToCaptureTouchEventAtPoint:(const CGPoint)p;

/// returns an image from the current displayed keyboard.
- (NSImage *)imageRepresentation;

@end

NS_ASSUME_NONNULL_END
