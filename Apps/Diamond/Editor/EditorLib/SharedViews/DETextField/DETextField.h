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
#import <Common/DRCursor.h>
#import <Utils/DDefines.h>
#import <Utils/DSetterDefines.h>

struct DEEditableTextComponentStyle {
  NSColor *hoverBackgroundColor = nil;
  NSColor *hoverForegroundColor = nil;
  NSColor *editingForegroundColor = nil;
  NSColor *editingBackgroundColor = nil;
};

extern NSEdgeInsets DETextFieldInsets;

@interface DETextFieldCell : NSTextFieldCell
- (NSEdgeInsets)getRectEdgeInsets;
- (BOOL)isEditing;
@end

// Clone of ~DEOverlayEditableLabelNode in NSViews
@interface DETextField : NSTextField

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, strong) DRCursor *cursor;

@property (nonatomic, assign) BOOL editingAppearance;
@property (nonatomic, assign) BOOL singleLineMode;

@property (nonatomic, assign) BOOL drawsCustomFocusRing;

@property (nonatomic, strong) NSColor *foregroundColor;

@property (nonatomic, strong) NSColor *editingForegroundColor;
@property (nonatomic, strong) NSColor *editingBackgroundColor;

@property (nonatomic, strong) NSColor *hoverForegroundColor;
@property (nonatomic, strong) NSColor *hoverBackgroundColor;

@property (nonatomic, readonly) BOOL hover;

/// Allows overriding the edge insets.
@property (nonatomic, assign) NSEdgeInsets overrideEdgeInsets;

@end
