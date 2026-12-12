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

#import <OrigamiUICore/DEUIWithSizeConstraints.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DEButton.h>

/**
 Notes:
 1. This started as an NSControl subclass, but -[NSControl setHighlighted:] doesn't seem do work. After setting the
 value, -isHighlighted doesn't return the right value.
 2. This isn't an NSButton with a NSButtonTypeSwitch type, b/c the only hook for custom drawing is the cell, which passes
 weird frame values to -[NSButtonCell drawImage:withFrame:inView:] (AppKit uses images for this in 10.12).

 TODO:
 1. Animations for selection?
 2. Accessibility (see NSAccessibilityButton)
 3. Slight behavioural difference with NSButton
 */

typedef NS_ENUM(NSInteger, DEInspectorCheckboxMode) {
  DEInspectorCheckboxModeDefault,
  DEInspectorCheckboxModeAlternate,
};

@protocol DEInspectorCheckboxDelegate;

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DECheckbox : DEButton <DEUIWithSizeConstraints>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithFrame:(CGRect)frame isDelegated:(BOOL)isDelegated NS_DESIGNATED_INITIALIZER;

- (instancetype)initWithFrame:(CGRect)frame NS_UNAVAILABLE;

- (NSColor *)borderColorForState:(DEControlState)state;
- (void)setBorderColor:(NSColor *)color forState:(DEControlState)state;

- (NSColor *)backgroundColorForState:(DEControlState)state;
- (void)setBackgroundColor:(NSColor *)color forState:(DEControlState)state;

- (NSColor *)checkmarkColorForState:(DEControlState)state;
- (void)setCheckmarkColor:(NSColor *)borderColor forState:(DEControlState)state;

@property (nullable, nonatomic, weak) id<DEInspectorCheckboxDelegate> delegate;

@property (nonatomic, readonly) DEInspectorCheckboxMode mode;

@property (nonatomic, assign) BOOL allowAlternateModeUpdates;

@property (nonatomic, assign) BOOL isDelegated;

/**
 When YES, selected is NO.
 When selected is changed, mixed is set to NO
 */
@property (nonatomic, readwrite, assign) BOOL mixed;

@end

@protocol DEInspectorCheckboxDelegate <NSObject>
- (void)checkbox:(DECheckbox *)anchorView modeChanged:(DEInspectorCheckboxMode)mode;
@end

NS_ASSUME_NONNULL_END
