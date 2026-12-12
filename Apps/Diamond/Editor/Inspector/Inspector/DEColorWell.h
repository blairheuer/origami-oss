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
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DETypeInfo;
@class DEValue;

@interface DEColorWell : NSControl <NSPopoverDelegate>

D_INIT_AND_NEW_UNAVAILABLE

D_INIT_WITH_CODER_UNAVAILABLE

- (instancetype)initWithFrame:(CGRect)frame NS_DESIGNATED_INITIALIZER;

- (void)deactivate;

- (void)activate:(BOOL)exclusive;

@property (readonly, getter=isActive) BOOL active;

@property (nonatomic, copy) NSColor *color;

/// Unified value representing either a solid color (GradientColorType::NONE) or a gradient.
@property (nullable, nonatomic, copy) DEValue *value;

/// Type info for the color port. Used by the color picker to determine what picker to show.
@property (nullable, nonatomic, strong) DETypeInfo *typeInfo;

/// The editor, used for document color operations (save, delete, retrieve).
@property (nullable, nonatomic, weak) id editor;

@end

NS_ASSUME_NONNULL_END
