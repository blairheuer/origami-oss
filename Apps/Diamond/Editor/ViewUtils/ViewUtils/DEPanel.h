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

/**
 * Panel that hosts a view controller, dismisses itself upon loosing focus, but keeps itself around when it presents a sheet
 */
D_FINAL_CLASS
@interface DEPanel : NSPanel

- (instancetype)initWithContentViewController:(NSViewController *)contentViewController;
- (instancetype)initWithContentRect:(NSRect)contentRect
                          styleMask:(NSWindowStyleMask)style
                            backing:(NSBackingStoreType)backingStoreType
                              defer:(BOOL)flag NS_UNAVAILABLE;

- (void)showCenteredInView:(NSView *)view;
- (void)showReplacingPopoverWithBottomArrow:(NSPopover *)popover;

D_INIT_AND_NEW_UNAVAILABLE
@end

NS_ASSUME_NONNULL_END
